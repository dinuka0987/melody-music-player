enum SongSort { title, artist, album, duration, dateAdded, fileSize }

class Song {
  final String id,
      title,
      artist,
      album,
      genre,
      filePath,
      fileName,
      fileFormat,
      folder,
      lyrics;
  final String? artworkPath;
  final int duration, fileSize, dateAdded, playCount;
  final int? bitrate, sampleRate, trackNumber, releaseYear, lastPlayed;
  final bool isFavorite;
  const Song({
    required this.id,
    required this.title,
    this.artist = 'Unknown artist',
    this.album = 'Unknown album',
    this.genre = 'Uncategorized',
    required this.filePath,
    required this.fileName,
    required this.fileFormat,
    this.folder = '',
    this.duration = 0,
    this.fileSize = 0,
    this.dateAdded = 0,
    this.artworkPath,
    this.bitrate,
    this.sampleRate,
    this.trackNumber,
    this.releaseYear,
    this.lastPlayed,
    this.playCount = 0,
    this.isFavorite = false,
    this.lyrics = '',
  });
  factory Song.fromMap(Map<String, dynamic> m) => Song(
    id: m['id'] as String,
    title: m['title'] as String,
    artist: m['artist'] as String? ?? 'Unknown artist',
    album: m['album'] as String? ?? 'Unknown album',
    genre: m['genre'] as String? ?? 'Uncategorized',
    filePath: m['filePath'] as String,
    fileName: m['fileName'] as String? ?? '',
    fileFormat: m['fileFormat'] as String? ?? '',
    folder: m['folder'] as String? ?? '',
    duration: (m['duration'] as num?)?.toInt() ?? 0,
    fileSize: (m['fileSize'] as num?)?.toInt() ?? 0,
    dateAdded: (m['dateAdded'] as num?)?.toInt() ?? 0,
    artworkPath: m['artworkPath'] as String?,
    bitrate: (m['bitrate'] as num?)?.toInt(),
    sampleRate: (m['sampleRate'] as num?)?.toInt(),
    trackNumber: (m['trackNumber'] as num?)?.toInt(),
    releaseYear: (m['releaseYear'] as num?)?.toInt(),
    lastPlayed: (m['lastPlayed'] as num?)?.toInt(),
    playCount: (m['playCount'] as num?)?.toInt() ?? 0,
    isFavorite: m['isFavorite'] == 1,
    lyrics: m['lyrics'] as String? ?? '',
  );
  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'artist': artist,
    'album': album,
    'genre': genre,
    'filePath': filePath,
    'fileName': fileName,
    'fileFormat': fileFormat,
    'folder': folder,
    'duration': duration,
    'fileSize': fileSize,
    'dateAdded': dateAdded,
    'artworkPath': artworkPath,
    'bitrate': bitrate,
    'sampleRate': sampleRate,
    'trackNumber': trackNumber,
    'releaseYear': releaseYear,
    'lastPlayed': lastPlayed,
    'playCount': playCount,
    'isFavorite': isFavorite ? 1 : 0,
    'lyrics': lyrics,
  };
  bool matches(String query) {
    final needle = query.trim().toLowerCase();
    return title.toLowerCase().contains(needle) ||
        artist.toLowerCase().contains(needle) ||
        album.toLowerCase().contains(needle) ||
        genre.toLowerCase().contains(needle) ||
        folder.toLowerCase().contains(needle);
  }
}

List<Song> sortSongs(
  Iterable<Song> songs,
  SongSort sort, {
  bool descending = false,
}) {
  final result = songs.toList();
  final direction = descending ? -1 : 1;
  if (sort == SongSort.title ||
      sort == SongSort.artist ||
      sort == SongSort.album) {
    final keys = <Song, String>{
      for (final song in result)
        song: (switch (sort) {
          SongSort.artist => song.artist,
          SongSort.album => song.album,
          _ => song.title,
        }).toLowerCase(),
    };
    result.sort((a, b) => direction * keys[a]!.compareTo(keys[b]!));
  } else {
    int key(Song song) => switch (sort) {
      SongSort.duration => song.duration,
      SongSort.dateAdded => song.dateAdded,
      _ => song.fileSize,
    };
    result.sort((a, b) => direction * key(a).compareTo(key(b)));
  }
  return result;
}

String timeLabel(Duration d) {
  final seconds = d.inSeconds.clamp(0, 360000);
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
