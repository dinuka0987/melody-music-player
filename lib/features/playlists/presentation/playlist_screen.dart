import '../../../app/theme/melody_scaffold.dart';

import '../../../shared/widgets/melody_icons.dart';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/music_design.dart';
import '../../../shared/widgets/music_motion.dart';
import '../../../app/theme/app_theme.dart';
import '../../player/presentation/player_screen.dart';
import '../../library/domain/song.dart';
import 'song_picker_sheet.dart';

Future<int?> createPlaylist(BuildContext context, WidgetRef ref) async {
  final name = await textInput(context, 'New playlist');
  if (name == null) {
    return null;
  }
  final app = ref.read(appProvider);
  int? id;
  await app.run(() async {
    id = await app.repository.createPlaylist(name);
    await app.reload();
  });
  return id;
}

Future<void> choosePlaylist(
  BuildContext context,
  WidgetRef ref,
  List<Song> songs,
) async {
  final app = ref.read(appProvider);
  final id = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              'Add ${songs.length} song${songs.length == 1 ? '' : 's'} to playlist',
              style: Theme.of(c).textTheme.titleLarge,
            ),
          ),
          ListTile(
            leading: const MelodyIcon(MelodyIcons.add),
            title: const Text('Create playlist'),
            onTap: () => Navigator.pop(c, -1),
          ),
          ...app.playlists.map(
            (p) => ListTile(
              leading: const MelodyIcon(MelodyIcons.playlist_play),
              title: Text(p['playlistName'] as String),
              onTap: () => Navigator.pop(c, p['id']),
            ),
          ),
        ],
      ),
    ),
  );
  if (id == null || !context.mounted) {
    return;
  }
  final target = id == -1 ? await createPlaylist(context, ref) : id;
  if (target != null) {
    await app.run(() async {
      await app.repository.addToPlaylist(target, songs);
      await app.reload();
    });
  }
}

Future<void> createAndOpenPlaylist(BuildContext context, WidgetRef ref) async {
  final id = await createPlaylist(context, ref);
  if (id != null && context.mounted) {
    openScreen(context, PlaylistScreen(id: id, addSongsOnOpen: true));
  }
}

class PlaylistsScreen extends ConsumerStatefulWidget {
  final bool asTab;
  const PlaylistsScreen({super.key, this.asTab = false});
  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen> {
  final search = TextEditingController();
  String query = '';
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final playlists = app.playlists
        .where(
          (p) => '${p['playlistName']} ${p['description']}'
              .toLowerCase()
              .contains(query.toLowerCase().trim()),
        )
        .toList();
    final actions = <Widget>[
      IconButton(
        tooltip: 'Create playlist',
        onPressed: () => createAndOpenPlaylist(context, ref),
        icon: const MelodyIcon(MelodyIcons.add),
      ),
    ];
    final content = app.playlists.isEmpty
        ? EmptyState(
            title: 'A mix for every mood',
            message: 'Bring your favorite tracks together in a playlist.',
            action: 'Create playlist',
            onAction: () => createAndOpenPlaylist(context, ref),
          )
        : Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: TextField(
                  controller: search,
                  decoration: InputDecoration(
                    hintText: 'Find a playlist',
                    prefixIcon: const MelodyIcon(MelodyIcons.search, size: 20),
                    prefixIconConstraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear playlist search',
                            onPressed: () {
                              search.clear();
                              setState(() => query = '');
                            },
                            icon: const MelodyIcon(MelodyIcons.close),
                          ),
                  ),
                  onChanged: (value) => setState(() => query = value),
                ),
              ),
              Expanded(
                child: playlists.isEmpty
                    ? const EmptyState(
                        icon: MelodyIcons.search_off,
                        title: 'No matching playlists',
                        message: 'Try another playlist name.',
                      )
                    : ListView.builder(
                        padding: EdgeInsets.fromLTRB(
                          12,
                          12,
                          12,
                          12 + MediaQuery.paddingOf(context).bottom,
                        ),
                        itemCount: playlists.length,
                        itemBuilder: (_, i) {
                          final p = playlists[i];
                          final description = p['description'] as String? ?? '';
                          return Builder(
                            builder: (selectionContext) => Card(
                              child: ListTile(
                                leading: Hero(
                                  tag: 'playlist-${p['id']}',
                                  curve: MusicMotion.curve,
                                  reverseCurve: MusicMotion.curve,
                                  createRectTween: collectionArtworkTween,
                                  child: PlaylistCover(id: p['id'] as int),
                                ),
                                title: Text(p['playlistName'] as String),
                                subtitle: Text(
                                  '${p['songCount']} ${p['songCount'] == 1 ? 'song' : 'songs'}${description.isEmpty ? '' : '\n$description'}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: const MelodyIcon(
                                  MelodyIcons.chevron_right,
                                ),
                                onTap: () => openCollection(
                                  selectionContext,
                                  PlaylistScreen(id: p['id'] as int),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
    return widget.asTab
        ? Column(
            children: [
              AppBar(
                title: const Text('Playlists'),
                automaticallyImplyLeading: false,
                actions: actions,
              ),
              Expanded(child: content),
            ],
          )
        : PageFrame(title: 'Playlists', actions: actions, body: content);
  }
}

class PlaylistCover extends ConsumerWidget {
  final int id;
  final double size;
  const PlaylistCover({super.key, required this.id, this.size = 52});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    return FutureBuilder<List<Song>>(
      future: app.repository.playlistSongs(id, limit: 4),
      builder: (_, snapshot) {
        final songs = snapshot.data ?? [];
        if (songs.length < 4) {
          return Artwork(song: songs.firstOrNull, size: size);
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            width: size,
            height: size,
            child: Column(
              children: [
                for (var row = 0; row < 2; row++)
                  Row(
                    children: [
                      for (var col = 0; col < 2; col++)
                        Artwork(
                          song: songs[row * 2 + col],
                          size: size / 2,
                          radius: 0,
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class PlaylistScreen extends ConsumerStatefulWidget {
  final int id;
  final bool addSongsOnOpen;
  const PlaylistScreen({
    super.key,
    required this.id,
    this.addSongsOnOpen = false,
  });
  @override
  ConsumerState<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends ConsumerState<PlaylistScreen> {
  List<Song>? songs;
  final search = TextEditingController();
  bool searching = false;
  String query = '';

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> addSongs() async {
    await openSongPicker(context, ref, widget.id);
    if (mounted) await refresh();
  }

  Future<void> play({bool shuffle = false, int index = 0}) async {
    final tracks = List<Song>.of(songs ?? []);
    if (tracks.isEmpty) return;
    final audio = ref.read(appProvider).audio;
    await audio?.setShuffleMode(
      shuffle ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
    );
    await audio?.load(tracks, index: index);
  }

  @override
  void initState() {
    super.initState();
    refresh();
    if (widget.addSongsOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) {
          return;
        }
        await openSongPicker(context, ref, widget.id);
        if (mounted) {
          await refresh();
        }
      });
    }
  }

  Future<void> refresh() async {
    final loaded = await ref
        .read(appProvider)
        .repository
        .playlistSongs(widget.id);
    if (mounted) {
      setState(() => songs = loaded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final playlist = app.playlists
        .where((p) => p['id'] == widget.id)
        .firstOrNull;
    final title = playlist?['playlistName'] as String? ?? 'Playlist';
    final tracks = songs ?? <Song>[];
    final entries = tracks
        .asMap()
        .entries
        .where((e) => e.value.matches(query))
        .toList();
    final description = playlist?['description'] as String? ?? '';
    final totalMinutes =
        (tracks.fold<int>(0, (sum, song) => sum + song.duration) / 60000)
            .ceil();
    final scheme = Theme.of(context).colorScheme;
    final headerHeight =
        218.0 + (MediaQuery.textScalerOf(context).scale(50) - 50);
    return MelodyScaffold(
      bottomNavigationBar: const SafeArea(top: false, child: MiniPlayer()),
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: MelodyColors.background,
            foregroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            expandedHeight: headerHeight,
            titleSpacing: 0,
            title: Text(
              '${title.toUpperCase()} PLAYLIST',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w400,
                letterSpacing: .8,
              ),
            ),
            actions: [
              IconButton(
                tooltip: searching
                    ? 'Close playlist search'
                    : 'Search playlist',
                icon: MelodyIcon(
                  searching ? MelodyGlyph.close : MelodyGlyph.search,
                  size: 21,
                ),
                onPressed: () => setState(() {
                  searching = !searching;
                  if (!searching) {
                    search.clear();
                    query = '';
                  }
                }),
              ),
              PopupMenuButton<String>(
                tooltip: 'Playlist options',
                icon: const MelodyIcon(MelodyGlyph.more, size: 21),
                itemBuilder: (_) => [
                  'Add songs',
                  'Shuffle',
                  'Rename',
                  'Edit description',
                  'Add to queue',
                  'Delete',
                ].map((s) => PopupMenuItem(value: s, child: Text(s))).toList(),
                onSelected: (action) async {
                  if (action == 'Add songs') {
                    await addSongs();
                  } else if (action == 'Shuffle') {
                    await play(shuffle: true);
                  } else if (action == 'Rename') {
                    final name = await textInput(
                      context,
                      'Rename playlist',
                      initial: playlist?['playlistName'] as String? ?? '',
                    );
                    if (name != null) {
                      await app.run(() async {
                        await app.repository.renamePlaylist(widget.id, name);
                        await app.reload();
                      });
                    }
                  } else if (action == 'Edit description') {
                    final description = await textInput(
                      context,
                      'Playlist description',
                      initial: playlist?['description'] as String? ?? '',
                      maxLines: 3,
                    );
                    if (description != null) {
                      await app.run(() async {
                        await app.repository.describePlaylist(
                          widget.id,
                          description,
                        );
                        await app.reload();
                      });
                    }
                  } else if (action == 'Add to queue') {
                    await app.audio?.append(songs ?? []);
                  } else if (await confirm(
                    context,
                    'Delete playlist?',
                    'Your music files and favorites will stay on this device.',
                  )) {
                    await app.run(() async {
                      await app.repository.deletePlaylist(widget.id);
                      await app.reload();
                    });
                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                  }
                },
              ),
            ],
            flexibleSpace: LayoutBuilder(
              builder: (_, constraints) => Stack(
                fit: StackFit.expand,
                children: [
                  FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        Hero(
                          tag: 'playlist-${widget.id}',
                          curve: MusicMotion.curve,
                          reverseCurve: MusicMotion.curve,
                          createRectTween: collectionArtworkTween,
                          child: _PlaylistHeaderArtwork(songs: tracks),
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x6619232D),
                                Color(0x4019232D),
                                MelodyColors.background,
                              ],
                              stops: [0, .45, 1],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 24,
                          right: 24,
                          bottom: 75,
                          child: Text(
                            title.toUpperCase(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 27,
                              fontWeight: FontWeight.w600,
                              height: 1.15,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 24,
                          right: 90,
                          bottom: 34,
                          child: Row(
                            children: [
                              const MelodyIcon(
                                MelodyGlyph.library,
                                color: Colors.white,
                                size: 14,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${tracks.length} Tracks',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(width: 15),
                              const MelodyIcon(
                                MelodyGlyph.timer,
                                color: Colors.white,
                                size: 14,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  '${totalMinutes}min',
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (constraints.maxHeight >
                      MediaQuery.paddingOf(context).top + 130)
                    Positioned(
                      right: 24,
                      bottom: 0,
                      child: IconButton.filled(
                        tooltip: 'Play playlist',
                        onPressed: tracks.isEmpty ? null : () => play(),
                        style: IconButton.styleFrom(
                          backgroundColor: MelodyColors.pink,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: MelodyColors.raised,
                          fixedSize: const Size(58, 58),
                          shape: const CircleBorder(),
                        ),
                        icon: const MelodyIcon(MelodyGlyph.play, size: 34),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
          if (searching)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: TextField(
                  controller: search,
                  autofocus: true,
                  onChanged: (value) => setState(() => query = value.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Search this playlist',
                    prefixIcon: MelodyIcon(MelodyGlyph.search, size: 20),
                    prefixIconConstraints: BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                  ),
                ),
              ),
            ),
          if (description.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          if (songs == null)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (tracks.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                title: 'Start your mix',
                message: 'Add songs from your library to this playlist.',
                action: 'Add songs',
                onAction: addSongs,
              ),
            )
          else if (entries.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: MelodyGlyph.searchOff,
                title: 'No matching songs',
                message: 'Try another song or artist name.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 12, 24),
              sliver: SliverReorderableList(
                itemCount: entries.length,
                onReorderItem: (oldIndex, newIndex) async {
                  if (query.isNotEmpty) return;
                  final before = List<Song>.of(songs!);
                  setState(
                    () => songs!.insert(newIndex, songs!.removeAt(oldIndex)),
                  );
                  await app.run(() async {
                    try {
                      await app.repository.reorderPlaylist(
                        widget.id,
                        List<Song>.of(songs!),
                      );
                    } catch (_) {
                      if (mounted) setState(() => songs = before);
                      rethrow;
                    }
                  });
                },
                itemBuilder: (_, rowIndex) {
                  final index = entries[rowIndex].key;
                  final song = app.latest(entries[rowIndex].value);
                  final active = app.audio?.current?.id == song.id;
                  final row = Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => play(index: index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            if (query.isEmpty)
                              ReorderableDragStartListener(
                                index: rowIndex,
                                child: Semantics(
                                  label: 'Reorder ${song.title}',
                                  child: const SizedBox(
                                    width: 28,
                                    height: 48,
                                    child: Center(child: _PlaylistGrip()),
                                  ),
                                ),
                              )
                            else
                              const SizedBox(width: 28),
                            RecordArtwork(song: song, size: 45),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 54,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: scheme.outlineVariant,
                                      width: .5,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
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
                                          const SizedBox(height: 2),
                                          Text(
                                            '${song.artist} \u00b7 ${song.album}',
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
                                    const SizedBox(width: 6),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: scheme.surfaceContainerHigh,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            '${index + 1}',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: scheme.onSurface,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          timeLabel(
                                            Duration(
                                              milliseconds: song.duration,
                                            ),
                                          ),
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                    PopupMenuButton<String>(
                                      tooltip: 'Options for ${song.title}',
                                      icon: const MelodyIcon(
                                        MelodyGlyph.more,
                                        size: 19,
                                      ),
                                      padding: EdgeInsets.zero,
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'options',
                                          child: Text('Song options'),
                                        ),
                                        PopupMenuItem(
                                          value: 'remove',
                                          child: Text('Remove from playlist'),
                                        ),
                                      ],
                                      onSelected: (action) async {
                                        if (action == 'options') {
                                          songActions(context, ref, song);
                                        } else {
                                          await app.run(() async {
                                            await app.repository
                                                .removeFromPlaylist(
                                                  widget.id,
                                                  song.id,
                                                );
                                            await app.reload();
                                            await refresh();
                                          });
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                  return query.isEmpty
                      ? ReorderableDelayedDragStartListener(
                          key: ValueKey(song.id),
                          index: rowIndex,
                          child: row,
                        )
                      : KeyedSubtree(key: ValueKey(song.id), child: row);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _PlaylistHeaderArtwork extends StatelessWidget {
  final List<Song> songs;
  const _PlaylistHeaderArtwork({required this.songs});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, constraints) {
      final size = constraints.maxWidth;
      if (songs.length < 2) {
        return FittedBox(
          fit: BoxFit.cover,
          child: Artwork(song: songs.firstOrNull, size: size, radius: 0),
        );
      }
      return ClipRect(
        child: OverflowBox(
          maxHeight: size,
          alignment: Alignment.center,
          child: SizedBox(
            width: size,
            height: size,
            child: Column(
              children: [
                for (var row = 0; row < 2; row++)
                  Row(
                    children: [
                      for (var col = 0; col < 2; col++)
                        Artwork(
                          song: songs[(row * 2 + col) % songs.length],
                          size: size / 2,
                          radius: 0,
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _PlaylistGrip extends StatelessWidget {
  const _PlaylistGrip();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 13,
    height: 18,
    child: CustomPaint(
      painter: _PlaylistGripPainter(
        Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _PlaylistGripPainter extends CustomPainter {
  final Color color;
  const _PlaylistGripPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var row = 0; row < 3; row++) {
      for (var column = 0; column < 3; column++) {
        canvas.drawCircle(Offset(2 + column * 4.5, 3 + row * 5.5), .85, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PlaylistGripPainter old) => old.color != color;
}

Future<void> openSongPicker(
  BuildContext context,
  WidgetRef ref,
  int playlistId,
) => showPlaylistSongPicker(context, ref, playlistId);
