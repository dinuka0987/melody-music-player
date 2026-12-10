import '../../../shared/widgets/melody_icons.dart';

import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/common.dart';
import '../../library/data/music_scanner.dart';
import '../../library/domain/song.dart';
import '../../library/presentation/library_screen.dart';
import '../../library/presentation/duplicates_screen.dart';
import 'equalizer_screen.dart';
import 'settings_controls.dart';
import 'developer_details_screen.dart';
import '../../browser/data/music_downloads.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final theme =
        {
          0: 'Dark theme',
          1: 'Light theme',
          2: 'Use phone theme',
        }[app.themeIndex] ??
        'Dark theme';
    return SettingsPage(
      title: 'Settings',
      children: [
        SettingsGroup(
          title: 'Preferences',
          children: [
            SettingsLink(
              title: 'Appearance',
              subtitle: theme,
              icon: MelodyGlyph.moon,
              onTap: () =>
                  openScreen(context, const AppearanceSettingsScreen()),
            ),
            SettingsLink(
              title: 'Playback',
              subtitle: 'Speed, repeat and saved queue',
              icon: MelodyGlyph.play,
              onTap: () => openScreen(context, const PlaybackSettingsScreen()),
            ),
            SettingsLink(
              title: 'Equalizer',
              subtitle: 'Adjust your sound',
              icon: MelodyGlyph.equalizer,
              onTap: () => openScreen(context, const EqualizerScreen()),
            ),
          ],
        ),
        SettingsGroup(
          title: 'Music & downloads',
          children: [
            SettingsLink(
              title: 'Music library',
              subtitle: 'Folders, imports and cleanup',
              icon: MelodyGlyph.library,
              onTap: () => openScreen(context, const LibrarySettingsScreen()),
            ),
            SettingsLink(
              title: 'Browser & downloads',
              subtitle: 'Wi-Fi and website data',
              icon: MelodyGlyph.download,
              onTap: () => openScreen(context, const DownloadSettingsScreen()),
            ),
          ],
        ),
        SettingsGroup(
          title: 'App',
          children: [
            SettingsLink(
              title: 'App permissions',
              subtitle: 'Allow access to your music',
              icon: MelodyGlyph.privacy,
              onTap: () => app.run(app.device.openSettings),
            ),
            SettingsLink(
              title: 'About Melody',
              subtitle: 'Version 1.0.0, privacy and licenses',
              icon: MelodyGlyph.info,
              onTap: () => openScreen(context, const AboutMelodyScreen()),
            ),
          ],
        ),
      ],
    );
  }
}

class AppearanceSettingsScreen extends ConsumerWidget {
  const AppearanceSettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    return SettingsPage(
      title: 'Appearance',
      children: [
        SettingsGroup(
          title: 'Display',
          children: [
            SettingsChoice<int>(
              title: 'Theme',
              value: app.themeIndex,
              choices: const {0: 'Dark', 1: 'Light', 2: 'Follow phone'},
              onChanged: (value) => app.setting('theme', value),
            ),
            SettingsChoice<int>(
              title: 'Opening tab',
              value: app.preferences.get('startupTab', 0),
              choices: const {
                0: 'Home',
                1: 'Library',
                2: 'Search',
                3: 'Playlists',
                4: 'Browser',
              },
              onChanged: (value) => app.setting('startupTab', value),
            ),
          ],
        ),
      ],
    );
  }
}

class PlaybackSettingsScreen extends ConsumerWidget {
  const PlaybackSettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider), prefs = app.preferences;
    final remember = prefs.get('rememberSong', true);
    return SettingsPage(
      title: 'Playback',
      children: [
        SettingsGroup(
          title: 'Playing music',
          children: [
            SettingsChoice<double>(
              title: 'Speed',
              value: prefs.get('speed', 1.0),
              choices: {
                .5: '0.5\u00d7',
                .75: '0.75\u00d7',
                1: 'Normal (1\u00d7)',
                1.25: '1.25\u00d7',
                1.5: '1.5\u00d7',
                2: '2\u00d7',
              },
              onChanged: (value) async {
                await app.audio?.setSpeed(value);
                await app.setting('speed', value);
              },
            ),
            SettingsToggle(
              title: 'Shuffle songs',
              subtitle: 'Mix the order of your queue',
              value: prefs.get('shuffle', false),
              onChanged: (value) async {
                await app.audio?.setShuffleMode(
                  value
                      ? AudioServiceShuffleMode.all
                      : AudioServiceShuffleMode.none,
                );
                await app.setting('shuffle', value);
              },
            ),
            SettingsChoice<int>(
              title: 'Repeat',
              value: prefs.get('repeat', 0),
              choices: const {0: 'Off', 1: 'One song', 2: 'All songs'},
              onChanged: (value) async {
                await app.audio?.setRepeatMode(
                  AudioServiceRepeatMode.values[value],
                );
                await app.setting('repeat', value);
              },
            ),
            SettingsToggle(
              title: 'Smooth play & pause',
              subtitle: 'Fade music in and out',
              value: prefs.get('fade', false),
              onChanged: (value) => app.setting('fade', value),
            ),
          ],
        ),
        SettingsGroup(
          title: 'When you reopen Melody',
          children: [
            SettingsToggle(
              title: 'Keep my queue',
              subtitle: 'Remember the songs you queued',
              value: remember,
              onChanged: (value) => app.setting('rememberSong', value),
            ),
            SettingsToggle(
              title: 'Save song progress',
              subtitle: remember
                  ? 'Continue from where you stopped'
                  : 'Turn on Keep my queue to use this',
              value: prefs.get('rememberPosition', true),
              onChanged: remember
                  ? (value) => app.setting('rememberPosition', value)
                  : null,
            ),
            SettingsToggle(
              title: 'Auto-play on open',
              subtitle: remember
                  ? 'Start music when Melody opens'
                  : 'Turn on Keep my queue to use this',
              value: prefs.get('resume', false),
              onChanged: remember
                  ? (value) => app.setting('resume', value)
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}

class LibrarySettingsScreen extends ConsumerWidget {
  const LibrarySettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final hidden = app.preferences.get('excludedFolders', <String>[]).length;
    return SettingsPage(
      title: 'Music library',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 0),
          child: Text(
            'Music on your phone appears automatically.',
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        SettingsGroup(
          title: 'Browse music',
          children: [
            SettingsLink(
              title: 'Music folders',
              subtitle: 'Browse songs by folder',
              icon: MelodyGlyph.folder,
              onTap: () => openCategory(context, 'Folders'),
            ),
            SettingsLink(
              title: 'Hidden folders',
              subtitle: hidden == 0
                  ? 'Show music from every folder'
                  : '$hidden ${hidden == 1 ? 'folder' : 'folders'} hidden',
              icon: MelodyGlyph.folder,
              onTap: () => openScreen(context, const HiddenFoldersScreen()),
            ),
            SettingsChoice<int>(
              title: 'Default song order',
              value: app.preferences.get('sort', 0),
              choices: {
                for (final sort in SongSort.values) sort.index: sortLabel(sort),
              },
              onChanged: (value) => app.setting('sort', value),
            ),
          ],
        ),
        SettingsGroup(
          title: 'Add a private copy',
          children: [
            SettingsLink(
              title: 'Add audio files',
              subtitle: 'Choose files to copy into Melody',
              icon: MelodyGlyph.audioFile,
              onTap: app.scanning ? null : app.importFiles,
            ),
            SettingsLink(
              title: 'Add a folder',
              subtitle: 'Copy songs from a folder into Melody',
              icon: MelodyGlyph.folderAdd,
              onTap: app.scanning ? null : app.importFolder,
            ),
          ],
        ),
        SettingsGroup(
          title: 'Clean up',
          children: [
            SettingsLink(
              title: 'Find duplicate songs',
              subtitle: 'Check for identical audio files',
              icon: MelodyGlyph.copy,
              onTap: () => openScreen(context, const DuplicatesScreen()),
            ),
            SettingsLink(
              title: 'Clear temporary files',
              subtitle: 'Your music and playlists are kept',
              icon: MelodyGlyph.clean,
              onTap: () => app.run(() async {
                if (!await confirm(
                  context,
                  'Clear temporary files?',
                  'Your songs, artwork, playlists and favorites will stay.',
                )) {
                  return;
                }
                await FilePickerCache.clear();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Temporary files cleared.')),
                  );
                }
              }),
            ),
          ],
        ),
      ],
    );
  }
}

class DownloadSettingsScreen extends ConsumerWidget {
  const DownloadSettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    return SettingsPage(
      title: 'Browser & downloads',
      children: [
        SettingsGroup(
          title: 'Downloads',
          children: [
            SettingsToggle(
              title: 'Wi-Fi only',
              subtitle: 'Use Wi-Fi for new downloads',
              value: app.preferences.get('wifiDownloads', false),
              onChanged: (value) => app.setting('wifiDownloads', value),
            ),
          ],
        ),
        SettingsGroup(
          title: 'Privacy',
          children: [
            SettingsLink(
              title: 'Clear website data',
              subtitle: 'Remove cookies and temporary website files',
              icon: MelodyGlyph.clean,
              onTap: () => app.run(() async {
                if (!await confirm(
                  context,
                  'Clear website data?',
                  'You may need to sign in to websites again. Downloaded music will stay.',
                )) {
                  return;
                }
                await MusicDownloads().clearBrowsing();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Website data cleared.')),
                  );
                }
              }),
            ),
          ],
        ),
      ],
    );
  }
}

class HiddenFoldersScreen extends ConsumerStatefulWidget {
  const HiddenFoldersScreen({super.key});
  @override
  ConsumerState<HiddenFoldersScreen> createState() =>
      _HiddenFoldersScreenState();
}

class _HiddenFoldersScreenState extends ConsumerState<HiddenFoldersScreen> {
  late final selected = ref
      .read(appProvider)
      .preferences
      .get('excludedFolders', <String>[])
      .toSet();
  bool saving = false;
  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final folders = {
      ...app.songs
          .where((song) => song.filePath.startsWith('content:'))
          .map((song) => song.folder)
          .where((path) => path.isNotEmpty),
      ...app.preferences.get('excludedFolders', <String>[]),
      ...selected,
    }.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return PageFrame(
      title: 'Hidden folders',
      actions: [
        TextButton(
          onPressed: saving
              ? null
              : () async {
                  setState(() => saving = true);
                  await app.run(() async {
                    await app.setting(
                      'excludedFolders',
                      selected.toList()..sort(),
                    );
                    await app.scan();
                  });
                  if (context.mounted) Navigator.pop(context);
                },
          child: Text(saving ? 'Saving...' : 'Save'),
        ),
      ],
      body: folders.isEmpty
          ? const EmptyState(
              icon: MelodyGlyph.folder,
              title: 'No music folders yet',
              message: 'Allow music access to find folders on your phone.',
            )
          : Column(
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Text(
                    'Select folders to hide from your library. Your files will stay on the phone.',
                    style: TextStyle(fontSize: 13, height: 1.5),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: folders.length,
                    itemBuilder: (_, i) {
                      final path = folders[i].replaceAll('\\', '/');
                      final pieces = path
                          .split('/')
                          .where((piece) => piece.isNotEmpty)
                          .toList();
                      final name = pieces.isEmpty
                          ? 'Phone storage'
                          : pieces.last;
                      final location = path.startsWith('/storage/emulated/0/')
                          ? 'Phone storage / ${path.substring(20).replaceAll('/', ' / ')}'
                          : path;
                      return CheckboxListTile(
                        title: Text(name, style: const TextStyle(fontSize: 15)),
                        subtitle: Text(
                          location,
                          style: const TextStyle(fontSize: 12),
                        ),
                        value: selected.contains(folders[i]),
                        onChanged: saving
                            ? null
                            : (value) => setState(() {
                                if (value == true) {
                                  selected.add(folders[i]);
                                } else {
                                  selected.remove(folders[i]);
                                }
                              }),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class FilePickerCache {
  static Future<void> clear() async {
    final dir = await getTemporaryDirectory();
    // Imported songs live in ApplicationSupportDirectory, never in this cache.
    await for (final entry in dir.list(followLinks: false)) {
      if (entry is File && entry.uri.pathSegments.last == 'lyrics-audio') {
        await entry.delete();
      }
      if (entry is Directory &&
          entry.uri.pathSegments.where((s) => s.isNotEmpty).last ==
              'file_picker') {
        await entry.delete(recursive: true);
      }
    }
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  @override
  Widget build(BuildContext context) => const PageFrame(
    title: 'Privacy policy',
    body: SingleChildScrollView(
      padding: EdgeInsets.all(24),
      child: SelectableText(
        'Music playback works offline. The optional Browser tab uses the internet only when you browse or download. Websites and the search provider receive your requests and may store cookies. Browser options can clear website cookies, history and cache. Downloads use Android Download Manager and may continue in the background. On Android 10 and later, audio is saved in Downloads/Melody and remains after uninstalling; older Android versions use app storage.\n\nYour music library, playlists, favorites, listening history, lyrics, and preferences are stored only on this device. Melody does not create accounts, upload audio, track usage, or include its own advertising. Websites opened in Browser may include their own advertising.\n\nAudio access lets Melody discover shared audio files. On Android 13 and later, only the Music and audio permission is requested. Earlier supported versions use read-only library access; music downloads use app-scoped storage without broad write permission. The system file and folder pickers grant access only to files you select. Imported files are copied to private application storage.\n\nYou can choose Share from a song menu to pass that audio file to another app through Android’s share sheet. Only the selected file receives temporary read access; the receiving app handles any subsequent transfer.\n\nAndroid’s media playback service displays playback controls while music is playing. Removing a song from the library never deletes your original file. Uninstalling Melody removes its private imports, database, and preferences.\n\nFeedback and Contact developer open a draft in your email app. Your email app handles any message you choose to send.\n\nUse Android app settings to revoke permissions or clear application data.',
        style: TextStyle(fontSize: 14, height: 1.6),
      ),
    ),
  );
}

class AboutMelodyScreen extends ConsumerWidget {
  const AboutMelodyScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    return SettingsPage(
      title: 'About Melody',
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 28),
          child: Column(
            children: [
              MelodyIcon(MelodyGlyph.note, size: 52, color: Color(0xFFE32A76)),
              SizedBox(height: 12),
              Text(
                'Melody',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 4),
              Text('Version 1.0.0', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
        SettingsGroup(
          title: 'Information',
          children: [
            SettingsLink(
              title: 'Privacy policy',
              icon: MelodyGlyph.privacy,
              onTap: () => openScreen(context, const PrivacyScreen()),
            ),
            SettingsLink(
              title: 'Licenses',
              icon: MelodyGlyph.info,
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Melody',
                applicationVersion: '1.0.0',
              ),
            ),
            SettingsLink(
              title: 'Supported audio files',
              icon: MelodyGlyph.audioFile,
              onTap: () => showDialog<void>(
                context: context,
                builder: (dialog) => AlertDialog(
                  title: const Text('Supported audio files'),
                  content: Text(
                    '${audioExtensions.map((value) => value.toUpperCase()).join(', ')}\n\nSome formats may not play on every phone.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
            ),
            SettingsLink(
              title: 'Library information',
              icon: MelodyGlyph.library,
              onTap: () => app.run(() async {
                final size = await File(app.repository.db.path).length();
                final history = await app.repository.db.rawQuery(
                  'SELECT COUNT(*) AS count FROM PlaybackHistory',
                );
                if (context.mounted) {
                  await showDialog<void>(
                    context: context,
                    builder: (dialog) => AlertDialog(
                      title: const Text('Library information'),
                      content: Text(
                        '${app.songs.length} songs\n${app.playlists.length} playlists\n${history.first['count']} listening history entries\n\nLibrary data: ${(size / 1024).toStringAsFixed(1)} KB',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialog),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  );
                }
              }),
            ),
            SettingsLink(
              title: 'Developer details',
              subtitle: DeveloperDetailsScreen.name,
              icon: MelodyGlyph.artists,
              onTap: () => openScreen(context, const DeveloperDetailsScreen()),
            ),
          ],
        ),
      ],
    );
  }
}
