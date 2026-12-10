import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_player/app/theme/app_theme.dart';
import 'package:music_player/app/theme/melody_scaffold.dart';
import 'package:music_player/features/player/presentation/player_artwork_background.dart';

void main() {
  late Directory directory;
  late File red, blue;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('melody-artwork-test-');
    Future<File> cover(String name, Color color) async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
          .drawRect(const Rect.fromLTWH(0, 0, 32, 32), Paint()..color = color);
      final picture = recorder.endRecording();
      final image = await picture.toImage(32, 32);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = await File('${directory.path}/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
      return file;
    }

    red = await cover('red', Colors.red);
    blue = await cover('blue', Colors.blue);
  });

  tearDown(() async => directory.delete(recursive: true));

  Future<void> preload(WidgetTester tester, String path) async {
    await tester.runAsync(() async {
      final done = Completer<void>();
      final stream = ResizeImage(
        FileImage(File(path)),
        width: 384,
      ).resolve(const ImageConfiguration());
      late ImageStreamListener listener;
      listener = ImageStreamListener(
        (_, _) => done.complete(),
        onError: (_, _) => done.complete(),
      );
      stream.addListener(listener);
      await done.future;
      stream.removeListener(listener);
    });
  }

  testWidgets('Cover changes crossfade while controls remain usable', (
    tester,
  ) async {
    var taps = 0;
    Future<void> show(String? path) async {
      if (path != null) await preload(tester, path);
      await tester.pumpWidget(
        MaterialApp(
          theme: melodyTheme(Brightness.dark),
          home: MelodyScaffold(
            background: PlayerArtworkBackground(artworkPath: path),
            body: Center(
              child: TextButton(
                onPressed: () => taps++,
                child: const Text('Playback control'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await show(red.path);
    await tester.tap(find.text('Playback control'));
    await show(blue.path);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(ValueKey(red.path)), findsOneWidget);
    expect(find.byKey(ValueKey(blue.path)), findsOneWidget);
    await tester.tap(find.text('Playback control'));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey(red.path)), findsNothing);
    await show(null);
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    expect(taps, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Compact artwork falls back safely with reduced motion', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 80);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final path in [red.path, '${directory.path}/missing.png', null]) {
      if (path != null && path == red.path) await preload(tester, path);
      await tester.pumpWidget(
        MaterialApp(
          theme: melodyTheme(Brightness.light),
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MelodyScaffold(
              background: PlayerArtworkBackground(
                artworkPath: path,
                compact: true,
              ),
              body: const Center(child: Text('Now playing')),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Now playing'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
