import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/theme/app_theme.dart';
import 'package:music_player/features/library/domain/song.dart';
import 'package:music_player/features/library/presentation/library_screen.dart';
import 'package:music_player/features/player/presentation/turntable.dart';
import 'package:music_player/features/settings/data/preferences.dart';
import 'package:music_player/features/settings/presentation/equalizer_graph.dart';
import 'package:music_player/features/settings/presentation/effect_dial.dart';
import 'package:music_player/shared/providers/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

const track = Song(
  id: 'design-check',
  title: 'A local song',
  artist: 'Local artist',
  album: 'Local album',
  genre: 'Jazz',
  filePath: 'file:///local.wav',
  fileName: 'local.wav',
  fileFormat: 'WAV',
  duration: 120000,
);

void main() {
  testWidgets(
    'Circular effect dial replaces sliders with tap and drag adjustment',
    (tester) async {
      var value = 0.0, saved = -1.0;
      var enabled = true;
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          theme: melodyTheme(Brightness.dark),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 150,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    update = setState;
                    return EffectDial(
                      key: const ValueKey('dial'),
                      label: 'Bass Boost',
                      value: value,
                      enabled: enabled,
                      onChanged: (next) => setState(() => value = next),
                      onChangeEnd: (next) => saved = next,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      final center = tester.getCenter(find.byKey(const ValueKey('dial')));
      await tester.tapAt(center + const Offset(65, 0));
      await tester.pump();
      expect(value, 250);
      expect(saved, 250);
      expect(find.byType(Slider), findsNothing);
      final drag = await tester.startGesture(center + const Offset(65, 0));
      await drag.moveTo(center + const Offset(0, 65));
      await tester.pump();
      await drag.up();
      await tester.pump();
      expect(value, 500);
      expect(saved, 500);
      update(() => enabled = false);
      await tester.pump();
      await tester.tapAt(center + const Offset(-65, 0));
      expect(value, 500);
      expect(saved, 500);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Record seek uses the lower arc and respects reduced motion', (
    tester,
  ) async {
    Duration? target;
    await tester.pumpWidget(
      MaterialApp(
        theme: melodyTheme(Brightness.dark),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: Center(
              child: Turntable(
                song: track,
                playing: true,
                position: Duration.zero,
                duration: const Duration(minutes: 2),
                size: 300,
                onSeek: (position) => target = position,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byKey(const ValueKey('turntable-seek')));
    await tester.tapAt(rect.center + const Offset(0, 140));
    await tester.pump();
    expect(target, const Duration(minutes: 1));
    await tester.tapAt(rect.center + const Offset(140, 1));
    await tester.pump();
    expect(target!.inSeconds, greaterThanOrEqualTo(119));
    await tester.tapAt(rect.center + const Offset(-140, 1));
    await tester.pump();
    expect(target!.inSeconds, lessThanOrEqualTo(1));
    final before = target;
    await tester.tapAt(rect.center - const Offset(0, 100));
    expect(target, before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Equalizer curve edits a real band and disables input when off', (
    tester,
  ) async {
    int? band;
    double? level;
    var commits = 0;
    Widget graph(bool enabled) => MaterialApp(
      theme: melodyTheme(Brightness.dark),
      home: Scaffold(
        body: SizedBox(
          width: 350,
          child: EqualizerGraph(
            levels: const [0, 0, 0, 0, 0],
            frequencies: const [60, 230, 900, 4000, 14000],
            minimum: -1500,
            maximum: 1500,
            enabled: enabled,
            onChanged: (i, value) {
              band = i;
              level = value;
            },
            onChangeEnd: () => commits++,
          ),
        ),
      ),
    );
    await tester.pumpWidget(graph(true));
    final rect = tester.getRect(find.byKey(const ValueKey('equalizer-graph')));
    await tester.tapAt(rect.topLeft + const Offset(170, 35));
    expect(band, 2);
    expect(level, 1500);
    expect(commits, 1);
    await tester.pumpWidget(graph(false));
    await tester.tapAt(rect.topLeft + const Offset(24, 235));
    expect(band, 2);
    expect(commits, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Library category tabs switch contents inline', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppController()
      ..preferences = Preferences(await SharedPreferences.getInstance())
      ..songs = [track]
      ..ready = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appProvider.overrideWith((ref) => app)],
        child: MaterialApp(
          theme: melodyTheme(Brightness.dark),
          home: const Scaffold(body: LibraryScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A local song'), findsOneWidget);
    await tester.tap(find.text('Artists'));
    await tester.pumpAndSettle();
    expect(find.text('Local artist'), findsOneWidget);
    expect(find.text('1 albums · 1 tracks'), findsOneWidget);
    expect(find.text('A local song'), findsNothing);
    await tester.tap(find.text('All songs'));
    await tester.pumpAndSettle();
    expect(find.text('A local song'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
