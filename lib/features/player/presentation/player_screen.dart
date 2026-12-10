import '../../../app/theme/melody_scaffold.dart';

import '../../../shared/widgets/melody_icons.dart';

import 'dart:math' as math;

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/music_design.dart';
import '../../../shared/widgets/music_motion.dart';
import '../../library/domain/song.dart';
import '../data/melody_audio_handler.dart';
import 'song_details_screen.dart';
import 'turntable.dart';
import 'player_artwork_background.dart';

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final audio = app.audio;
    if (audio == null) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    return StreamBuilder<MediaItem?>(
      stream: audio.mediaItem,
      initialData: audio.mediaItem.value,
      builder: (_, item) {
        if (item.data == null) {
          return const SizedBox.shrink();
        }
        final song = audio.current;
        return StreamBuilder<PlaybackState>(
          stream: audio.playbackState,
          initialData: audio.playbackState.value,
          builder: (_, snapshot) {
            final state = snapshot.data!;
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
              child: Material(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(32),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: PlayerArtworkBackground(
                        artworkPath: song == null
                            ? null
                            : app.latest(song).artworkPath,
                        compact: true,
                      ),
                    ),
                    Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: () => openScreen(context, const PlayerScreen()),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StreamBuilder<Duration>(
                              stream: audio.player.positionStream,
                              initialData: audio.player.position,
                              builder: (_, p) => LinearProgressIndicator(
                                minHeight: 2,
                                backgroundColor: scheme.outlineVariant,
                                value:
                                    ((p.data ?? Duration.zero).inMilliseconds /
                                            math.max(
                                              1,
                                              item
                                                      .data!
                                                      .duration
                                                      ?.inMilliseconds ??
                                                  0,
                                            ))
                                        .clamp(0, 1),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                              child: Row(
                                children: [
                                  Hero(
                                    tag: 'now-playing-artwork',
                                    transitionOnUserGestures: true,
                                    flightShuttleBuilder: recordArtworkFlight(
                                      audio.current,
                                    ),
                                    child: RecordArtwork(
                                      song: audio.current,
                                      size: 42,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.data!.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: scheme.secondary,
                                          ),
                                        ),
                                        Text(
                                          item.data!.artist ?? 'Unknown artist',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Previous song',
                                    onPressed: audio.skipToPrevious,
                                    icon: const MelodyIcon(
                                      MelodyIcons.skip_previous_outlined,
                                      size: 22,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: state.playing ? 'Pause' : 'Play',
                                    style: IconButton.styleFrom(
                                      backgroundColor:
                                          scheme.surfaceContainerHigh,
                                    ),
                                    onPressed: state.playing
                                        ? audio.pause
                                        : audio.play,
                                    icon: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      child: MelodyIcon(
                                        state.playing
                                            ? MelodyIcons.pause_rounded
                                            : MelodyIcons.play_arrow_outlined,
                                        key: ValueKey(state.playing),
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Next song',
                                    onPressed: audio.skipToNext,
                                    icon: const MelodyIcon(
                                      MelodyIcons.skip_next_outlined,
                                      size: 22,
                                    ),
                                  ),
                                ],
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
          },
        );
      },
    );
  }
}

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider), audio = app.audio;
    final scheme = Theme.of(context).colorScheme;
    if (audio == null) {
      return const MelodyScaffold(
        body: EmptyState(
          title: 'Audio unavailable',
          message: 'Restart Melody to initialize audio playback.',
        ),
      );
    }
    return StreamBuilder<MediaItem?>(
      stream: audio.mediaItem,
      initialData: audio.mediaItem.value,
      builder: (_, item) {
        final song = audio.current;
        return MelodyScaffold(
          background: PlayerArtworkBackground(
            artworkPath: song == null ? null : app.latest(song).artworkPath,
          ),
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(kToolbarHeight),
            child: PlayerCollapseRegion(
              key: const ValueKey('player-header-drag'),
              child: AppBar(
                centerTitle: true,
                leading: IconButton(
                  tooltip: 'Close player',
                  onPressed: () => Navigator.pop(context),
                  icon: const MelodyIcon(MelodyIcons.chevron_left),
                ),
                title: const Text(
                  'NOW PLAYING',
                  style: TextStyle(fontSize: 12, letterSpacing: 1.8),
                ),
                actions: [
                  if (song != null)
                    IconButton(
                      tooltip: 'Song options',
                      onPressed: () => songActions(context, ref, song),
                      icon: const MelodyIcon(MelodyIcons.more_vert),
                    ),
                ],
              ),
            ),
          ),
          body: song == null
              ? const EmptyState(
                  title: 'Your queue is clear',
                  message:
                      'Choose a song from your library to start listening.',
                )
              : StreamBuilder<PlaybackState>(
                  stream: audio.playbackState,
                  initialData: audio.playbackState.value,
                  builder: (_, snapshot) {
                    final state = snapshot.data!, latest = app.latest(song);
                    return LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 500),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                24,
                                12,
                                24,
                                28,
                              ),
                              child: Column(
                                children: [
                                  StreamBuilder<Duration>(
                                    stream: audio.player.positionStream,
                                    initialData: audio.player.position,
                                    builder: (_, position) => Turntable(
                                      song: song,
                                      playing: state.playing,
                                      position: position.data ?? Duration.zero,
                                      duration:
                                          item.data?.duration ??
                                          Duration(milliseconds: song.duration),
                                      onSeek: audio.seek,
                                      size: math
                                          .min(
                                            constraints.maxWidth - 48,
                                            constraints.maxHeight * .46,
                                          )
                                          .clamp(180.0, 340.0),
                                    ),
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      IconButton(
                                        tooltip:
                                            'Shuffle ${audio.player.shuffleModeEnabled ? 'on' : 'off'}',
                                        color: audio.player.shuffleModeEnabled
                                            ? scheme.primary
                                            : scheme.onSurfaceVariant,
                                        onPressed: () => audio.setShuffleMode(
                                          audio.player.shuffleModeEnabled
                                              ? AudioServiceShuffleMode.none
                                              : AudioServiceShuffleMode.all,
                                        ),
                                        icon: const MelodyIcon(
                                          MelodyIcons.shuffle,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: latest.isFavorite
                                            ? 'Remove from favorites'
                                            : 'Add to favorites',
                                        onPressed: () => app.favorite(latest),
                                        color: scheme.primary,
                                        icon: MelodyIcon(
                                          latest.isFavorite
                                              ? MelodyIcons.favorite
                                              : MelodyIcons.favorite_outline,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip:
                                            'Repeat ${audio.player.loopMode.name}',
                                        color:
                                            audio.player.loopMode !=
                                                LoopMode.off
                                            ? scheme.primary
                                            : scheme.onSurfaceVariant,
                                        onPressed: () => audio.setRepeatMode(
                                          switch (audio.player.loopMode) {
                                            LoopMode.off =>
                                              AudioServiceRepeatMode.all,
                                            LoopMode.all =>
                                              AudioServiceRepeatMode.one,
                                            LoopMode.one =>
                                              AudioServiceRepeatMode.none,
                                          },
                                        ),
                                        icon: MelodyIcon(
                                          audio.player.loopMode == LoopMode.one
                                              ? MelodyIcons.repeat_one
                                              : MelodyIcons.repeat,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    song.artist,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 250),
                                    child: Text(
                                      song.title,
                                      key: ValueKey(song.id),
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: scheme.secondary,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    song.album,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                  const SizedBox(height: 15),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      IconButton(
                                        tooltip: 'Previous song',
                                        onPressed: audio.skipToPrevious,
                                        icon: const MelodyIcon(
                                          MelodyIcons.fast_rewind,
                                          size: 34,
                                        ),
                                      ),
                                      const SizedBox(width: 24),
                                      SizedBox(
                                        width: 70,
                                        height: 70,
                                        child: IconButton(
                                          tooltip: state.playing
                                              ? 'Pause'
                                              : 'Play',
                                          onPressed: state.playing
                                              ? audio.pause
                                              : audio.play,
                                          icon:
                                              state.processingState ==
                                                      AudioProcessingState
                                                          .loading ||
                                                  state.processingState ==
                                                      AudioProcessingState
                                                          .buffering
                                              ? const SizedBox(
                                                  width: 30,
                                                  height: 30,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                      ),
                                                )
                                              : AnimatedSwitcher(
                                                  duration: const Duration(
                                                    milliseconds: 180,
                                                  ),
                                                  child: MelodyIcon(
                                                    state.playing
                                                        ? MelodyIcons
                                                              .pause_rounded
                                                        : MelodyIcons
                                                              .play_arrow_outlined,
                                                    key: ValueKey(
                                                      state.playing,
                                                    ),
                                                    size: 54,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(width: 24),
                                      IconButton(
                                        tooltip: 'Next song',
                                        onPressed: audio.skipToNext,
                                        icon: const MelodyIcon(
                                          MelodyIcons.fast_forward,
                                          size: 34,
                                        ),
                                      ),
                                    ],
                                  ),
                                  _QueuePreview(audio: audio),
                                  const SizedBox(height: 14),
                                  StreamBuilder<double>(
                                    stream: audio.player.volumeStream,
                                    initialData: audio.volume,
                                    builder: (_, volume) => Row(
                                      children: [
                                        const MelodyIcon(
                                          MelodyIcons.volume_down_outlined,
                                          size: 18,
                                        ),
                                        Expanded(
                                          child: Slider(
                                            label: 'Playback volume',
                                            value: volume.data!.clamp(0, 1),
                                            onChanged: audio.setVolume,
                                          ),
                                        ),
                                        const MelodyIcon(
                                          MelodyIcons.volume_up_outlined,
                                          size: 18,
                                        ),
                                      ],
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => openScreen(
                                      context,
                                      SongDetailsScreen(song: song),
                                    ),
                                    child: const Text('Track details'),
                                  ),
                                  if (app.error != null)
                                    Text(
                                      app.error!,
                                      style: TextStyle(color: scheme.error),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _QueuePreview extends StatelessWidget {
  final MelodyAudioHandler audio;
  const _QueuePreview({required this.audio});
  @override
  Widget build(BuildContext context) => StreamBuilder<List<MediaItem>>(
    stream: audio.queue,
    initialData: audio.queue.value,
    builder: (_, snapshot) {
      final order = audio.player.effectiveIndices;
      final current = order.indexOf(audio.player.currentIndex ?? -1);
      final next = current >= 0 && current + 1 < order.length
          ? order[current + 1]
          : null;
      final previous = current > 0 ? order[current - 1] : null;
      return Column(
        children: [
          for (final entry in [('UP NEXT', next), ('PREVIOUS', previous)])
            if (entry.$2 != null && entry.$2! < audio.songs.length) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 13, bottom: 5),
                  child: Text(
                    entry.$1,
                    style: const TextStyle(fontSize: 9, letterSpacing: 1.2),
                  ),
                ),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: RecordArtwork(song: audio.songs[entry.$2!], size: 39),
                title: Text(
                  audio.songs[entry.$2!].title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ),
                subtitle: Text(
                  '${audio.songs[entry.$2!].artist} · ${timeLabel(Duration(milliseconds: audio.songs[entry.$2!].duration))}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                trailing: IconButton(
                  tooltip: 'Play ${entry.$1.toLowerCase()} song',
                  onPressed: () => audio.skipToQueueItem(entry.$2!),
                  icon: const MelodyIcon(MelodyIcons.play_arrow_outlined),
                ),
                onTap: () => audio.skipToQueueItem(entry.$2!),
              ),
            ],
        ],
      );
    },
  );
}
