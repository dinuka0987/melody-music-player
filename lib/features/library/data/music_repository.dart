import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../domain/song.dart';

abstract interface class MusicRepository {
  Future<List<Song>> songs();
  Future<void> mergeScan(
    List<Song> songs,
    String source, {
    bool complete = true,
  });
  Future<void> favorite(Song song);
  Future<void> played(String id);
}

class LocalMusicRepository implements MusicRepository {
  final AppDatabase database;
  Database get db => database.db;
  LocalMusicRepository(this.database);
  @override
  Future<List<Song>> songs() async =>
      (await db.rawQuery('''SELECT *,
    COALESCE(manualLyrics, lyrics) AS resolvedLyrics FROM Songs
    WHERE available=1 AND hidden=0 ORDER BY title COLLATE NOCASE'''))
          .map((m) => Song.fromMap({...m, 'lyrics': m['resolvedLyrics']}))
          .toList();
  Future<Song?> song(String id) async {
    final rows = await db.rawQuery(
      'SELECT *, COALESCE(manualLyrics, lyrics) AS resolvedLyrics FROM Songs WHERE id=? AND available=1 AND hidden=0',
      [id],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return Song.fromMap({...row, 'lyrics': row['resolvedLyrics']});
  }

  @override
  Future<void> mergeScan(
    List<Song> songs,
    String source, {
    bool complete = true,
  }) async {
    await db.transaction((txn) async {
      if (complete) {
        await txn.update(
          'Songs',
          {'available': 0},
          where: 'source=?',
          whereArgs: [source],
        );
      }
      final batch = txn.batch();
      for (final song in songs) {
        final data = song.toMap()
          ..remove('isFavorite')
          ..remove('playCount')
          ..remove('lastPlayed');
        final columns = [...data.keys, 'available', 'source'];
        // Upsert preserves playlist membership, favorites, manual lyrics and history.
        batch.rawInsert(
          '''INSERT INTO Songs (${columns.join(',')}) VALUES (${List.filled(columns.length, '?').join(',')})
          ON CONFLICT(id) DO UPDATE SET ${data.keys.where((k) => k != 'id' && k != 'dateAdded').map((k) => '$k=excluded.$k').join(',')}, available=1''',
          [...data.values, 1, source],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> favorite(Song song) async {
    await db.update(
      'Songs',
      {'isFavorite': song.isFavorite ? 0 : 1},
      where: 'id=?',
      whereArgs: [song.id],
    );
  }

  @override
  Future<void> played(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      final changed = await txn.rawUpdate(
        'UPDATE Songs SET playCount=playCount+1, lastPlayed=? WHERE id=?',
        [now, id],
      );
      if (changed == 0) {
        return;
      }
      await txn.insert('PlaybackHistory', {'songId': id, 'playedAt': now});
    });
  }

  Future<void> recordDuration(String id, int milliseconds) async {
    await db.rawUpdate(
      '''UPDATE PlaybackHistory SET playbackDuration=playbackDuration+?
      WHERE id=(SELECT id FROM PlaybackHistory WHERE songId=? ORDER BY id DESC LIMIT 1)''',
      [milliseconds, id],
    );
  }

  Future<void> hide(String id) async {
    await db.update('Songs', {'hidden': 1}, where: 'id=?', whereArgs: [id]);
  }

  Future<void> setLyrics(String id, String lyrics) async {
    await db.update(
      'Songs',
      {'manualLyrics': lyrics},
      where: 'id=?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, Object?>>> playlists() =>
      db.rawQuery('''SELECT p.*, COUNT(s.id) AS songCount FROM Playlists p
    LEFT JOIN PlaylistSongs ps ON ps.playlistId=p.id LEFT JOIN Songs s ON s.id=ps.songId AND s.available=1 AND s.hidden=0
    GROUP BY p.id ORDER BY p.updatedAt DESC''');
  Future<int> createPlaylist(String name) => db.insert('Playlists', {
    'playlistName': name.trim(),
    'createdAt': DateTime.now().millisecondsSinceEpoch,
    'updatedAt': DateTime.now().millisecondsSinceEpoch,
  });
  Future<void> renamePlaylist(int id, String name) async {
    await db.update(
      'Playlists',
      {
        'playlistName': name.trim(),
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id=?',
      whereArgs: [id],
    );
  }

  Future<void> deletePlaylist(int id) async {
    await db.delete('Playlists', where: 'id=?', whereArgs: [id]);
  }

  Future<void> describePlaylist(int id, String description) async {
    await db.update(
      'Playlists',
      {
        'description': description.trim(),
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id=?',
      whereArgs: [id],
    );
  }

  Future<List<Song>> playlistSongs(
    int id, {
    int? limit,
  }) async => (await db.rawQuery(
    '''SELECT s.*, COALESCE(s.manualLyrics,s.lyrics) AS resolvedLyrics FROM Songs s
    JOIN PlaylistSongs ps ON s.id=ps.songId WHERE ps.playlistId=? AND s.available=1 AND s.hidden=0 ORDER BY ps.position ${limit == null ? '' : 'LIMIT ?'}''',
    [id, ?limit],
  )).map((m) => Song.fromMap({...m, 'lyrics': m['resolvedLyrics']})).toList();
  Future<void> addToPlaylist(int id, Iterable<Song> songs) async {
    await db.transaction((txn) async {
      var position = Sqflite.firstIntValue(
        await txn.rawQuery(
          'SELECT COALESCE(MAX(position),-1)+1 FROM PlaylistSongs WHERE playlistId=?',
          [id],
        ),
      )!;
      for (final song in songs) {
        await txn.insert('PlaylistSongs', {
          'playlistId': id,
          'songId': song.id,
          'position': position++,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await txn.update(
        'Playlists',
        {'updatedAt': DateTime.now().millisecondsSinceEpoch},
        where: 'id=?',
        whereArgs: [id],
      );
    });
  }

  Future<void> removeFromPlaylist(int id, String songId) async {
    await db.delete(
      'PlaylistSongs',
      where: 'playlistId=? AND songId=?',
      whereArgs: [id, songId],
    );
  }

  Future<void> reorderPlaylist(int id, List<Song> songs) async {
    await db.transaction((txn) async {
      for (var i = 0; i < songs.length; i++) {
        await txn.update(
          'PlaylistSongs',
          {'position': i},
          where: 'playlistId=? AND songId=?',
          whereArgs: [id, songs[i].id],
        );
      }
    });
  }
}
