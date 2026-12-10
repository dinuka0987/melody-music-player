import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/theme/app_theme.dart';
import 'package:music_player/features/library/domain/song.dart';
import 'package:music_player/features/library/presentation/library_screen.dart';
import 'package:music_player/features/search/presentation/search_screen.dart';
import 'package:music_player/features/settings/data/preferences.dart';
import 'package:music_player/shared/providers/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Search previews songs, opens every match and preserves the query on return',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final app = AppController()
        ..preferences = Preferences(await SharedPreferences.getInstance())
        ..ready = true
        ..songs = [
          for (var i = 0; i < 5; i++)
            Song(
              id: '$i',
              title: 'Song $i',
              artist: i < 4 ? 'Artist A' : 'Other artist',
              album: i < 2 ? 'First album' : 'Second album',
              genre: 'Pop',
              filePath: 'content://audio/$i',
              fileName: '$i.mp3',
              fileFormat: 'MP3',
              duration: 90000,
            ),
        ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appProvider.overrideWith((ref) => app)],
          child: MaterialApp(
            theme: melodyTheme(Brightness.dark),
            home: const Scaffold(body: SearchScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Browse your music'), findsNothing);
      expect(find.byType(ActionChip), findsNothing);
      await tester.enterText(find.byType(TextField), 'artist a');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(ValueKey('search-song-$i')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('search-song-3')), findsNothing);
      await tester.ensureVisible(find.text('Show all songs'));
      await tester.tap(find.text('Show all songs'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchSongsScreen), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(ValueKey('all-search-song-$i')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('all-search-song-4')), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'artist a',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('search-artists-Artist A')),
      );
      expect(find.text('2 albums \u00b7 4 Tracks'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('search-album-First album-Artist A')),
      );
      await tester.tap(
        find.byKey(const ValueKey('search-album-First album-Artist A')),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<SongsScreen>(find.byType(SongsScreen)).category,
        'Albums',
      );
      expect(find.text('Song 0'), findsOneWidget);
      expect(find.text('Song 1'), findsOneWidget);
      expect(find.text('Song 2'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'no such song');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('No matches yet'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Recent searches'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
