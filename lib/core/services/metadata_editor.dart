import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';

/// Validates a staging copy before replacing a private imported file.
/// WAV INFO is written here because the package writer cannot safely add it.
Future<void> editMetadataCopy(File file, Map<String, String> fields) async {
  final staged = File('${file.path}.melody-edit');
  try {
    final before = readMetadata(file);
    final input = file.openSync();
    late bool wave;
    try {
      final header = input.readSync(12);
      wave =
          header.length == 12 &&
          String.fromCharCodes(header.sublist(0, 4)) == 'RIFF' &&
          String.fromCharCodes(header.sublist(8, 12)) == 'WAVE';
    } finally {
      input.closeSync();
    }
    if (wave) {
      await _writeWave(file, staged, fields);
    } else {
      await file.copy(staged.path);
      updateMetadata(staged, (metadata) {
        metadata.setTitle(fields['title']);
        metadata.setArtist(fields['artist']);
        metadata.setAlbum(fields['album']);
        metadata.setGenres([fields['genre']!]);
      });
    }
    final verified = readMetadata(staged);
    if (verified.title != fields['title'] ||
        verified.artist != fields['artist'] ||
        (before.duration != null &&
            verified.duration != null &&
            (before.duration! - verified.duration!).inMilliseconds.abs() >
                500)) {
      throw StateError(
        'This file’s metadata cannot be edited by the installed writer. The imported file is unchanged.',
      );
    }
    await staged.rename(file.path);
  } finally {
    if (await staged.exists()) {
      await staged.delete();
    }
  }
}

Uint8List _little(int value) =>
    (ByteData(4)..setUint32(0, value, Endian.little)).buffer.asUint8List();

Future<void> _writeWave(
  File original,
  File output,
  Map<String, String> fields,
) async {
  final tags = {
    'INAM': fields['title']!,
    'IART': fields['artist']!,
    'IPRD': fields['album']!,
    'IGNR': fields['genre']!,
  };
  // RIFF INFO uses an 8-bit character set. Fail before replacing any file.
  if (tags.values.any((v) => v.codeUnits.any((c) => c > 255))) {
    throw UnsupportedError(
      'This WAV tag format supports Latin characters only. The imported file is unchanged.',
    );
  }
  final reader = original.openSync();
  final keep = <(int, int)>[];
  final unknownInfo = BytesBuilder();
  late Uint8List header;
  try {
    header = reader.readSync(12);
    var offset = 12;
    while (offset + 8 <= reader.lengthSync()) {
      reader.setPositionSync(offset);
      final chunk = reader.readSync(8);
      final size = ByteData.sublistView(chunk).getUint32(4, Endian.little);
      final total = 8 + size + size % 2;
      if (offset + total > reader.lengthSync()) {
        throw const FormatException('Truncated WAV chunk');
      }
      var info = false;
      if (String.fromCharCodes(chunk.sublist(0, 4)) == 'LIST' && size >= 4) {
        info = String.fromCharCodes(reader.readSync(4)) == 'INFO';
      }
      if (info) {
        final end = offset + 8 + size;
        var sub = offset + 12;
        while (sub + 8 <= end) {
          reader.setPositionSync(sub);
          final h = reader.readSync(8);
          final n = ByteData.sublistView(h).getUint32(4, Endian.little);
          final bytes = 8 + n + n % 2;
          if (sub + bytes > end) {
            throw const FormatException('Truncated WAV tag');
          }
          if (!tags.containsKey(String.fromCharCodes(h.sublist(0, 4)))) {
            reader.setPositionSync(sub);
            unknownInfo.add(reader.readSync(bytes));
          }
          sub += bytes;
        }
      } else {
        keep.add((offset, total));
      }
      offset += total;
    }
  } finally {
    reader.closeSync();
  }
  final info = BytesBuilder()
    ..add('INFO'.codeUnits)
    ..add(unknownInfo.takeBytes());
  for (final tag in tags.entries) {
    final value = [...latin1.encode(tag.value), 0];
    info.add(tag.key.codeUnits);
    info.add(_little(value.length));
    info.add(value);
    if (value.length.isOdd) {
      info.addByte(0);
    }
  }
  final payload = info.takeBytes();
  final chunk = [...'LIST'.codeUnits, ..._little(payload.length), ...payload];
  final newSize =
      4 + chunk.length + keep.fold<int>(0, (sum, part) => sum + part.$2);
  ByteData.sublistView(header).setUint32(4, newSize, Endian.little);
  final sink = output.openWrite();
  sink.add(header);
  sink.add(chunk);
  for (final part in keep) {
    await sink.addStream(original.openRead(part.$1, part.$1 + part.$2));
  }
  await sink.close();
}
