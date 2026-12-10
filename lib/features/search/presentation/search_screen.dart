import '../../../shared/widgets/melody_icons.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/music_design.dart';
import '../../../shared/widgets/music_motion.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../library/presentation/library_screen.dart';
import '../../library/domain/song.dart';
import '../../playlists/presentation/playlist_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final controller = TextEditingController();
  Timer? debounce, historyTimer;
  String query = '';
  List<Song>? _library;
  List<Map<String, Object?>>? _playlistLibrary;
  String? _cachedQuery;
  List<Song> _songs = [];
  List<Map<String, Object?>> _playlists = [];
  Map<String, List<MapEntry<String, List<Song>>>> _groups = {};

  void _updateResults(AppController app, String needle) {
    if (identical(_library, app.songs) &&
        identical(_playlistLibrary, app.playlists) &&
        _cachedQuery == needle) {
      return;
    }
    _library = app.songs;
    _playlistLibrary = app.playlists;
    _cachedQuery = needle;
    _songs = needle.isEmpty
        ? []
        : app.songs.where((s) => s.matches(needle)).toList();
    _playlists = needle.isEmpty
        ? []
        : app.playlists
              .where(
                (p) => (p['playlistName'] as String).toLowerCase().contains(
                  needle,
                ),
              )
              .toList();
    _groups = needle.isEmpty
        ? {}
        : {
            for (final category in ['Artists', 'Albums', 'Genres', 'Folders'])
              category: groupSongs(app.songs, category).entries
                  .where((e) => e.key.toLowerCase().contains(needle))
                  .toList(),
          };
  }

  @override
  void dispose() {
    debounce?.cancel();
    historyTimer?.cancel();
    controller.dispose();
    super.dispose();
  }

  void search(String value) {
    debounce?.cancel();
    historyTimer?.cancel();
    debounce = Timer(const Duration(milliseconds: 160), () {
      if (mounted) {
        setState(() => query = value.trim());
      }
    });
    historyTimer = Timer(const Duration(seconds: 2), () async {
      await ref.read(appProvider).preferences.search(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider), needle = query.toLowerCase();
    _updateResults(app, needle);
    final songs = _songs, playlists = _playlists, groups = _groups;
    final noResults =
        songs.isEmpty &&
        playlists.isEmpty &&
        groups.values.every((g) => g.isEmpty);
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          title: const Text(
            'Search',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
          ),
          pinned: true,
          actions: [
            IconButton(
              tooltip: 'Settings',
              onPressed: () => openScreen(context, const SettingsScreen()),
              icon: const MelodyIcon(MelodyGlyph.settings, size: 22),
            ),
          ],
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: TextField(
              controller: controller,
              onChanged: search,
              onSubmitted: (v) => app.preferences.search(v),
              decoration: InputDecoration(
                hintText: 'Songs, artists, albums, and more',
                prefixIcon: const MelodyIcon(MelodyIcons.search, size: 20),
                prefixIconConstraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
                suffixIcon: controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          debounce?.cancel();
                          historyTimer?.cancel();
                          controller.clear();
                          setState(() => query = '');
                        },
                        icon: const MelodyIcon(MelodyIcons.close),
                      ),
              ),
            ),
          ),
        ),
        if (query.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList.list(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Recent searches',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await app.setting('searchHistory', <String>[]);
                      },
                      child: const Text('Clear'),
                    ),
                  ],
                ),
                for (final h in app.preferences.history)
                  ListTile(
                    leading: const MelodyIcon(MelodyIcons.history),
                    title: Text(h),
                    onTap: () {
                      debounce?.cancel();
                      historyTimer?.cancel();
                      FocusScope.of(context).unfocus();
                      controller.text = h;
                      setState(() => query = h);
                    },
                  ),
              ],
            ),
          )
        else if (noResults)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: MelodyIcons.search_off,
              title: 'No matches yet',
              message: 'Try part of a song title or artist name. New phone music appears automatically.',
            ),
          )
        else
          SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 2),
                child: Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Search result for '),
                      TextSpan(
                        text: "'$query'",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                      ),
                    ],
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (songs.isNotEmpty) ...[
                const _SearchHeading('Songs'),
                for (var i = 0; i < songs.length && i < 3; i++)
                  _SearchSongRow(
                    key: ValueKey('search-song-${songs[i].id}'),
                    song: songs[i],
                    onTap: () {
                      app.preferences.search(query);
                      app.audio?.load(songs, index: i);
                    },
                  ),
                Center(
                  child: TextButton(
                    onPressed: () {
                      app.preferences.search(query);
                      FocusScope.of(context).unfocus();
                      openScreen(context, SearchSongsScreen(query: query));
                    },
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Show all songs',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        SizedBox(width: 3),
                        MelodyIcon(MelodyGlyph.forward, size: 17),
                      ],
                    ),
                  ),
                ),
              ],
              for (final entry in groups.entries)
                if (entry.value.isNotEmpty) ...[
                  _SearchHeading(entry.key),
                  for (final group in entry.value.take(20))
                    _SearchCollectionRow(
                      category: entry.key,
                      name: group.key,
                      songs: group.value,
                      query: query,
                    ),
                ],
              if (playlists.isNotEmpty) ...[
                const _SearchHeading('Playlists'),
                ...playlists.map(
                  (p) => Builder(
                    builder: (selectionContext) => ListTile(
                      leading: PlaylistCover(id: p['id'] as int),
                      title: Text(p['playlistName'] as String),
                      onTap: () => openCollection(
                        selectionContext,
                        PlaylistScreen(id: p['id'] as int),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        SliverToBoxAdapter(
          child: SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
        ),
      ],
    );
  }
}

class _SearchHeading extends StatelessWidget {
  final String text;
  const _SearchHeading(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 22, 24, 6),
    child: Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
    ),
  );
}

/// The compact preview and full list use exactly the same playback/menu row.
class _SearchSongRow extends ConsumerWidget {
  final Song song;
  final VoidCallback onTap;
  const _SearchSongRow({super.key, required this.song, required this.onTap});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final active = ref.watch(appProvider).audio?.current?.id == song.id;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          children: [
            RecordArtwork(song: song, size: 43),
            const SizedBox(width: 11),
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 65),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: scheme.outlineVariant, width: .5),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: active
                                    ? scheme.secondary
                                    : scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: song.artist,
                                    style: TextStyle(color: scheme.secondary),
                                  ),
                                  TextSpan(text: ' \u00b7 ${song.album}'),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timeLabel(Duration(milliseconds: song.duration)),
                      style: TextStyle(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(
                      width: 32,
                      child: IconButton(
                        tooltip: 'Options for ${song.title}',
                        padding: EdgeInsets.zero,
                        icon: const MelodyIcon(MelodyGlyph.more, size: 19),
                        onPressed: () => songActions(context, ref, song),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SearchSongsScreen extends ConsumerWidget {
  final String query;
  const SearchSongsScreen({super.key, required this.query});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final songs = app.songs.where((song) => song.matches(query)).toList();
    return PageFrame(
      title: 'Songs',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '"$query" \u00b7 ${songs.length} ${songs.length == 1 ? 'song' : 'songs'}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.secondary,
                ),
              ),
            ),
          ),
          Expanded(
            child: songs.isEmpty
                ? const EmptyState(
                    title: 'No matches yet',
                    message:
                        'These songs may have been removed from your phone.',
                  )
                : ListView.builder(
                    itemCount: songs.length,
                    itemBuilder: (_, index) => _SearchSongRow(
                      key: ValueKey('all-search-song-${songs[index].id}'),
                      song: songs[index],
                      onTap: () => app.audio?.load(songs, index: index),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SearchCollectionRow extends ConsumerWidget {
  final String category, name, query;
  final List<Song> songs;
  const _SearchCollectionRow({
    required this.category,
    required this.name,
    required this.songs,
    required this.query,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.read(appProvider);
    final first = songs.first;
    final scheme = Theme.of(context).colorScheme;
    void open(BuildContext source, {String? heroTag}) {
      app.preferences.search(query);
      openCollection(
        source,
        SongsScreen(
          title: category == 'Albums' ? first.album : name,
          category: category,
          group: name,
          artworkHeroTag: heroTag,
        ),
      );
    }

    if (category == 'Albums') {
      final heroTag = 'search-album-$name';
      final duration = Duration(
        milliseconds: songs.fold<int>(0, (sum, song) => sum + song.duration),
      );
      final minutes = duration.inMinutes;
      final label = minutes == 0
          ? timeLabel(duration)
          : minutes < 60
          ? '$minutes min'
          : '${minutes ~/ 60} hr ${minutes % 60} min';
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 6, 24, 10),
        child: Builder(
          builder: (source) => Material(
            color: scheme.surfaceContainerLow,
            child: InkWell(
              key: ValueKey('search-album-${first.album}-${first.artist}'),
              onTap: () => open(source, heroTag: heroTag),
              child: Row(
                children: [
                  SizedBox(
                    width: 116,
                    height: 86,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Positioned(
                          left: 56,
                          child: RecordArtwork(
                            song: first,
                            size: 60,
                            centerLabel: true,
                          ),
                        ),
                        Hero(
                          tag: heroTag,
                          curve: MusicMotion.curve,
                          reverseCurve: MusicMotion.curve,
                          createRectTween: collectionArtworkTween,
                          child: Artwork(song: first, size: 86, radius: 0),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(9, 10, 8, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            first.album,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            first.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.secondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 9,
                            runSpacing: 3,
                            children: [
                              _CollectionMeta(
                                icon: MelodyGlyph.library,
                                text:
                                    '${songs.length} ${songs.length == 1 ? 'Track' : 'Tracks'}',
                              ),
                              _CollectionMeta(
                                icon: MelodyGlyph.timer,
                                text: label,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Builder(
      builder: (source) => InkWell(
        key: ValueKey('search-${category.toLowerCase()}-$name'),
        onTap: () => open(source),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: scheme.outlineVariant, width: .5),
              ),
            ),
            child: Row(
              children: [
                if (category == 'Artists')
                  SizedBox(
                    width: 44,
                    child: Text(
                      name.isEmpty
                          ? '#'
                          : String.fromCharCodes(name.runes.take(2)),
                      style: const TextStyle(fontSize: 25),
                    ),
                  )
                else
                  Artwork(song: first, size: 43, radius: 3),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: scheme.secondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        category == 'Artists'
                            ? '${songs.map((song) => song.album).toSet().length} ${songs.map((song) => song.album).toSet().length == 1 ? 'album' : 'albums'} \u00b7 ${songs.length} ${songs.length == 1 ? 'Track' : 'Tracks'}'
                            : '${songs.length} ${songs.length == 1 ? 'Track' : 'Tracks'}',
                        style: TextStyle(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Options for $name',
                  icon: const MelodyIcon(MelodyGlyph.more, size: 19),
                  itemBuilder: (_) => ['Play all', 'Shuffle', 'Add to queue']
                      .map(
                        (action) =>
                            PopupMenuItem(value: action, child: Text(action)),
                      )
                      .toList(),
                  onSelected: (action) async {
                    if (action == 'Add to queue') {
                      await app.audio?.append(songs);
                    } else {
                      await app.audio?.setShuffleMode(
                        action == 'Shuffle'
                            ? AudioServiceShuffleMode.all
                            : AudioServiceShuffleMode.none,
                      );
                      await app.audio?.load(songs);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CollectionMeta extends StatelessWidget {
  final MelodyGlyph icon;
  final String text;
  const _CollectionMeta({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      MelodyIcon(
        icon,
        size: 12,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      const SizedBox(width: 4),
      Text(
        text,
        style: TextStyle(
          fontSize: 9,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );
}
