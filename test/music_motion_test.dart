import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/shared/widgets/music_motion.dart';
import 'package:music_player/shared/widgets/common.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'Collection expands from the tapped card and reverses (reduced=$reduced)',
      (tester) async {
        late BuildContext source;
        final field = TextEditingController(text: 'Saved query');
        addTearDown(field.dispose);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: child!,
            ),
            home: Scaffold(
              body: Column(
                children: [
                  TextField(controller: field),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 60, 24, 0),
                      child: Builder(
                        builder: (context) {
                          source = context;
                          return SizedBox(
                            key: const ValueKey('source-card'),
                            width: 300,
                            height: 112,
                            child: TextButton(
                              onPressed: () => openCollection(
                                context,
                                const Scaffold(body: Text('Genre songs')),
                              ),
                              child: const Text('Open genre'),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        final origin = tester.getRect(
          find.byKey(const ValueKey('source-card')),
        );
        await tester.tap(find.text('Open genre'));
        await tester.pump();
        final route = ModalRoute.of(
          tester.element(find.text('Genre songs', skipOffstage: false)),
        ) as MusicCollectionRoute;
        expect(route.origin, origin);
        if (reduced) {
          expect(route.transitionDuration, Duration.zero);
          await tester.pumpAndSettle();
        } else {
          await tester.pump(const Duration(milliseconds: 120));
          final reveal = tester
              .widgetList<ClipRRect>(find.byType(ClipRRect))
              .singleWhere((clip) => clip.clipper != null);
          final bounds = reveal.clipper!
              .getClip(const Size(800, 600))
              .outerRect;
          expect(bounds.width, greaterThan(origin.width));
          expect(bounds.width, lessThan(800));
          expect(bounds.top, lessThan(origin.top));
          // A second tap callback from the covered source cannot stack a route.
          openCollection(
            source,
            const Scaffold(body: Text('Duplicate collection')),
          );
          await tester.pump();
          expect(find.text('Duplicate collection'), findsNothing);
        }
        Navigator.of(
          tester.element(find.text('Genre songs', skipOffstage: false)),
        ).pop();
        await tester.pumpAndSettle();
        expect(find.text('Open genre'), findsOneWidget);
        expect(field.text, 'Saved query');
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final reduced in [false, true]) {
    testWidgets(
      'Player swipe cancels or collapses without changing underlying state (reduced=$reduced)',
      (tester) async {
        late BuildContext root;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                root = context;
                return const Scaffold(
                  body: Text('Library stays'),
                  bottomNavigationBar: SizedBox(
                    height: 64,
                    child: Text('Mini player stays'),
                  ),
                );
              },
            ),
          ),
        );
        final route = MusicPageRoute(
          reducedMotion: reduced,
          fromBottom: true,
          page: Scaffold(
            body: Column(
              children: [
                PlayerCollapseRegion(
                  key: const ValueKey('drag-header'),
                  child: Container(
                    height: 90,
                    color: Colors.black,
                    alignment: Alignment.center,
                    child: const Text('Full player'),
                  ),
                ),
                const Expanded(child: Center(child: Text('Record'))),
              ],
            ),
          ),
        );
        Navigator.of(root).push(route);
        await tester.pumpAndSettle();
        final header = find.byKey(const ValueKey('drag-header'));
        final original = tester.getTopLeft(header);
        final short = await tester.startGesture(tester.getCenter(header));
        await short.moveBy(const Offset(0, 55));
        await tester.pump();
        if (!reduced) {
          expect(tester.getTopLeft(header).dy, greaterThan(original.dy + 25));
        }
        await tester.pump(const Duration(milliseconds: 200));
        await short.up();
        await tester.pumpAndSettle();
        expect(find.text('Full player'), findsOneWidget);
        expect(tester.getTopLeft(header), original);
        final long = await tester.startGesture(tester.getCenter(header));
        await long.moveBy(const Offset(0, 230));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await long.up();
        await tester.pumpAndSettle();
        expect(find.text('Full player'), findsNothing);
        expect(find.text('Library stays'), findsOneWidget);
        expect(find.text('Mini player stays'), findsOneWidget);
        expect(
          tester
              .state<NavigatorState>(find.byType(Navigator))
              .userGestureInProgress,
          isFalse,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'Sliding tabs preserve text through interrupted changes and swipes',
    (tester) async {
      var index = 0;
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return Scaffold(
                body: MusicTabView(
                  index: index,
                  onSwipe: (next) => setState(() => index = next),
                  children: const [
                    Center(child: TextField(key: ValueKey('saved-field'))),
                    Center(
                      child: Text(
                        'Artists page',
                        key: ValueKey('artists-page'),
                      ),
                    ),
                    Center(child: Text('Albums page')),
                  ],
                ),
              );
            },
          ),
        ),
      );
      await tester.enterText(
        find.byKey(const ValueKey('saved-field')),
        'My music',
      );
      update(() => index = 1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final viewportWidth = tester.getSize(find.byType(MusicTabView)).width;
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('saved-field'))).dx,
        lessThan(0),
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('artists-page'))).dx,
        greaterThan(viewportWidth / 2 - 100),
      );
      update(() => index = 2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      update(() => index = 0);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('saved-field')))
            .controller,
        isNull,
      );
      expect(find.text('My music'), findsOneWidget);
      final viewport = tester.getRect(find.byType(MusicTabView));
      await tester.dragFrom(
        Offset(viewport.right - 70, viewport.bottom - 80),
        const Offset(-650, 0),
      );
      await tester.pumpAndSettle();
      expect(index, 1);
      expect(find.text('Artists page'), findsOneWidget);
      expect(find.text('My music'), findsNothing);
      update(() => index = 0);
      await tester.pumpAndSettle();
      expect(find.text('My music'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Reduced motion switches immediately and routes remain reversible',
    (tester) async {
      var index = 0;
      late StateSetter update;
      late BuildContext routeContext;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                routeContext = context;
                return Scaffold(
                  body: MusicTabView(
                    index: index,
                    children: const [Text('First'), Text('Second')],
                  ),
                );
              },
            ),
          ),
        ),
      );
      update(() => index = 1);
      await tester.pumpAndSettle();
      expect(find.text('Second'), findsOneWidget);
      expect(find.text('First'), findsNothing);
      final route = MusicPageRoute(
        page: const Scaffold(body: Text('Collection')),
        reducedMotion: true,
      );
      expect(route.transitionDuration, Duration.zero);
      Navigator.of(routeContext).push(route);
      await tester.pumpAndSettle();
      expect(find.text('Collection'), findsOneWidget);
      Navigator.of(tester.element(find.text('Collection'))).pop();
      await tester.pumpAndSettle();
      expect(find.text('Second'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
