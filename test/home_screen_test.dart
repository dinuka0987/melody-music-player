import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/theme/app_theme.dart';
import 'package:music_player/features/home/domain/home_collection.dart';
import 'package:music_player/features/home/presentation/home_screen.dart';
import 'package:music_player/features/library/domain/song.dart';
import 'package:music_player/features/settings/data/preferences.dart';
import 'package:music_player/shared/providers/app_controller.dart';
import 'package:music_player/shared/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first = Song(
  id: '1',
  title: 'Favorite track',
  artist: 'Artist one',
  album: 'Album one',
  genre: 'Jazz',
  folder: 'Music/Jazz',
  filePath: 'file:///one.mp3',
  fileName: 'one.mp3',
  fileFormat: 'MP3',
  isFavorite: true,
);
const second = Song(
  id: '2',
  title: 'Album companion',
  artist: 'Artist one',
  album: 'Album one',
  genre: 'Jazz',
  folder: 'Music/Jazz',
  filePath: 'file:///two.mp3',
  fileName: 'two.mp3',
  fileFormat: 'MP3',
);
const third = Song(
  id: '3',
  title: 'Other track',
  artist: 'Artist two',
  album: 'Album two',
  genre: 'Rock',
  folder: 'Music/Rock',
  filePath: 'file:///three.mp3',
  fileName: 'three.mp3',
  fileFormat: 'MP3',
  dateAdded: 9999,
);

class Routes extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
  }
}

Future<AppController> homeApp() async {
  SharedPreferences.setMockInitialValues({});
  return AppController()
    ..preferences = Preferences(await SharedPreferences.getInstance())
    ..songs = [first, second, third]
    ..ready = true;
}

Future<Routes> showHome(WidgetTester tester, AppController app) async {
  tester.view.physicalSize = const Size(450, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final routes = Routes();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appProvider.overrideWith((ref) => app)],
      child: MaterialApp(
        theme: melodyTheme(Brightness.dark),
        navigatorObservers: [routes],
        home: const Scaffold(body: HomeScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return routes;
}

void main() {
  test(
    'Recommendations use local favorites and preserve the library order',
    () {
      final library = [third, second, first];
      expect(recommendedSongs(library).map((s) => s.id), ['1', '2', '3']);
      expect(library.map((s) => s.id), ['3', '2', '1']);
      expect(recommendedSongs([]), isEmpty);
    },
  );
  testWidgets('Home keeps song artwork without shortcuts or See all links', (
    tester,
  ) async {
    final routes = await showHome(tester, await homeApp());
    expect(find.byType(ActionChip), findsNothing);
    expect(find.text('See all'), findsNothing);
    expect(find.text('Recommended for you'), findsOneWidget);
    expect(find.byType(Artwork), findsWidgets);
    expect(
      tester
          .widgetList<Artwork>(find.byType(Artwork))
          .any((art) => art.song?.id == third.id),
      isTrue,
    );
    expect(routes.pushes, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Tapping a cover does not add the removed collection section or navigate',
    (tester) async {
      final routes = await showHome(tester, await homeApp());
      final cover = find.byType(Artwork).first;
      await tester.ensureVisible(cover);
      await tester.pumpAndSettle();
      final artworkCount = find.byType(Artwork).evaluate().length;
      await tester.tap(cover);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home-collection-gallery')),
        findsNothing,
      );
      expect(find.text('Album one • Artist one'), findsNothing);
      expect(find.text('Continue listening'), findsNothing);
      expect(find.byType(Artwork).evaluate().length, artworkCount);
      expect(routes.pushes, 1);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Empty Home asks for phone access and never requires uploading', (
    tester,
  ) async {
    final app = await homeApp();
    app.songs = [];
    await showHome(tester, app);
    expect(find.text('Find music on my phone'), findsOneWidget);
    expect(find.text('Import your music'), findsNothing);
    expect(find.text('Import a folder'), findsNothing);
  });
}
