import '../../app/theme/melody_scaffold.dart';

import 'melody_icons.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/library/domain/song.dart';
import '../../features/player/presentation/player_screen.dart';
import '../../features/player/presentation/song_details_screen.dart';
import '../../features/playlists/presentation/playlist_screen.dart';
import '../providers/app_controller.dart';
import '../../app/theme/app_theme.dart';
import 'music_design.dart';
import 'music_motion.dart';

void openScreen(BuildContext context, Widget screen) =>
    Navigator.of(context).push(
      MusicPageRoute(
        page: screen,
        reducedMotion: MediaQuery.disableAnimationsOf(context),
        fromBottom: screen is PlayerScreen,
      ),
    );

/// Call from the tapped card's Builder so its visible bounds anchor the reveal.
void openCollection(BuildContext context, Widget screen) {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  FocusScope.of(context).unfocus();
  final navigator = Navigator.of(context);
  final source = context.findRenderObject();
  final overlay = navigator.overlay?.context.findRenderObject();
  if (source is! RenderBox || !source.hasSize || overlay is! RenderBox) {
    openScreen(context, screen);
    return;
  }
  final origin =
      source.localToGlobal(Offset.zero, ancestor: overlay) & source.size;
  navigator.push(
    MusicCollectionRoute(
      page: screen,
      origin: origin,
      reducedMotion: MediaQuery.disableAnimationsOf(context),
    ),
  );
}

class Artwork extends StatelessWidget {
  final Song? song;
  final double size;
  final double radius;
  const Artwork({super.key, this.song, this.size = 56, this.radius = 14});
  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [MelodyColors.raised, MelodyColors.ink],
        ),
      ),
      child: Center(
        child: MelodyIcon(
          MelodyIcons.graphic_eq_rounded,
          size: size * .45,
          color: MelodyColors.cyan.withValues(alpha: .7),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: song?.artworkPath == null
          ? fallback
          : Image.file(
              File(song!.artworkPath!),
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: (size * 2).round().clamp(64, 1000),
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final MelodyGlyph icon;
  final String title, message;
  final String? action;
  final VoidCallback? onAction;
  const EmptyState({
    super.key,
    this.icon = MelodyIcons.library_music_outlined,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MelodyIcon(
              icon,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (action != null)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: FilledButton(onPressed: onAction, child: Text(action!)),
              ),
          ],
        ),
      ),
    ),
  );
}

class PageFrame extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;
  const PageFrame({
    super.key,
    required this.title,
    required this.body,
    this.actions,
  });
  @override
  Widget build(BuildContext context) => MelodyScaffold(
    appBar: AppBar(title: Text(title), actions: actions),
    body: body,
    bottomNavigationBar: const SafeArea(top: false, child: MiniPlayer()),
  );
}

class SongTile extends ConsumerWidget {
  final Song song;
  final VoidCallback? onTap;
  final Widget? trailing;
  const SongTile({super.key, required this.song, this.onTap, this.trailing});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
            width: .5,
          ),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
        leading: RecordArtwork(song: song, size: 46),
        title: Text(
          song.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            color: app.audio?.current?.id == song.id
                ? Theme.of(context).colorScheme.secondary
                : null,
          ),
        ),
        subtitle: Text(
          '${song.artist} · ${song.album}',
          maxLines: 1,
          style: Theme.of(context).textTheme.bodySmall,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: onTap ?? () => app.audio?.load([song]),
        trailing:
            trailing ??
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  timeLabel(Duration(milliseconds: song.duration)),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                IconButton(
                  tooltip: 'Options for ${song.title}',
                  icon: const MelodyIcon(MelodyIcons.more_vert),
                  onPressed: () => songActions(context, ref, song),
                ),
              ],
            ),
      ),
    );
  }
}

Future<String?> textInput(
  BuildContext context,
  String title, {
  String initial = '',
  int maxLines = 1,
}) async {
  final controller = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLines: maxLines,
        maxLength: maxLines == 1 ? 100 : 20000,
        onSubmitted: maxLines == 1
            ? (s) {
                if (s.trim().isNotEmpty) {
                  Navigator.pop(c, s.trim());
                }
              }
            : null,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (controller.text.trim().isNotEmpty || maxLines > 1) {
              Navigator.pop(c, controller.text.trim());
            }
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  // The dialog's exit transition may still reference the controller.
  Future<void>.delayed(const Duration(seconds: 1), controller.dispose);
  return result;
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    ) ??
    false;

void songActions(BuildContext context, WidgetRef ref, Song original) {
  final app = ref.read(appProvider),
      song = ref.read(appProvider).latest(original);
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Artwork(song: song),
              title: Text(song.title, maxLines: 1),
              subtitle: Text(song.artist),
            ),
            ListTile(
              leading: MelodyIcon(
                song.isFavorite
                    ? MelodyIcons.favorite
                    : MelodyIcons.favorite_border,
              ),
              title: Text(
                song.isFavorite ? 'Remove from favorites' : 'Add to favorites',
              ),
              onTap: () {
                Navigator.pop(sheet);
                app.favorite(song);
              },
            ),
            ListTile(
              leading: const MelodyIcon(MelodyIcons.playlist_add),
              title: const Text('Add to playlist'),
              onTap: () {
                Navigator.pop(sheet);
                choosePlaylist(context, ref, [song]);
              },
            ),
            ListTile(
              leading: const MelodyIcon(MelodyIcons.queue_music),
              title: const Text('Add to queue'),
              onTap: () {
                Navigator.pop(sheet);
                app.audio?.append([song]);
              },
            ),
            ListTile(
              leading: const MelodyIcon(MelodyIcons.info_outline),
              title: const Text('Song details & lyrics'),
              onTap: () {
                Navigator.pop(sheet);
                openScreen(context, SongDetailsScreen(song: song));
              },
            ),
            ListTile(
              leading: const MelodyIcon(MelodyGlyph.share),
              title: const Text('Share'),
              onTap: () {
                Navigator.pop(sheet);
                app.run(
                  () => app.device.share(
                    song.filePath,
                    title: song.title,
                    format: song.fileFormat,
                  ),
                );
              },
            ),
            ListTile(
              leading: const MelodyIcon(MelodyIcons.remove_circle_outline),
              title: const Text('Remove from library'),
              onTap: () async {
                Navigator.pop(sheet);
                if (await confirm(
                  context,
                  'Remove from library?',
                  'The original audio file will stay on your device.',
                )) {
                  await app.run(() async {
                    await app.repository.hide(song.id);
                    await app.reload();
                  });
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}
