import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/library/domain/song.dart';
import 'package:music_player/features/library/presentation/library_screen.dart';
import 'package:music_player/features/player/domain/lyrics.dart';
import 'package:music_player/features/settings/data/preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

Song track(
  String id,
  String title, {
  String artist = 'Artist',
  String album = 'Album',
  String genre = 'Jazz',
  String folder = 'Music',
  int duration = 120000,
}) => Song(
  id: id,
  title: title,
  artist: artist,
  album: album,
  genre: genre,
  folder: folder,
  duration: duration,
  filePath: 'file:///$id.mp3',
  fileName: '$id.mp3',
  fileFormat: 'MP3',
);

void main() {
  test('Song metadata round-trip and case-insensitive partial search', () {
    final song = track('1', 'Night Drive', artist: 'Aster');
    expect(Song.fromMap(song.toMap()).toMap(), song.toMap());
    for (final query in ['nIgHt', 'AST', 'albu', 'jaz', 'musi']) {
      expect(song.matches(query), isTrue);
    }
    expect(song.matches('absent'), isFalse);
  });
  test('Sorting covers numeric and text metadata in both directions', () {
    final songs = [
      track('1', 'Zebra', duration: 1000),
      track('2', 'amber', duration: 4000),
    ];
    expect(sortSongs(songs, SongSort.title).first.id, '2');
    expect(sortSongs(songs, SongSort.title, descending: true).first.id, '1');
    expect(sortSongs(songs, SongSort.duration).first.id, '1');
    for (final sort in SongSort.values) {
      expect(sortSongs(songs, sort).length, 2);
    }
  });
  test(
    'Album grouping distinguishes artists and handles folders and genres',
    () {
      final songs = [
        track('1', 'A'),
        track('2', 'B', artist: 'Another'),
        track('3', 'C', genre: 'Rock', folder: 'Downloads'),
      ];
      expect(groupSongs(songs, 'Albums').length, 2);
      expect(groupSongs(songs, 'Genres').keys, containsAll(['Jazz', 'Rock']));
      expect(groupSongs(songs, 'Folders')['Music']!.length, 2);
      expect(songsForCategory(songs, 'Favorites'), isEmpty);
    },
  );
  test(
    'Synchronized lyrics parse multiple timestamps, offsets and fractions',
    () {
      final lines = parseLrc(
        '[ar:Artist]\n[offset:-100]\n[00:01.5][00:03.250]Hello\n[00:02]World',
      );
      expect(lines.map((l) => l.time.inMilliseconds), [1400, 1900, 3150]);
      expect(activeLyric(lines, const Duration(milliseconds: 1399)), -1);
      expect(activeLyric(lines, const Duration(seconds: 2)), 1);
      expect(lines.last.text, 'Hello');
      expect(parseLrc('Plain lyrics'), isEmpty);
      expect(timeLabel(const Duration(seconds: -10)), '0:00');
    },
  );
  test(
    'Preferences persist queue, search history and privacy choices',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = Preferences(await SharedPreferences.getInstance());
      await prefs.search('Jazz');
      await prefs.search('jazz');
      await prefs.search('Drive');
      expect(prefs.history, ['Drive', 'jazz']);
      await prefs.saveQueue(['a', 'b'], 1, 3000);
      expect(prefs.savedQueue, ['a', 'b']);
      expect(prefs.get('position', 0), 3000);
      await prefs.set('rememberPosition', false);
      await prefs.saveQueue(['a'], 0, 4000);
      expect(prefs.get('position', 1), 0);
      await prefs.set('rememberSong', false);
      await prefs.saveQueue(['x'], 0, 5000);
      expect(prefs.savedQueue, ['a']);
    },
  );
}
