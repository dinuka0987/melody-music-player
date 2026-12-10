import 'dart:io';
import 'dart:isolate';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/services/device_music.dart';
import '../../../core/services/metadata_editor.dart';
import '../domain/song.dart';

const audioExtensions = [
  'mp3',
  'wav',
  'aac',
  'm4a',
  'flac',
  'ogg',
  'opus',
  'wma',
];

class MusicScanner {
  final DeviceMusic device;
  MusicScanner(this.device);
  Future<List<Song>> deviceSongs() async =>
      (await device.scan()).map(Song.fromMap).toList();
  Future<Directory> get imports async => Directory(
    p.join((await getApplicationSupportDirectory()).path, 'imports'),
  )..createSync(recursive: true);
  Future<List<Song>> importFiles() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: audioExtensions,
    );
    final dir = await imports;
    final paths = files.map((f) => f.path).whereType<String>().toList();
    await Isolate.run(() async {
      final existing = <String>{};
      await for (final entry in dir.list(recursive: true)) {
        if (entry is File) {
          existing.add(
            p.basename(entry.path).split('-').first.split('.').first,
          );
        }
      }
      for (final path in paths) {
        final file = File(path);
        final hash = await sha256.bind(file.openRead()).first;
        if (existing.contains(hash.toString())) {
          continue;
        }
        final target = File(p.join(dir.path, '$hash-${p.basename(path)}'));
        if (!await target.exists()) {
          await file.copy(target.path);
          existing.add(hash.toString());
        }
      }
    });
    return importedSongs();
  }

  Future<List<Song>> importedSongs() async {
    final dir = await imports;
    final art = Directory(
      p.join((await getApplicationSupportDirectory()).path, 'artwork'),
    );
    await art.create(recursive: true);
    return Isolate.run(() async {
      final songs = <Song>[];
      await for (final entry in dir.list(recursive: true, followLinks: false)) {
        if (entry is! File ||
            !audioExtensions.contains(
              p.extension(entry.path).replaceFirst('.', '').toLowerCase(),
            )) {
          continue;
        }
        final stat = await entry.stat();
        if (stat.type != FileSystemEntityType.file) {
          continue;
        }
        AudioMetadata? metadata;
        try {
          metadata = readMetadata(entry, getImage: true);
        } catch (_) {
          /* Native decoder may still support the file. */
        }
        String? artwork;
        if (metadata != null && metadata.pictures.isNotEmpty) {
          final image = File(
            p.join(art.path, '${sha256.convert(entry.path.codeUnits)}.jpg'),
          );
          if (!await image.exists()) {
            await image.writeAsBytes(metadata.pictures.first.bytes);
          }
          artwork = image.path;
        }
        songs.add(
          Song(
            id: entry.uri.toString(),
            title:
                metadata?.title ??
                p
                    .basenameWithoutExtension(entry.path)
                    .replaceFirst(RegExp(r'^[a-f0-9]{64}-'), ''),
            artist: metadata?.artist ?? 'Unknown artist',
            album: metadata?.album ?? 'Unknown album',
            genre: metadata != null && metadata.genres.isNotEmpty
                ? metadata.genres.join(', ')
                : 'Uncategorized',
            filePath: entry.uri.toString(),
            fileName: p.basename(entry.path),
            fileFormat: p.extension(entry.path).substring(1).toUpperCase(),
            folder: p.relative(p.dirname(entry.path), from: dir.path) == '.'
                ? 'Imported music'
                : p.relative(p.dirname(entry.path), from: dir.path),
            duration: metadata?.duration?.inMilliseconds ?? 0,
            fileSize: stat.size,
            dateAdded: stat.modified.millisecondsSinceEpoch,
            artworkPath: artwork,
            bitrate: metadata?.bitrate,
            sampleRate: metadata?.sampleRate,
            trackNumber: metadata?.trackNumber,
            releaseYear: metadata?.year?.year,
            lyrics: metadata?.lyrics ?? '',
          ),
        );
      }
      return songs;
    });
  }

  Future<String> embeddedLyrics(Song song) async {
    final path = await DeviceMusic.channel.invokeMethod<String>(
      'readablePath',
      {'uri': song.filePath},
    );
    if (path == null) {
      return '';
    }
    return Isolate.run(() {
      try {
        return readMetadata(File(path)).lyrics ?? '';
      } catch (_) {
        return '';
      }
    });
  }

  Future<void> editImportedMetadata(
    Song song,
    Map<String, String> fields,
  ) async {
    final uri = Uri.parse(song.filePath);
    final root = await imports;
    if (uri.scheme != 'file' ||
        !p.isWithin(root.path, File.fromUri(uri).path)) {
      throw StateError('Only private imported copies can be edited.');
    }
    final file = File.fromUri(uri);
    await Isolate.run(() => editMetadataCopy(file, fields));
  }
}
