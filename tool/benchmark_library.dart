import 'dart:math';
import 'dart:io';

import 'package:music_player/features/library/domain/song.dart';

void main() {
  final tracks = List.generate(
    10000,
    (i) => Song(
      id: '$i',
      title: 'Track ${10000 - i}',
      artist: 'Artist ${i % 200}',
      album: 'Album ${i % 500}',
      filePath: 'file:///$i.mp3',
      fileName: '$i.mp3',
      fileFormat: 'MP3',
      duration: i * 13,
    ),
  );
  tracks.shuffle(Random(42));
  for (final sort in [SongSort.title, SongSort.artist, SongSort.duration]) {
    sortSongs(tracks, sort);
    final times = <int>[];
    for (var n = 0; n < 7; n++) {
      final watch = Stopwatch()..start();
      sortSongs(tracks, sort);
      watch.stop();
      times.add(watch.elapsedMicroseconds);
    }
    times.sort();
    stdout.writeln(
      '${sort.name}: ${(times[3] / 1000).toStringAsFixed(2)} ms median; 10,000 tracks; 7 measured runs',
    );
  }
}
