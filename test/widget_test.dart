import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/shared/widgets/melody_icons.dart';
import 'package:music_player/app/theme/app_theme.dart';
import 'package:music_player/shared/widgets/common.dart';

void main() {
  testWidgets('Empty library offers an accessible working import action', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: melodyTheme(Brightness.dark),
        home: Scaffold(
          body: EmptyState(
            title: 'Your music starts here',
            message: 'Import audio files.',
            action: 'Import music',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );
    expect(find.text('Your music starts here'), findsOneWidget);
    await tester.tap(find.text('Import music'));
    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Missing artwork renders fallback in both themes at large text scale',
    (tester) async {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: melodyTheme(brightness),
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: const Scaffold(body: Center(child: Artwork(size: 160))),
            ),
          ),
        );
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is MelodyIcon && widget.icon == MelodyGlyph.equalizer,
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}
