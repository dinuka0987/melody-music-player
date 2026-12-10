import '../../../shared/widgets/melody_icons.dart';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/common.dart';

class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider), audio = app.audio;
    return PageFrame(
      title: 'Play queue',
      actions: [
        IconButton(
          tooltip: 'Add songs to queue',
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            builder: (c) => SafeArea(
              child: SizedBox(
                height: MediaQuery.sizeOf(c).height * .7,
                child: ListView.builder(
                  itemCount: app.songs.length,
                  itemBuilder: (_, i) => SongTile(
                    song: app.songs[i],
                    onTap: () {
                      audio?.append([app.songs[i]]);
                      Navigator.pop(c);
                    },
                  ),
                ),
              ),
            ),
          ),
          icon: const MelodyIcon(MelodyIcons.add),
        ),
        IconButton(
          tooltip: 'Clear queue',
          onPressed: () async {
            if (await confirm(
              context,
              'Clear the queue?',
              'Playback will stop.',
            )) {
              await audio?.clear();
            }
          },
          icon: const MelodyIcon(MelodyIcons.playlist_remove),
        ),
      ],
      body: audio == null
          ? const SizedBox.shrink()
          : StreamBuilder<List<MediaItem>>(
              stream: audio.queue,
              initialData: audio.queue.value,
              builder: (_, snapshot) => snapshot.data!.isEmpty
                  ? const EmptyState(
                      title: 'Nothing up next',
                      message: 'Add a song, album, or playlist to your queue.',
                    )
                  : StreamBuilder<PlaybackState>(
                      stream: audio.playbackState,
                      initialData: audio.playbackState.value,
                      builder: (_, state) => Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              '${audio.songs.length} songs · ${audio.player.shuffleModeEnabled ? 'Shuffle is on; this is the original queue order' : 'Drag to reorder'}',
                            ),
                          ),
                          Expanded(
                            child: ReorderableListView.builder(
                              itemCount: audio.songs.length,
                              onReorderItem: audio.move,
                              itemBuilder: (_, i) => SongTile(
                                key: ValueKey('queue-$i-${audio.songs[i].id}'),
                                song: audio.songs[i],
                                onTap: () => audio.skipToQueueItem(i),
                                trailing: Padding(
                                  padding: const EdgeInsets.only(right: 32),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (i == state.data!.queueIndex)
                                        MelodyIcon(
                                          MelodyIcons.equalizer,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                      IconButton(
                                        tooltip: 'Remove from queue',
                                        icon: const MelodyIcon(
                                          MelodyIcons.close,
                                        ),
                                        onPressed: () => audio.remove(i),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
    );
  }
}
