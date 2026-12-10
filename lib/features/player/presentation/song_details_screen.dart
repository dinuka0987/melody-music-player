import '../../../app/theme/melody_scaffold.dart';

import '../../../shared/widgets/melody_icons.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/common.dart';
import '../../library/domain/song.dart';
import '../domain/lyrics.dart';
import 'player_screen.dart';

class SongDetailsScreen extends ConsumerStatefulWidget {
  final Song song;
  final bool showLyrics;
  const SongDetailsScreen({
    super.key,
    required this.song,
    this.showLyrics = false,
  });
  @override
  ConsumerState<SongDetailsScreen> createState() => _SongDetailsScreenState();
}

class _SongDetailsScreenState extends ConsumerState<SongDetailsScreen> {
  String? extracted;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    loadLyrics();
  }

  Future<void> loadLyrics() async {
    final app = ref.read(appProvider);
    if (app.latest(widget.song).lyrics.isEmpty) {
      try {
        extracted = await app.scanner.embeddedLyrics(widget.song);
      } catch (_) {
        extracted = '';
      }
    }
    if (mounted) {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider), song = app.latest(widget.song);
    final lyrics = song.lyrics.isNotEmpty ? song.lyrics : extracted ?? '';
    final lines = parseLrc(lyrics);
    final fields = <String, String>{
      'Title': song.title,
      'Artist': song.artist,
      'Album': song.album,
      'Genre': song.genre,
      'Duration': timeLabel(Duration(milliseconds: song.duration)),
      'Format': song.fileFormat,
      'File size': '${(song.fileSize / 1024 / 1024).toStringAsFixed(2)} MB',
      if (song.trackNumber != null) 'Track': '${song.trackNumber}',
      if (song.releaseYear != null) 'Year': '${song.releaseYear}',
    };
    final details = ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Center(child: Artwork(song: song, size: 180, radius: 24)),
        ),
        ...fields.entries.map(
          (e) =>
              ListTile(title: Text(e.key), subtitle: SelectableText(e.value)),
        ),
        if (song.filePath.startsWith('file:') &&
            ['MP3', 'M4A', 'FLAC', 'WAV'].contains(song.fileFormat))
          ListTile(
            leading: const MelodyIcon(MelodyIcons.edit_note),
            title: const Text('Edit imported file metadata'),
            subtitle: const Text('Changes the private copy stored in Melody'),
            onTap: () async {
              final fields = await editTags(context, song);
              if (fields == null || !context.mounted) {
                return;
              }
              if (!await confirm(
                context,
                'Save metadata changes?',
                'This changes the imported audio copy in Melody. Your original file stays unchanged.',
              )) {
                return;
              }
              await app.run(() async {
                if (app.audio?.current?.id == song.id) {
                  await app.audio?.pause();
                }
                await app.scanner.editImportedMetadata(song, fields);
                await app.repository.mergeScan(
                  await app.scanner.importedSongs(),
                  'import',
                );
                await app.reload();
              });
            },
          ),
      ],
    );
    return DefaultTabController(
      length: 2,
      initialIndex: widget.showLyrics ? 1 : 0,
      child: MelodyScaffold(
        appBar: AppBar(
          title: const Text('Track details'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Information'),
              Tab(text: 'Lyrics'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            details,
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          lines.isEmpty
                              ? 'Offline lyrics'
                              : 'Synced lyrics · tap a line to seek',
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final value = await textInput(
                            context,
                            'Add or edit lyrics',
                            initial: lyrics,
                            maxLines: 10,
                          );
                          if (value != null) {
                            extracted = value;
                            await app.run(() async {
                              await app.repository.setLyrics(song.id, value);
                              await app.reload();
                            });
                          }
                        },
                        icon: const MelodyIcon(MelodyIcons.edit_outlined),
                        label: const Text('Edit'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: loading
                      ? const Center(child: CircularProgressIndicator())
                      : lyrics.isEmpty
                      ? const EmptyState(
                          icon: MelodyIcons.lyrics_outlined,
                          title: 'Give this song a voice',
                          message: 'No embedded lyrics found. Add plain text or timed LRC lyrics with Edit.',
                        )
                      : lines.isEmpty
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: SelectableText(
                            lyrics,
                            style: const TextStyle(fontSize: 20, height: 1.7),
                          ),
                        )
                      : StreamBuilder<Duration>(
                          stream: app.audio?.player.positionStream,
                          builder: (_, snapshot) {
                            final current = app.audio?.current?.id == song.id
                                ? activeLyric(
                                    lines,
                                    snapshot.data ?? Duration.zero,
                                  )
                                : -1;
                            return ListView.builder(
                              padding: const EdgeInsets.all(20),
                              itemCount: lines.length,
                              itemBuilder: (_, i) => ListTile(
                                title: Text(
                                  lines[i].text,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: current == i
                                        ? FontWeight.w800
                                        : FontWeight.w400,
                                    color: current == i
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                  ),
                                ),
                                onTap: () async {
                                  if (app.audio?.current?.id != song.id) {
                                    await app.audio?.load([song]);
                                  }
                                  await app.audio?.seek(lines[i].time);
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ],
        ),
        bottomNavigationBar: const SafeArea(top: false, child: MiniPlayer()),
      ),
    );
  }
}

Future<Map<String, String>?> editTags(BuildContext context, Song song) async {
  final controllers = {
    'title': TextEditingController(text: song.title),
    'artist': TextEditingController(text: song.artist),
    'album': TextEditingController(text: song.album),
    'genre': TextEditingController(text: song.genre),
  };
  final result = await showDialog<Map<String, String>>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Edit imported metadata'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: controllers.entries
              .map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: e.value,
                    maxLength: 200,
                    decoration: InputDecoration(labelText: e.key),
                  ),
                ),
              )
              .toList(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (controllers.values.any((v) => v.text.trim().isEmpty)) {
              return;
            }
            Navigator.pop(c, {
              for (final e in controllers.entries) e.key: e.value.text.trim(),
            });
          },
          child: const Text('Continue'),
        ),
      ],
    ),
  );
  Future<void>.delayed(const Duration(seconds: 1), () {
    for (final c in controllers.values) {
      c.dispose();
    }
  });
  return result;
}
