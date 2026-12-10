import '../../../shared/widgets/melody_icons.dart';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/music_design.dart';
import '../../../shared/widgets/music_motion.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../playlists/presentation/playlist_screen.dart';
import '../domain/song.dart';

const libraryCategories = <(String, MelodyGlyph)>[
  ('All songs', MelodyIcons.music_note_rounded),
  ('Albums', MelodyIcons.album_outlined),
  ('Artists', MelodyIcons.people_outline),
  ('Genres', MelodyIcons.auto_awesome_mosaic_outlined),
  ('Playlists', MelodyIcons.playlist_play_rounded),
  ('Favorites', MelodyIcons.favorite_outline),
  ('Folders', MelodyIcons.folder_outlined),
  ('Recently added', MelodyIcons.new_releases_outlined),
  ('Recently played', MelodyIcons.history_rounded),
  ('Most played', MelodyIcons.bar_chart_rounded),
];

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});
  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  static const tabs = ['All songs', 'Artists', 'Albums', 'Genres', 'Folders'];
  int selectedIndex = 0;
  String get selected => tabs[selectedIndex];
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppBar(
          title: const Text('Your library'),
          actions: [
            IconButton(
              tooltip: 'Settings',
              onPressed: () => openScreen(context, const SettingsScreen()),
              icon: const MelodyIcon(MelodyIcons.settings_outlined),
            ),
          ],
        ),
        MusicCategoryBar(
          categories: tabs,
          selected: selected,
          onSelected: (value) =>
              setState(() => selectedIndex = tabs.indexOf(value)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(24)),
            child: MusicTabView(
              index: selectedIndex,
              onSwipe: (index) => setState(() => selectedIndex = index),
              children: [
                const SongsScreen(title: 'All songs', embedded: true),
                for (final category in tabs.skip(1))
                  GroupsScreen(category: category, embedded: true),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

List<Song> songsForCategory(List<Song> songs, String category) =>
    switch (category) {
      'Favorites' => songs.where((s) => s.isFavorite).toList(),
      'Recently added' => sortSongs(
        songs,
        SongSort.dateAdded,
        descending: true,
      ),
      'Recently played' =>
        (songs.where((s) => s.lastPlayed != null).toList()
          ..sort((a, b) => b.lastPlayed!.compareTo(a.lastPlayed!))),
      'Most played' =>
        (songs.where((s) => s.playCount > 0).toList()
          ..sort((a, b) => b.playCount.compareTo(a.playCount))),
      _ => songs,
    };

void openCategory(BuildContext context, String category) => openScreen(
  context,
  category == 'Playlists'
      ? const PlaylistsScreen()
      : ['Albums', 'Artists', 'Genres', 'Folders'].contains(category)
      ? GroupsScreen(category: category)
      : SongsScreen(title: category),
);

String groupKey(Song s, String category) => switch (category) {
  'Albums' => '${s.album} • ${s.artist}',
  'Artists' => s.artist,
  'Genres' => s.genre,
  _ => s.folder,
};

Map<String, List<Song>> groupSongs(List<Song> songs, String category) {
  final groups = <String, List<Song>>{};
  for (final song in songs) {
    groups.putIfAbsent(groupKey(song, category), () => []).add(song);
  }
  return Map.fromEntries(
    groups.entries.toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase())),
  );
}

class GroupsScreen extends ConsumerWidget {
  final String category;
  final bool embedded;
  const GroupsScreen({
    super.key,
    required this.category,
    this.embedded = false,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = groupSongs(
      ref.watch(appProvider).songs,
      category,
    ).entries.toList();
    final body = groups.isEmpty
        ? const EmptyState(
            title: 'A little quiet here',
            message:
                'Allow audio access to discover music stored on your phone.',
          )
        : ListView.builder(
            padding: EdgeInsets.only(
              bottom: 20 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: groups.length,
            itemBuilder: (context, i) => Builder(
              builder: (selectionContext) {
                final group = groups[i];
                final heroTag = ['Albums', 'Genres'].contains(category)
                    ? 'collection-$category-${group.key}'
                    : null;
                void open() => openCollection(
                  selectionContext,
                  SongsScreen(
                    title: group.key,
                    category: category,
                    group: group.key,
                    artworkHeroTag: heroTag,
                  ),
                );
                if (category == 'Genres') {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: GenreSelectionCard(
                      title: group.key,
                      songs: group.value,
                      heroTag: heroTag!,
                      onTap: open,
                    ),
                  );
                }
                final letter = group.key.isEmpty
                    ? '#'
                    : group.key[0].toUpperCase();
                final previousLetter = i == 0 || groups[i - 1].key.isEmpty
                    ? ''
                    : groups[i - 1].key[0].toUpperCase();
                return Column(
                  children: [
                    if (category == 'Artists' && letter != previousLetter)
                      AlphabetHeading(letter),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 7,
                      ),
                      leading: category == 'Artists'
                          ? SizedBox(
                              width: 50,
                              child: Center(
                                child: Text(
                                  group.key.length > 1
                                      ? group.key.substring(0, 2)
                                      : letter,
                                  style: const TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                          : category == 'Folders'
                          ? const MelodyIcon(
                              MelodyIcons.folder_outlined,
                              size: 34,
                            )
                          : Hero(
                              tag: heroTag!,
                              curve: MusicMotion.curve,
                              reverseCurve: MusicMotion.curve,
                              createRectTween: collectionArtworkTween,
                              child: Artwork(
                                song: group.value.first,
                                size: 58,
                                radius: 2,
                              ),
                            ),
                      title: Text(
                        group.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                      subtitle: Text(
                        category == 'Artists'
                            ? '${group.value.map((s) => s.album).toSet().length} albums · ${group.value.length} tracks'
                            : '${group.value.length} tracks · ${timeLabel(Duration(milliseconds: group.value.fold<int>(0, (sum, s) => sum + s.duration)))}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      trailing: const MelodyIcon(
                        MelodyIcons.chevron_right,
                        size: 20,
                      ),
                      onTap: open,
                    ),
                    const Padding(
                      padding: EdgeInsets.only(left: 90, right: 24),
                      child: Divider(),
                    ),
                  ],
                );
              },
            ),
          );
    return embedded ? body : PageFrame(title: category, body: body);
  }
}

class SongsScreen extends ConsumerStatefulWidget {
  final String title;
  final String? category, group, artworkHeroTag;
  final bool embedded;
  const SongsScreen({
    super.key,
    required this.title,
    this.category,
    this.group,
    this.artworkHeroTag,
    this.embedded = false,
  });
  @override
  ConsumerState<SongsScreen> createState() => _SongsScreenState();
}

class _SongsScreenState extends ConsumerState<SongsScreen> {
  late SongSort sort;
  bool descending = false, grid = false;
  @override
  void initState() {
    super.initState();
    sort = SongSort
        .values[ref.read(appProvider).preferences.get('sort', 0).clamp(0, 5)];
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final tracks = songsForCategory(app.songs, widget.title)
        .where(
          (s) =>
              widget.group == null ||
              groupKey(s, widget.category!) == widget.group,
        )
        .toList();
    final preserve = [
      'Recently added',
      'Recently played',
      'Most played',
    ].contains(widget.title);
    final songs = preserve
        ? tracks
        : sortSongs(tracks, sort, descending: descending);
    final actions = <Widget>[
      IconButton(
        tooltip: 'Add collection to queue',
        onPressed: songs.isEmpty ? null : () => app.audio?.append(songs),
        icon: const MelodyIcon(MelodyIcons.queue_music),
      ),
      IconButton(
        tooltip: grid ? 'List view' : 'Grid view',
        onPressed: () => setState(() => grid = !grid),
        icon: MelodyIcon(grid ? MelodyIcons.view_list : MelodyIcons.grid_view),
      ),
    ];
    final body = songs.isEmpty
        ? EmptyState(
            title: 'No songs yet',
            message: widget.title == 'Favorites'
                ? 'Tap the heart on a song to save it here.'
                : 'Allow audio access to find the songs stored on your phone.',
            action: 'Find music on my phone',
            onAction: () => app.scan(requestPermission: true),
          )
        : Column(
            children: [
              if (widget.group != null)
                CollectionBanner(
                  title: widget.title,
                  heroTag: widget.artworkHeroTag,
                  song: songs.first,
                  subtitle:
                      '${songs.length} tracks · ${timeLabel(Duration(milliseconds: songs.fold<int>(0, (sum, s) => sum + s.duration)))}',
                  onPlay: () => app.audio?.load(songs),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () => app.audio?.load(songs),
                        icon: const MelodyIcon(MelodyIcons.play_arrow_rounded),
                        label: const Text('Play all'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await app.audio?.setShuffleMode(
                            AudioServiceShuffleMode.all,
                          );
                          await app.audio?.load(songs);
                        },
                        icon: const MelodyIcon(MelodyIcons.shuffle),
                        label: const Text('Shuffle'),
                      ),
                      if (!preserve)
                        PopupMenuButton<SongSort>(
                          tooltip: 'Sort songs',
                          initialValue: sort,
                          onSelected: (s) => setState(() => sort = s),
                          itemBuilder: (_) => SongSort.values
                              .map(
                                (s) => PopupMenuItem(
                                  value: s,
                                  child: Text(sortLabel(s)),
                                ),
                              )
                              .toList(),
                          icon: const MelodyIcon(MelodyIcons.sort),
                        ),
                      if (!preserve)
                        IconButton(
                          tooltip: descending
                              ? 'Sort ascending'
                              : 'Sort descending',
                          onPressed: () =>
                              setState(() => descending = !descending),
                          icon: MelodyIcon(
                            descending ? MelodyIcons.south : MelodyIcons.north,
                          ),
                        ),
                      Text('${songs.length} songs'),
                      if (widget.embedded) ...actions,
                    ],
                  ),
                ),
              ),
              Expanded(
                child: grid
                    ? LayoutBuilder(
                        builder: (_, c) => GridView.builder(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            16,
                            16,
                            16 + MediaQuery.paddingOf(context).bottom,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: (c.maxWidth / 170)
                                    .floor()
                                    .clamp(2, 6),
                                childAspectRatio: .76,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                              ),
                          itemCount: songs.length,
                          itemBuilder: (_, i) => InkWell(
                            onTap: () => app.audio?.load(songs, index: i),
                            onLongPress: () =>
                                songActions(context, ref, songs[i]),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: LayoutBuilder(
                                    builder: (_, c) => Artwork(
                                      song: songs[i],
                                      size: c.maxWidth,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  songs[i].title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  songs[i].artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                SizedBox(
                                  height: 28,
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      tooltip: 'Song options',
                                      icon: const MelodyIcon(
                                        MelodyIcons.more_horiz,
                                      ),
                                      onPressed: () =>
                                          songActions(context, ref, songs[i]),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        itemCount: songs.length,
                        itemBuilder: (_, i) {
                          final letter = songs[i].title.isEmpty
                              ? '#'
                              : songs[i].title[0].toUpperCase();
                          final previous = i == 0 || songs[i - 1].title.isEmpty
                              ? ''
                              : songs[i - 1].title[0].toUpperCase();
                          return Column(
                            children: [
                              if (sort == SongSort.title &&
                                  !preserve &&
                                  widget.group == null &&
                                  letter != previous)
                                AlphabetHeading(letter),
                              SongTile(
                                song: songs[i],
                                onTap: () => app.audio?.load(songs, index: i),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );
    return widget.embedded
        ? body
        : PageFrame(title: widget.title, actions: actions, body: body);
  }
}

String sortLabel(SongSort s) => switch (s) {
  SongSort.dateAdded => 'Date added',
  SongSort.fileSize => 'File size',
  _ => '${s.name[0].toUpperCase()}${s.name.substring(1)}',
};
