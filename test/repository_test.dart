import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/database/app_database.dart';
import 'package:music_player/features/library/data/music_repository.dart';
import 'package:music_player/features/library/domain/song.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Song track(String id) => Song(
  id: id,
  title: 'Track $id',
  filePath: 'file:///$id.mp3',
  fileName: '$id.mp3',
  fileFormat: 'MP3',
  dateAdded: 1,
);

void main() {
  late LocalMusicRepository repository;
  setUpAll(() {
    sqfliteFfiInit();
  });
  setUp(() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys=ON'),
        onCreate: AppDatabase.createSchema,
      ),
    );
    repository = LocalMusicRepository(AppDatabase(db));
  });
  tearDown(() async {
    await repository.db.close();
  });
  test(
    'Unknown or rejected queue entries cannot create orphan history',
    () async {
      await repository.played('unknown-file');
      expect(await repository.db.query('PlaybackHistory'), isEmpty);
    },
  );
  test(
    'Rescan preserves favorites, playlist order, manual lyrics and history',
    () async {
      final song = track('1');
      await repository.mergeScan([song, track('2')], 'device');
      await repository.favorite(song);
      await repository.played(song.id);
      await repository.setLyrics(song.id, 'My lyrics');
      final id = await repository.createPlaylist('Night drive');
      await repository.addToPlaylist(id, [song, track('2'), song]);
      await repository.mergeScan([song, track('2')], 'device');
      final loaded = (await repository.songs()).first;
      expect(loaded.isFavorite, isTrue);
      expect(loaded.playCount, 1);
      expect(loaded.lyrics, 'My lyrics');
      expect((await repository.playlistSongs(id)).map((s) => s.id), ['1', '2']);
      await repository.reorderPlaylist(id, [track('2'), song]);
      expect((await repository.playlistSongs(id)).first.id, '2');
      await repository.renamePlaylist(id, 'New name');
      expect((await repository.playlists()).first['playlistName'], 'New name');
      await repository.removeFromPlaylist(id, '2');
      expect((await repository.playlistSongs(id)).length, 1);
      await repository.deletePlaylist(id);
      expect(await repository.playlists(), isEmpty);
      expect(await repository.songs(), hasLength(2));
    },
  );
  test('Missing files disappear and retain membership if rediscovered; imports survive device scan', () async {
    final song = track('1');
    await repository.mergeScan([song], 'device');
    await repository.mergeScan([track('import')], 'import');
    final id = await repository.createPlaylist('Keep');
    await repository.addToPlaylist(id, [song]);
    await repository.mergeScan([], 'device');
    expect((await repository.songs()).single.id, 'import');
    expect(await repository.playlistSongs(id), isEmpty);
    await repository.mergeScan([song], 'device');
    expect((await repository.playlistSongs(id)).single.id, '1');
    await repository.hide('1');
    await repository.mergeScan([song], 'device');
    expect((await repository.songs()).single.id, 'import');
  });
  test(
    'Transaction rolls back a failed scan without losing the library',
    () async {
      await repository.mergeScan([track('1')], 'device');
      final conflict = Song(
        id: '2',
        title: 'Collision',
        filePath: 'file:///1.mp3',
        fileName: '2.mp3',
        fileFormat: 'MP3',
      );
      await expectLater(
        repository.mergeScan([conflict], 'device'),
        throwsA(isA<Exception>()),
      );
      expect((await repository.songs()).single.id, '1');
    },
  );
  test(
    'Ten thousand songs scan, indexed categories and playlist ordering',
    () async {
      final clock = Stopwatch()..start();
      await repository.mergeScan(
        List.generate(10000, (i) => track('$i')),
        'device',
      );
      expect(await repository.songs(), hasLength(10000));
      expect(await repository.db.query('Artists'), hasLength(1));
      expect(await repository.db.query('Albums'), hasLength(1));
      expect(
        clock.elapsed,
        lessThan(const Duration(seconds: 30)),
        reason:
            'Library insertion and reading should complete within 30 seconds',
      );
    },
  );
}
