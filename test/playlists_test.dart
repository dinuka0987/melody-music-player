import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/app.dart';
import 'package:music_player/core/database/app_database.dart';
import 'package:music_player/features/library/data/music_repository.dart';
import 'package:music_player/features/library/domain/song.dart';
import 'package:music_player/features/player/presentation/player_screen.dart';
import 'package:music_player/features/settings/data/preferences.dart';
import 'package:music_player/shared/providers/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const songs = [
  Song(
    id: '1',
    title: 'Track one',
    artist: 'Artist A',
    filePath: 'file:///one.mp3',
    fileName: 'one.mp3',
    fileFormat: 'MP3',
    duration: 60000,
  ),
  Song(
    id: '2',
    title: 'Track two',
    artist: 'Artist B',
    filePath: 'file:///two.mp3',
    fileName: 'two.mp3',
    fileFormat: 'MP3',
    duration: 90000,
  ),
  Song(
    id: '3',
    title: 'Track three',
    artist: 'Artist C',
    filePath: 'file:///three.mp3',
    fileName: 'three.mp3',
    fileFormat: 'MP3',
    duration: 120000,
  ),
];
void main() {
  late AppController app;
  setUpAll(sqfliteFfiInit);
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'autoScan': false,
    });
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys=ON'),
        onCreate: AppDatabase.createSchema,
      ),
    );
    app = AppController()
      ..repository = LocalMusicRepository(AppDatabase(db))
      ..preferences = Preferences(await SharedPreferences.getInstance())
      ..ready = true
      ..permission = 'granted';
    await app.repository.mergeScan(songs, 'device');
    await app.reload();
  });
  tearDown(() async {
    await app.repository.db.close();
  });
  Future<void> showApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(450, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appProvider.overrideWith((ref) => app),
          bootstrapProvider.overrideWith((ref) async {}),
        ],
        child: const MelodyApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byWidgetPredicate(
          (widget) => widget is NavigationDestination && widget.label == label,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String label) async {
    await tester.tap(find.byTooltip('Playlist options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Playlists tab supports create, search/select songs, edit, remove and delete',
    (tester) async {
      await showApp(tester);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).destinations,
        hasLength(5),
      );
      await tab(tester, 'Browser');
      expect(find.byType(MiniPlayer), findsNothing);
      await tab(tester, 'Playlists');
      expect(find.text('A mix for every mood'), findsOneWidget);
      expect(find.byType(MiniPlayer), findsOneWidget);
      await tester.tap(find.byTooltip('Create playlist'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Evening mix');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Select shown'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'artist A');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select shown'));
      await tester.pumpAndSettle();
      expect(find.text('Add 1 song'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Track two'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add 2 songs'));
      await tester.pumpAndSettle();
      final id = app.playlists.single['id'] as int;
      expect((await app.repository.playlistSongs(id)).map((s) => s.id), [
        '1',
        '2',
      ]);
      expect(find.byType(MiniPlayer), findsOneWidget);
      await menu(tester, 'Add songs');
      final existing = tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'Track one'),
      );
      expect(existing.value, isTrue);
      expect(existing.onChanged, isNull);
      await tester.tap(find.text('Select shown'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add 1 song'));
      await tester.pumpAndSettle();
      expect(await app.repository.playlistSongs(id), hasLength(3));
      await tester.tap(find.byTooltip('Options for Track one'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from playlist'));
      await tester.pumpAndSettle();
      expect(await app.repository.playlistSongs(id), hasLength(2));
      await menu(tester, 'Rename');
      await tester.enterText(find.byType(TextField), 'Night mix');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(app.playlists.single['playlistName'], 'Night mix');
      await menu(tester, 'Edit description');
      await tester.enterText(find.byType(TextField), 'Quiet evening tracks');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(app.playlists.single['description'], 'Quiet evening tracks');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tab(tester, 'Home');
      await tab(tester, 'Playlists');
      expect(find.text('Night mix'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'absent');
      await tester.pumpAndSettle();
      expect(find.text('No matching playlists'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear playlist search'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Night mix'));
      await tester.pumpAndSettle();
      await menu(tester, 'Delete');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(app.playlists, isEmpty);
      expect(await app.repository.songs(), hasLength(3));
      expect(find.text('A mix for every mood'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Playlist order is saved after dragging and startup can open Playlists',
    (tester) async {
      final id = await app.repository.createPlaylist('Saved mix');
      await app.repository.addToPlaylist(id, songs);
      await app.reload();
      await app.preferences.set('startupTab', 3);
      await showApp(tester);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        3,
      );
      await tester.tap(find.text('Saved mix'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Play playlist'), findsOneWidget);
      expect(find.text('3 Tracks'), findsOneWidget);
      expect(find.text('5min'), findsOneWidget);
      expect(find.text('Press and hold a song to reorder.'), findsNothing);
      await tester.tap(find.byTooltip('Search playlist'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Artist B');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('1')), findsNothing);
      expect(find.byKey(const ValueKey('2')), findsOneWidget);
      expect(await app.repository.playlistSongs(id), hasLength(3));
      await tester.tap(find.byTooltip('Close playlist search'));
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('1'));
      final destination =
          tester.getBottomRight(find.byKey(const ValueKey('3'))) +
          const Offset(0, 100);
      final start = tester.getCenter(row);
      final gesture = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 700));
      for (var step = 1; step <= 8; step++) {
        await gesture.moveTo(
          Offset(start.dx, start.dy + (destination.dy - start.dy) * step / 8),
        );
        await tester.pump(const Duration(milliseconds: 80));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect((await app.repository.playlistSongs(id)).map((s) => s.id), [
        '2',
        '3',
        '1',
      ]);
      expect(tester.takeException(), isNull);
    },
  );
}
