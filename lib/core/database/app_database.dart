import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  final Database db;
  AppDatabase(this.db);
  static Future<AppDatabase> open() async => AppDatabase(
    await openDatabase(
      p.join(await getDatabasesPath(), 'melody.db'),
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: createSchema,
      onUpgrade: (db, oldVersion, newVersion) async {
        throw StateError(
          'Missing database migration $oldVersion → $newVersion',
        );
      },
    ),
  );
  static Future<void> createSchema(Database db, int version) async {
    await db.execute('''CREATE TABLE Songs (
      id TEXT PRIMARY KEY, title TEXT NOT NULL, artist TEXT NOT NULL, album TEXT NOT NULL,
      genre TEXT NOT NULL, duration INTEGER NOT NULL, filePath TEXT NOT NULL UNIQUE,
      fileName TEXT NOT NULL, fileFormat TEXT NOT NULL, folder TEXT NOT NULL,
      fileSize INTEGER NOT NULL, artworkPath TEXT, bitrate INTEGER, sampleRate INTEGER,
      trackNumber INTEGER, releaseYear INTEGER, dateAdded INTEGER NOT NULL,
      lastPlayed INTEGER, playCount INTEGER NOT NULL DEFAULT 0,
      isFavorite INTEGER NOT NULL DEFAULT 0, lyrics TEXT NOT NULL DEFAULT '',
      manualLyrics TEXT, available INTEGER NOT NULL DEFAULT 1, hidden INTEGER NOT NULL DEFAULT 0,
      source TEXT NOT NULL DEFAULT 'device')''');
    await db.execute('CREATE INDEX songs_title ON Songs(title COLLATE NOCASE)');
    for (final field in [
      'album',
      'artist',
      'genre',
      'folder',
      'lastPlayed',
      'dateAdded',
    ]) {
      await db.execute('CREATE INDEX songs_$field ON Songs($field)');
    }
    await db.execute(
      '''CREATE TABLE Playlists (id INTEGER PRIMARY KEY AUTOINCREMENT,
      playlistName TEXT NOT NULL, description TEXT NOT NULL DEFAULT '', artworkPath TEXT,
      createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL)''',
    );
    await db.execute(
      '''CREATE TABLE PlaylistSongs (id INTEGER PRIMARY KEY AUTOINCREMENT,
      playlistId INTEGER NOT NULL REFERENCES Playlists(id) ON DELETE CASCADE,
      songId TEXT NOT NULL REFERENCES Songs(id) ON DELETE CASCADE,
      position INTEGER NOT NULL, UNIQUE(playlistId, songId))''',
    );
    await db.execute(
      'CREATE INDEX playlist_order ON PlaylistSongs(playlistId, position)',
    );
    await db.execute(
      '''CREATE TABLE PlaybackHistory (id INTEGER PRIMARY KEY AUTOINCREMENT,
      songId TEXT NOT NULL REFERENCES Songs(id) ON DELETE CASCADE,
      playedAt INTEGER NOT NULL, playbackDuration INTEGER NOT NULL DEFAULT 0)''',
    );
    await db.execute(
      'CREATE INDEX history_song ON PlaybackHistory(songId, playedAt)',
    );
    await db.execute(
      '''CREATE TABLE AppSettings (id INTEGER PRIMARY KEY AUTOINCREMENT,
      settingKey TEXT NOT NULL UNIQUE, settingValue TEXT NOT NULL)''',
    );
    await db.execute(
      '''CREATE VIEW Albums AS SELECT album || ' • ' || artist AS id, album AS albumName,
      artist, MAX(artworkPath) AS artworkPath, MAX(releaseYear) AS releaseYear,
      COUNT(*) AS songCount FROM Songs WHERE available=1 AND hidden=0 GROUP BY album, artist''',
    );
    await db.execute(
      '''CREATE VIEW Artists AS SELECT artist AS id, artist AS artistName,
      MAX(artworkPath) AS artworkPath, COUNT(*) AS songCount FROM Songs
      WHERE available=1 AND hidden=0 GROUP BY artist''',
    );
  }
}
