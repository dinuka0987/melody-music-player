import '../../../shared/widgets/melody_icons.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/common.dart';

Future<void> showPlaylistSongPicker(
  BuildContext context,
  WidgetRef ref,
  int playlistId,
) async {
  final existing = await ref
      .read(appProvider)
      .repository
      .playlistSongs(playlistId);
  if (!context.mounted) {
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _SongPicker(
      playlistId: playlistId,
      existing: existing.map((s) => s.id).toSet(),
    ),
  );
}

class _SongPicker extends ConsumerStatefulWidget {
  final int playlistId;
  final Set<String> existing;
  const _SongPicker({required this.playlistId, required this.existing});
  @override
  ConsumerState<_SongPicker> createState() => _SongPickerState();
}

class _SongPickerState extends ConsumerState<_SongPicker> {
  final selected = <String>{};
  String query = '';
  String? error;
  bool saving = false;
  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final songs = app.songs.where((s) => s.matches(query)).toList();
    final available = songs
        .where((s) => !widget.existing.contains(s.id))
        .map((s) => s.id)
        .toSet();
    final chosen = app.songs.where((s) => selected.contains(s.id)).toList();
    final allSelected = available.isNotEmpty && selected.containsAll(available);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final height = (MediaQuery.sizeOf(context).height * .8 - inset).clamp(
      220.0,
      MediaQuery.sizeOf(context).height * .8,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: SafeArea(
        child: SizedBox(
          height: height,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Add songs',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: saving || available.isEmpty
                          ? null
                          : () => setState(() {
                              if (allSelected) {
                                selected.removeAll(available);
                              } else {
                                selected.addAll(available);
                              }
                            }),
                      child: Text(
                        allSelected ? 'Deselect shown' : 'Select shown',
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close song picker',
                      onPressed: saving ? null : () => Navigator.pop(context),
                      icon: const MelodyIcon(MelodyIcons.close),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  enabled: !saving,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    hintText: 'Search your phone’s music',
                    prefixIcon: MelodyIcon(MelodyIcons.search, size: 20),
                    prefixIconConstraints: BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                  ),
                  onChanged: (value) => setState(() => query = value),
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                ),
              ),
              if (selected.isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: saving ? null : () => setState(selected.clear),
                    child: Text('Clear selection (${chosen.length})'),
                  ),
                ),
              Expanded(
                child: app.songs.isEmpty
                    ? EmptyState(
                        title: 'No music available',
                        message: 'Allow audio access to find songs already stored on your phone.',
                        action: app.scanning
                            ? 'Finding music…'
                            : 'Find music on my phone',
                        onAction: app.scanning
                            ? null
                            : () async {
                                if (app.permission == 'permanentlyDenied') {
                                  await app.device.openSettings();
                                } else {
                                  await app.scan(requestPermission: true);
                                }
                              },
                      )
                    : songs.isEmpty
                    ? const EmptyState(
                        icon: MelodyIcons.search_off,
                        title: 'No matching songs',
                        message: 'Try another title, artist, or album.',
                      )
                    : ListView.builder(
                        itemCount: songs.length,
                        itemBuilder: (_, i) {
                          final song = songs[i],
                              alreadyAdded = widget.existing.contains(song.id);
                          return CheckboxListTile(
                            value: alreadyAdded || selected.contains(song.id),
                            secondary: Artwork(
                              song: song,
                              size: 44,
                              radius: 10,
                            ),
                            title: Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              alreadyAdded
                                  ? '${song.artist} · Already added'
                                  : song.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onChanged: saving || alreadyAdded
                                ? null
                                : (value) => setState(() {
                                    if (value == true) {
                                      selected.add(song.id);
                                    } else {
                                      selected.remove(song.id);
                                    }
                                  }),
                          );
                        },
                      ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  icon: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const MelodyIcon(MelodyIcons.playlist_add),
                  onPressed: saving || chosen.isEmpty
                      ? null
                      : () async {
                          setState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await app.repository.addToPlaylist(
                              widget.playlistId,
                              chosen,
                            );
                            await app.reload();
                            if (context.mounted) {
                              Navigator.pop(context);
                            }
                          } catch (_) {
                            if (mounted) {
                              setState(() {
                                saving = false;
                                error = 'Could not add these songs. Please try again.';
                              });
                            }
                          }
                        },
                  label: Text(
                    saving
                        ? 'Adding songs…'
                        : 'Add ${chosen.length} ${chosen.length == 1 ? 'song' : 'songs'}',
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
