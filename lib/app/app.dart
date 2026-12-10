import 'theme/melody_scaffold.dart';

import '../shared/widgets/melody_icons.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shared/providers/app_controller.dart';
import '../shared/widgets/common.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/library/presentation/library_screen.dart';
import '../features/search/presentation/search_screen.dart';
import '../features/player/presentation/player_screen.dart';
import '../features/playlists/presentation/playlist_screen.dart';
import '../features/browser/presentation/browser_screen.dart';
import 'theme/app_theme.dart';
import '../shared/widgets/music_motion.dart';

final _messenger = GlobalKey<ScaffoldMessengerState>();

class MelodyApp extends ConsumerWidget {
  const MelodyApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<String?>(appProvider.select((app) => app.error), (_, message) {
      if (message != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _messenger.currentState?.showSnackBar(
            SnackBar(
              content: Text(message),
              duration: const Duration(seconds: 7),
            ),
          );
        });
      }
    });
    final state = ref.watch(appProvider);
    final init = ref.watch(bootstrapProvider);
    return MaterialApp(
      scaffoldMessengerKey: _messenger,
      title: 'Melody',
      debugShowCheckedModeBanner: false,
      theme: melodyTheme(Brightness.light),
      darkTheme: melodyTheme(Brightness.dark),
      themeMode: [
        ThemeMode.dark,
        ThemeMode.light,
        ThemeMode.system,
      ][state.themeIndex.clamp(0, 2)],
      home: init.when(
        data: (_) => const MelodyShell(),
        loading: () => const MelodyScaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MelodyIcon(
                  MelodyIcons.graphic_eq_rounded,
                  size: 72,
                  color: Color(0xFFE32A76),
                ),
                SizedBox(height: 20),
                Text(
                  'melody',
                  style: TextStyle(fontSize: 36, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 24),
                CircularProgressIndicator(),
                SizedBox(height: 20),
                Text('Your music. Your moment.'),
              ],
            ),
          ),
        ),
        error: (e, _) => MelodyScaffold(
          body: EmptyState(
            icon: MelodyIcons.error_outline,
            title: 'Melody couldn’t start',
            message: '$e',
            action: 'Try again',
            onAction: () => ref.invalidate(bootstrapProvider),
          ),
        ),
      ),
    );
  }
}

class MelodyShell extends ConsumerStatefulWidget {
  const MelodyShell({super.key});
  @override
  ConsumerState<MelodyShell> createState() => _MelodyShellState();
}

class _MelodyShellState extends ConsumerState<MelodyShell>
    with WidgetsBindingObserver {
  late int tab;
  @override
  void initState() {
    super.initState();
    tab = ref.read(appProvider).preferences.get('startupTab', 0).clamp(0, 4);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final app = ref.read(appProvider);
    if (state == AppLifecycleState.resumed) {
      app.run(() async {
        final permission = await app.device.permission();
        if (permission == 'granted' &&
            (app.permission != 'granted' || app.automaticDiscovery)) {
          await app.scan();
        }
      });
    } else {
      app.audio?.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    if (!app.preferences.get('onboarded', false) &&
        app.permission != 'granted') {
      return MelodyScaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MelodyIcon(
                  MelodyIcons.headphones_rounded,
                  size: 88,
                  color: Color(0xFFE32A76),
                ),
                const SizedBox(height: 32),
                Text(
                  'Make room for\nyour music.',
                  style: Theme.of(context).textTheme.headlineLarge
                      ?.copyWith(fontSize: 44),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Allow audio access and Melody will automatically find the music already stored on your phone. No uploads are needed. Your music stays on this device.',
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  icon: const MelodyIcon(MelodyIcons.library_music_rounded),
                  label: Text(
                    app.scanning ? 'Finding your music…' : 'Find my music',
                  ),
                  onPressed: app.scanning
                      ? null
                      : () async {
                          if (app.permission == 'permanentlyDenied') {
                            await app.device.openSettings();
                          } else {
                            await app.scan(requestPermission: true);
                          }
                          if (app.permission == 'granted') {
                            await app.setting('onboarded', true);
                          }
                        },
                ),
                TextButton(
                  onPressed: () => app.setting('onboarded', true),
                  child: const Text('Not now'),
                ),
                if (app.permission == 'permanentlyDenied')
                  const Text(
                    'Audio access is disabled. Enable Music and audio in Android app permissions.',
                  ),
                if (app.error != null) Text(app.error!),
              ],
            ),
          ),
        ),
      );
    }
    return MelodyScaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (app.error != null)
              MaterialBanner(
                content: Text(app.error!),
                actions: [
                  TextButton(
                    onPressed: app.clearError,
                    child: const Text('Dismiss'),
                  ),
                ],
              ),
            if (app.scanning) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: MusicTabView(
                index: tab,
                children: [
                  const HomeScreen(),
                  const LibraryScreen(),
                  const SearchScreen(),
                  const PlaylistsScreen(asTab: true),
                  SafeArea(top: false, child: BrowserScreen(active: tab == 4)),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tab != 4) const MiniPlayer(),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).shadowColor.withValues(alpha: .12),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(40),
                child: NavigationBar(
                  height: 68,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
                  indicatorColor: Colors.transparent,
                  selectedIndex: tab,
                  onDestinationSelected: (i) => setState(() => tab = i),
                  destinations: const [
                    NavigationDestination(
                      icon: MelodyIcon(MelodyIcons.home_outlined),
                      selectedIcon: _SelectedTabIcon(MelodyIcons.home_rounded),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: MelodyIcon(MelodyIcons.library_music_outlined),
                      selectedIcon: _SelectedTabIcon(
                        MelodyIcons.library_music_rounded,
                      ),
                      label: 'Library',
                    ),
                    NavigationDestination(
                      icon: MelodyIcon(MelodyIcons.search_rounded),
                      selectedIcon: _SelectedTabIcon(
                        MelodyIcons.search_rounded,
                      ),
                      label: 'Search',
                    ),
                    NavigationDestination(
                      icon: MelodyIcon(MelodyIcons.queue_music_outlined),
                      selectedIcon: _SelectedTabIcon(
                        MelodyIcons.queue_music_rounded,
                      ),
                      label: 'Playlists',
                    ),
                    NavigationDestination(
                      icon: MelodyIcon(MelodyGlyph.globe),
                      selectedIcon: _SelectedTabIcon(MelodyGlyph.globe),
                      label: 'Browser',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedTabIcon extends StatelessWidget {
  const _SelectedTabIcon(this.glyph);

  final MelodyGlyph glyph;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: .18),
        shape: BoxShape.circle,
      ),
      child: MelodyIcon(glyph, size: 23, color: colors.primary),
    );
  }
}
