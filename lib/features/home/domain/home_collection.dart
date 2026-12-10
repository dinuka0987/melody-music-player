import '../../library/domain/song.dart';

class HomeCollection {
  final String category;
  final String? group, songId;
  final int? playlistId;
  const HomeCollection(
    this.category, {
    this.group,
    this.songId,
    this.playlistId,
  });
  String get title => group ?? category;
}

/// Recommendations use local listening habits and favorites only.
List<Song> recommendedSongs(List<Song> library) {
  final favorites = library.where((s) => s.isFavorite);
  final artists = favorites
      .map((s) => s.artist)
      .where((s) => s != 'Unknown artist')
      .toSet();
  final genres = favorites
      .map((s) => s.genre)
      .where((s) => s != 'Uncategorized')
      .toSet();
  int score(Song song) =>
      (artists.contains(song.artist) ? 40 : 0) +
      (genres.contains(song.genre) ? 20 : 0) +
      (song.isFavorite ? 10 : 0) +
      song.playCount.clamp(0, 15);
  return library.toList()..sort((a, b) {
    final ranked = score(b).compareTo(score(a));
    if (ranked != 0) {
      return ranked;
    }
    final added = b.dateAdded.compareTo(a.dateAdded);
    return added != 0
        ? added
        : a.title.toLowerCase().compareTo(b.title.toLowerCase());
  });
}
