import '../../../shared/widgets/melody_icons.dart';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/music_design.dart';
import '../../library/domain/song.dart';
import '../../library/presentation/library_screen.dart';
import '../../playlists/presentation/playlist_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../domain/home_collection.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final scroll = ScrollController();
  final playlistsSection = GlobalKey();
  HomeCollection? selection;
  List<Song>? playlistSongs;
  void select(HomeCollection collection) {
    setState(() {
      selection = collection;
      playlistSongs = null;
    });
    if (collection.playlistId != null) {
      final app = ref.read(appProvider);
      app.run(() async {
        final songs = await app.repository.playlistSongs(
          collection.playlistId!,
        );
        if (mounted && identical(selection, collection)) {
          setState(() => playlistSongs = songs);
        }
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final target =
          collection.category == 'Playlists' && collection.playlistId == null
          ? playlistsSection.currentContext
          : null;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
          alignment: .1,
        );
        return;
      }
      if (collection.category == 'Playlists' &&
          collection.playlistId == null &&
          ref.read(appProvider).playlists.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Create playlists from the Playlists tab.'),
          ),
        );
      }
      if (mounted && scroll.hasClients) {
        scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void selectSong(Song song) {
    final app = ref.read(appProvider);
    app.audio?.load([song]);
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final colors = Theme.of(context).colorScheme;
    final selected = selection;
    final songs =
        playlistSongs ??
        (selected?.playlistId != null
            ? <Song>[]
            : selected?.group != null
            ? app.songs
                  .where(
                    (s) => groupKey(s, selected!.category) == selected.group,
                  )
                  .toList()
            : selected?.category == 'Favorites'
            ? app.songs.where((s) => s.isFavorite).toList()
            : app.songs);
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    return CustomScrollView(
      controller: scroll,
      slivers: [
        SliverAppBar(
          title: const MelodyWordmark(),
          actions: [
            IconButton(
              tooltip: 'Settings',
              onPressed: () => openScreen(context, const SettingsScreen()),
              icon: const MelodyIcon(MelodyIcons.settings_outlined),
            ),
          ],
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting,',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Find your rhythm.',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.alphaBlend(
                          colors.primary.withValues(alpha: .14),
                          colors.surfaceContainerHigh,
                        ),
                        colors.surfaceContainerLow,
                      ],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'All your favorites.\nOne perfect moment.',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: app.scanning
                            ? null
                            : app.songs.isEmpty
                            ? (app.permission == 'permanentlyDenied'
                                  ? app.device.openSettings
                                  : () => app.scan(requestPermission: true))
                            : () async {
                                await app.audio?.setShuffleMode(
                                  AudioServiceShuffleMode.all,
                                );
                                await app.audio?.load(app.songs);
                              },
                        icon: MelodyIcon(
                          app.songs.isEmpty
                              ? MelodyIcons.radar
                              : MelodyIcons.shuffle,
                        ),
                        label: Text(
                          app.songs.isEmpty
                              ? (app.scanning
                                    ? 'Finding your music…'
                                    : 'Find music on my phone')
                              : 'Shuffle all',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final category in [
          'Recommended for you',
          'Recently played',
          'Favorites',
        ])
          SliverToBoxAdapter(
            child: _SongSection(
              title: category,
              songs:
                  (category == 'Recommended for you'
                          ? recommendedSongs(songs)
                          : songsForCategory(songs, category))
                      .take(
                        selected?.category == category ||
                                selected?.category == 'All songs'
                            ? songs.length
                            : 10,
                      )
                      .toList(),
              onSelect: selectSong,
            ),
          ),
        if (app.playlists.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              key: playlistsSection,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionTitle(title: 'Made by you'),
                  ...app.playlists
                      .take(4)
                      .map(
                        (p) => ListTile(
                          minTileHeight: 80,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          horizontalTitleGap: 16,
                          leading: PlaylistCover(id: p['id'] as int),
                          title: Text(
                            p['playlistName'] as String,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(height: 1.4),
                          ),
                          subtitle: Text('${p['songCount']} songs'),
                          onTap: () => select(
                            HomeCollection(
                              'Playlists',
                              group: p['playlistName'] as String,
                              playlistId: p['id'] as int,
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        if (songs.any((s) => s.lastPlayed != null))
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionTitle(title: 'Albums on repeat'),
                  ...groupSongs(
                        songsForCategory(songs, 'Recently played'),
                        'Albums',
                      ).entries
                      .take(4)
                      .map(
                        (e) => ListTile(
                          minTileHeight: 80,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          horizontalTitleGap: 16,
                          leading: Artwork(song: e.value.first),
                          title: Text(
                            e.key,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(height: 1.4),
                          ),
                          onTap: () =>
                              select(HomeCollection('Albums', group: e.key)),
                        ),
                      ),
                ],
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

class _SongSection extends ConsumerWidget {
  final String title;
  final List<Song> songs;
  final ValueChanged<Song> onSelect;
  const _SongSection({
    required this.title,
    required this.songs,
    required this.onSelect,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) => songs.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(left: 24, top: 4, bottom: 22),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: _SectionTitle(title: title),
              ),
              SizedBox(
                height: 200,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: songs.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (_, i) => SizedBox(
                    width: 140,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => onSelect(songs[i]),
                      onLongPress: () => songActions(context, ref, songs[i]),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Artwork(song: songs[i], size: 140, radius: 5),
                          const SizedBox(height: 10),
                          Text(
                            songs[i].title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            songs[i].artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
}
