import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:music_player/app/app.dart';
import 'package:music_player/features/home/presentation/home_screen.dart';
import 'package:music_player/features/search/presentation/search_screen.dart';
import 'package:music_player/features/library/presentation/library_screen.dart';
import 'package:music_player/shared/widgets/music_motion.dart';
import 'package:music_player/shared/widgets/music_design.dart';

import 'package:music_player/features/player/presentation/player_screen.dart';
import 'package:music_player/features/queue/presentation/queue_screen.dart';
import 'package:music_player/features/settings/presentation/equalizer_screen.dart';
import 'package:music_player/features/settings/presentation/settings_screen.dart';
import 'package:music_player/features/settings/presentation/equalizer_graph.dart';
import 'package:music_player/shared/providers/app_controller.dart';
import 'package:music_player/shared/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Real PCM audio is generated only inside the test sandbox, never shipped.
Future<File> tone(String path, int frequency) async {
  const rate = 16000, seconds = 12, samples = rate * seconds;
  final bytes = ByteData(44 + samples * 2);
  void tag(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      bytes.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  bytes.setUint32(4, 36 + samples * 2, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, rate, Endian.little);
  bytes.setUint32(28, rate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  bytes.setUint32(40, samples * 2, Endian.little);
  for (var i = 0; i < samples; i++) {
    bytes.setInt16(
      44 + i * 2,
      (sin(2 * pi * frequency * i / rate) * 800).round(),
      Endian.little,
    );
  }
  return File(path).writeAsBytes(bytes.buffer.asUint8List());
}

Future<void> until(bool Function() predicate, {int seconds = 10}) async {
  final watch = Stopwatch()..start();
  while (!predicate()) {
    if (watch.elapsed.inSeconds >= seconds) {
      fail('Timed out waiting for playback state');
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Real decoder, persistence, queue, sleep timer, search and navigation',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarded', true);
      await prefs.setBool('autoScan', false);
      await prefs.setBool('resume', false);
      await prefs.setInt('theme', 0);
      await prefs.setInt('startupTab', 0);
      await prefs.setString('queue', '[]');
      final app = AppController(automaticDiscovery: false);
      await app.initialize();
      expect(app.audio, isNotNull, reason: app.error);
      final audio = app.audio!;
      final dir = await app.scanner.imports;
      final captureKey = GlobalKey();
      Future<void> capture(String name, {bool settle = true}) async {
        if (!const bool.fromEnvironment('DESIGN_SCREENSHOTS')) {
          return;
        }
        if (settle) {
          await tester.pumpAndSettle();
        }
        final boundary =
            captureKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('${dir.parent.path}/$name.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      final a = await tone('${dir.path}/Melody integration A.wav', 440);
      final b = await tone('${dir.path}/Melody integration B.wav', 660);
      await app.repository.mergeScan(
        await app.scanner.importedSongs(),
        'import',
      );
      await app.reload();
      final tracks = app.songs
          .where((s) => s.fileName.startsWith('Melody integration'))
          .toList();
      expect(tracks, hasLength(2));
      expect(tracks.first.duration, greaterThan(11000));
      expect(tracks.first.fileFormat, 'WAV');
      final duplicate = await a.copy('${dir.path}/duplicate-check.wav');
      final duplicates = await app.device.duplicates([
        a.uri.toString(),
        b.uri.toString(),
        duplicate.uri.toString(),
      ]);
      expect(duplicates['groups'], hasLength(1));
      expect(duplicates['skipped'], 0);
      await duplicate.delete();
      await app.scanner.editImportedMetadata(tracks.first, {
        'title': 'Verified local track',
        'artist': 'Integration artist',
        'album': 'Integration album',
        'genre': 'Test audio',
      });
      final tagged = (await app.scanner.importedSongs()).firstWhere(
        (s) => s.id == tracks.first.id,
      );
      expect(tagged.title, 'Verified local track');
      expect(tagged.artist, 'Integration artist');
      expect(
        await app.device.permission(),
        isIn(['granted', 'denied', 'permanentlyDenied']),
      );
      if (await app.device.permission() == 'granted') {
        final scanned = await app.scanner.deviceSongs();
        expect(
          scanned.every((s) => s.filePath.startsWith('content://')),
          isTrue,
        );
      }

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appProvider.overrideWith((ref) => app),
            bootstrapProvider.overrideWith((ref) async {}),
          ],
          child: RepaintBoundary(key: captureKey, child: const MelodyApp()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Find your rhythm.'), findsOneWidget);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byType(SwitchListTile), findsNothing);
      await capture('design-settings');
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await capture('design-settings-appearance');
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(AppearanceSettingsScreen)))
            .brightness,
        Brightness.light,
      );
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Opening tab'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Browser'));
      await tester.pumpAndSettle();
      expect(app.preferences.get('startupTab', 0), 4);
      await app.setting('startupTab', 0);
      Navigator.of(tester.element(find.byType(AppearanceSettingsScreen))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Playback'));
      await tester.pumpAndSettle();
      await capture('design-settings-playback');
      await tester.tap(find.text('Speed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1.25\u00d7'));
      await tester.pumpAndSettle();
      expect(audio.player.speed, 1.25);
      await tester.tap(find.text('Speed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Normal (1\u00d7)'));
      await tester.pumpAndSettle();
      expect(audio.player.speed, 1);
      Navigator.of(tester.element(find.byType(PlaybackSettingsScreen))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Music library'));
      await tester.pumpAndSettle();
      await capture('design-settings-library');
      Navigator.of(tester.element(find.byType(LibrarySettingsScreen))).pop();
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(SettingsScreen))).pop();
      await tester.pumpAndSettle();

      if (!app.latest(tracks.first).isFavorite) {
        await app.favorite(app.latest(tracks.first));
      }
      await tester.pumpAndSettle();
      expect(find.byType(ActionChip), findsNothing);
      expect(find.text('See all'), findsNothing);
      final homePanel = find.byKey(const ValueKey('home-collection-gallery'));
      expect(homePanel, findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(Artwork), findsWidgets);
      expect(
        Navigator.of(tester.element(find.byType(HomeScreen))).canPop(),
        isFalse,
      );
      expect(find.text('YOUR MUSIC'), findsNothing);

      await tester.runAsync(() async {
        await audio.setRepeatMode(AudioServiceRepeatMode.none);
        await audio.setShuffleMode(AudioServiceShuffleMode.none);
        // Rapid commands must retain the latest selection and pause intent.
        final firstLoad = audio.load([tracks.first]);
        final latestLoad = audio.load([tracks.last]);
        await audio.pause();
        await Future.wait([firstLoad, latestLoad]);
        expect(audio.current?.id, tracks.last.id);
        expect(audio.player.playing, isFalse);
        await Future.wait([
          audio.append([tracks.first]),
          audio.append([tracks.last]),
        ]);
        expect(audio.songs, hasLength(3));
        expect(audio.player.sequence, hasLength(3));
        expect(audio.queue.value, hasLength(3));
        final discardedLoad = audio.load(tracks);
        final cleared = audio.clear();
        await Future.wait([discardedLoad, cleared]);
        expect(audio.songs, isEmpty);
        expect(audio.player.sequence, isEmpty);
        expect(audio.mediaItem.value, isNull);
        expect(audio.player.playing, isFalse);
        await audio.load(tracks);
        await until(
          () => audio.player.playing && audio.player.duration != null,
        );
        await Future<void>.delayed(const Duration(milliseconds: 350));
        expect(audio.player.position.inMilliseconds, greaterThan(0));
        await audio.pause();
        expect(audio.player.playing, isFalse);
        await audio.seek(const Duration(seconds: -10));
        expect(audio.player.position.inMilliseconds, 0);
        await audio.fastForward();
        expect(
          audio.player.position.inMilliseconds,
          inInclusiveRange(9900, 10100),
        );
        await audio.rewind();
        expect(audio.player.position.inMilliseconds, lessThan(200));
        await audio.seek(const Duration(hours: 10));
        expect(
          audio.player.position,
          lessThanOrEqualTo(audio.player.duration!),
        );
        await audio.skipToNext();
        expect(audio.player.currentIndex, 1);
        await audio.skipToPrevious();
        expect(audio.player.currentIndex, 0);
        await audio.move(0, 1);
        expect(audio.songs.first.id, tracks.last.id);
        await audio.remove(1);
        expect(audio.songs.length, 1);
        await audio.append([tracks.first]);
        expect(audio.songs.length, 2);
        final original = audio.songs.map((s) => s.id).toList();
        await audio.setShuffleMode(AudioServiceShuffleMode.all);
        expect(audio.player.shuffleModeEnabled, isTrue);
        await audio.setShuffleMode(AudioServiceShuffleMode.none);
        expect(audio.songs.map((s) => s.id), original);
        await audio.setRepeatMode(AudioServiceRepeatMode.one);
        expect(audio.player.loopMode, LoopMode.one);
        await audio.setRepeatMode(AudioServiceRepeatMode.all);
        expect(audio.player.loopMode, LoopMode.all);
        await audio.setRepeatMode(AudioServiceRepeatMode.none);
        await audio.setSpeed(1.25);
        expect(audio.player.speed, 1.25);
        await audio.setSpeed(1);
        await audio.setVolume(.5);
        expect(audio.player.volume, .5);
        expect(app.preferences.get('volume', 1.0), .5);
        await audio.skipToQueueItem(0);
        await audio.seek(const Duration(milliseconds: 11700));
        await until(() => audio.player.currentIndex == 1);
        await audio.seek(const Duration(milliseconds: 11700));
        await until(
          () => audio.player.processingState == ProcessingState.completed,
        );
        await until(() => !audio.player.playing);
        await audio.play();
        audio.setSleepTimer(const Duration(milliseconds: 400));
        await until(() => !audio.player.playing);
        expect(audio.sleepDeadline, isNull);
        await audio.seek(const Duration(seconds: 2));
        await audio.save();
        expect(app.preferences.savedQueue, hasLength(2));
        if (!app.latest(tracks.first).isFavorite) {
          await app.favorite(app.latest(tracks.first));
        }
        final playlist = await app.repository.createPlaylist('Integration mix');
        await app.repository.addToPlaylist(playlist, tracks);
        await app.repository.mergeScan(
          await app.scanner.importedSongs(),
          'import',
        );
        await app.reload();
        expect(app.latest(tracks.first).isFavorite, isTrue);
        expect(await app.repository.playlistSongs(playlist), hasLength(2));
        await app.repository.deletePlaylist(playlist);
      });
      await tester.pumpAndSettle();
      expect(find.byType(MiniPlayer), findsOneWidget);
      expect(find.text('Continue listening'), findsNothing);
      await capture('design-home');
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: false);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is NavigationDestination && widget.label == 'Playlists',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        3,
      );
      expect(find.byType(MiniPlayer), findsOneWidget);
      await tester.tap(find.byTooltip('Create playlist'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        'Playlist verification',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'integration');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select shown'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add 2 songs'));
      await tester.pumpAndSettle();
      await capture('design-playlist');
      await tester.tap(find.byTooltip('Play playlist'));
      await tester.runAsync(() async {
        await until(() => audio.player.playing && audio.songs.length == 2);
        expect(audio.player.shuffleModeEnabled, isFalse);
        await audio.pause();
      });
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Playlist options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Shuffle'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await until(() => audio.player.playing && audio.songs.length == 2);
        expect(audio.player.shuffleModeEnabled, isTrue);
      });
      await tester.tap(find.byTooltip('Playlist options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add to queue'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await until(() => audio.songs.length == 4);
        await audio.pause();
      });
      await tester.tap(find.byTooltip('Playlist options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(
        app.playlists.where(
          (p) => p['playlistName'] == 'Playlist verification',
        ),
        isEmpty,
      );
      await tester.tap(
        find.byWidgetPredicate(
          (widget) =>
              widget is NavigationDestination && widget.label == 'Library',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your library'), findsOneWidget);
      final miniPlayerRect = tester.getRect(find.byType(MiniPlayer));
      await capture('motion-tab-0');
      await tester.tap(find.text('Albums'));
      await tester.pump();
      for (var frame = 1; frame <= 7; frame++) {
        await tester.pump(const Duration(milliseconds: 60));
        expect(tester.getRect(find.byType(MiniPlayer)), miniPlayerRect);
        await capture('motion-tab-$frame', settle: false);
      }
      await tester.pumpAndSettle();
      expect(
        tester.widget<GroupsScreen>(find.byType(GroupsScreen)).category,
        'Albums',
      );
      await tester.tap(
        find
            .descendant(
              of: find.byType(GroupsScreen),
              matching: find.byType(ListTile),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<SongsScreen>(find.byType(SongsScreen)).category,
        'Albums',
      );
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.byType(SongsScreen))).pop();
      await tester.pumpAndSettle();
      final panels = find.descendant(
        of: find.byType(LibraryScreen),
        matching: find.byType(MusicTabView),
      );
      await tester.drag(panels, const Offset(-350, 0));
      await tester.pumpAndSettle();
      expect(
        tester.widget<GroupsScreen>(find.byType(GroupsScreen)).category,
        'Genres',
      );
      await capture('genre-selection-0');
      await tester.tap(find.byType(GenreSelectionCard).first);
      await tester.pump();
      for (var frame = 1; frame <= 6; frame++) {
        await tester.pump(const Duration(milliseconds: 85));
        await capture('genre-selection-$frame', settle: false);
      }
      await tester.pumpAndSettle();
      expect(
        tester.widget<SongsScreen>(find.byType(SongsScreen)).category,
        'Genres',
      );
      expect(
        ModalRoute.of(tester.element(find.byType(SongsScreen))),
        isA<MusicCollectionRoute>(),
      );
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.byType(SongsScreen))).pop();
      await tester.pumpAndSettle();
      await capture('genre-selection-7');
      expect(find.byType(GenreSelectionCard), findsWidgets);
      await tester.ensureVisible(find.text('All songs'));
      await tester.tap(find.text('All songs'));
      await tester.pumpAndSettle();
      expect(find.text('Play all'), findsOneWidget);
      await capture('design-library');
      await tester.tap(find.byType(SongTile).first);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await until(() => audio.player.playing);
        await audio.pause();
      });
      await tester.pumpAndSettle();
      final routeContext = tester.element(find.byType(SongTile).first);
      openScreen(routeContext, const PlayerScreen());
      await tester.pumpAndSettle();
      expect(find.text('NOW PLAYING'), findsOneWidget);
      expect(find.byTooltip('Seek forward 10 seconds'), findsNothing);
      expect(find.byTooltip('Seek backward 10 seconds'), findsNothing);
      for (final label in [
        'Queue',
        'Sleep',
        'Sound',
        'Lyrics',
        'Hide lyrics',
        'Edit lyrics',
        'No lyrics added yet.',
      ]) {
        expect(find.text(label), findsNothing);
      }
      await capture('design-player');
      final shortSwipe = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('player-header-drag'))),
      );
      await shortSwipe.moveBy(const Offset(0, 45));
      await tester.pump(const Duration(milliseconds: 200));
      await shortSwipe.up();
      await tester.pumpAndSettle();
      expect(find.byType(PlayerScreen), findsOneWidget);
      final preservedQueue = audio.songs.map((song) => song.id).toList();
      final preservedSong = audio.current!.id;
      await tester.runAsync(() async {
        await audio.play();
        await until(() => audio.player.playing);
      });
      await tester.pump(const Duration(milliseconds: 80));
      await capture('player-collapse-0', settle: false);
      final collapse = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('player-artwork-drag'))),
      );
      for (var frame = 1; frame <= 5; frame++) {
        await collapse.moveBy(const Offset(0, 55));
        await tester.pump(const Duration(milliseconds: 50));
        await capture('player-collapse-$frame', settle: false);
      }
      await collapse.up();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(find.byType(PlayerScreen), findsNothing);
      expect(find.byType(MiniPlayer), findsOneWidget);
      expect(audio.player.playing, isTrue);
      expect(audio.current!.id, preservedSong);
      expect(audio.songs.map((song) => song.id).toList(), preservedQueue);
      await capture('player-collapse-6');
      await tester.runAsync(audio.pause);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(MiniPlayer));
      await tester.pumpAndSettle();
      expect(find.byType(PlayerScreen), findsOneWidget);
      openScreen(
        tester.element(find.byType(PlayerScreen)),
        const EqualizerScreen(),
      );
      await tester.pumpAndSettle();
      if (find.byType(EqualizerGraph).evaluate().isNotEmpty) {
        Future<void> effectsReady() async {
          for (var i = 0; i < 50; i++) {
            await tester.pump(const Duration(milliseconds: 100));
            if (tester.widget<Switch>(find.byType(Switch)).onChanged != null) {
              return;
            }
          }
          fail('Audio effects did not finish applying');
        }

        await tester.tap(find.text('Headset'));
        await effectsReady();
        if (!tester
            .widget<EqualizerGraph>(find.byType(EqualizerGraph))
            .enabled) {
          await tester.tap(find.byType(Switch));
          await effectsReady();
        }
        await tester.tap(find.text('Dance'));
        await effectsReady();
        expect(
          tester
              .widget<EqualizerGraph>(find.byType(EqualizerGraph))
              .levels
              .any((v) => v != 0),
          isTrue,
        );
        expect(find.byType(Slider), findsNothing);
        expect(find.byType(ExpansionTile), findsNothing);
        expect(find.byType(MiniPlayer), findsNothing);
        await tester.tap(find.text('USB'));
        await effectsReady();
        if (!tester
            .widget<EqualizerGraph>(find.byType(EqualizerGraph))
            .enabled) {
          await tester.tap(find.byType(Switch));
          await effectsReady();
        }
        await tester.tap(find.text('Flat'));
        await effectsReady();
        expect(
          tester
              .widget<EqualizerGraph>(find.byType(EqualizerGraph))
              .levels
              .every((v) => v == 0),
          isTrue,
        );
        await tester.tap(find.text('Headset'));
        await effectsReady();
        expect(
          tester
              .widget<EqualizerGraph>(find.byType(EqualizerGraph))
              .levels
              .any((v) => v != 0),
          isTrue,
        );
        final currentEffects = await app.device.effects(
          audio.player.androidAudioSessionId!,
        );
        if (currentEffects['bass'] == true) {
          final dial = find.byKey(const ValueKey('bass-dial'));
          final rect = tester.getRect(dial);
          await tester.tapAt(rect.center + const Offset(55, 0));
          await effectsReady();
          final changedEffects = await app.device.effects(
            audio.player.androidAudioSessionId!,
          );
          expect(changedEffects['bassStrength'] as int, greaterThan(0));
        }
        await capture('design-equalizer');
      }
      Navigator.of(tester.element(find.byType(EqualizerScreen))).pop();
      await tester.pumpAndSettle();
      final playerContext = tester.element(find.byType(PlayerScreen));
      openScreen(playerContext, const QueueScreen());
      await tester.pumpAndSettle();
      expect(find.text('Play queue'), findsOneWidget);
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.byType(QueueScreen)))
          .popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (widget) =>
              widget is NavigationDestination && widget.label == 'Search',
        ),
      );
      await tester.pumpAndSettle();
      await capture('design-search-browse');
      await tester.enterText(find.byType(TextField), 'verified LOCAL');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Verified local track'), findsWidgets);
      await tester.enterText(find.byType(TextField), 'Integration artist');
      await tester.pump(const Duration(milliseconds: 300));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('search-artists-Integration artist')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Show all songs'));
      await tester.tap(find.text('Show all songs'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchSongsScreen), findsOneWidget);
      final searchedSong = app.songs.firstWhere(
        (song) => song.title == 'Verified local track',
      );
      await tester.tap(
        find.byKey(ValueKey('all-search-song-${searchedSong.id}')),
      );
      await tester.runAsync(() async {
        await until(
          () =>
              audio.player.playing &&
              audio.current?.id == searchedSong.id &&
              audio.songs.length == 1,
        );
        await audio.pause();
      });
      Navigator.of(tester.element(find.byType(SearchSongsScreen))).pop();
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Integration artist',
      );
      await capture('design-search');
      await app.setting('theme', 1);
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(TextField))).brightness,
        Brightness.light,
      );

      await tester.runAsync(() async {
        final brokenFile = await File('${dir.path}/broken-check.mp3')
            .writeAsString('invalid audio');
        final broken = (await app.scanner.importedSongs()).firstWhere(
          (s) => s.fileName == 'broken-check.mp3',
        );
        await audio.load([broken], autoplay: false);
        expect(app.error, isNotNull);
        await audio.load(tracks, autoplay: false);
        expect(audio.current, isNotNull);
        app.clearError();
        await brokenFile.delete();
        await audio.clear();
        await a.delete();
        await b.delete();
        await app.repository.mergeScan(
          await app.scanner.importedSongs(),
          'import',
        );
        await app.reload();
      });
      await tester.pumpAndSettle();
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
