import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_player/app/theme/app_theme.dart';
import 'package:music_player/core/services/device_music.dart';
import 'package:music_player/features/library/domain/song.dart';
import 'package:music_player/shared/providers/app_controller.dart';
import 'package:music_player/shared/widgets/common.dart';

void main() {
  for (final uri in [
    'content://media/external/audio/media/42',
    'file:///private/imports/song.mp3',
  ]) {
    testWidgets('Song menu shares the audio attachment: $uri', (tester) async {
      final song = Song(
        id: uri,
        title: 'My song',
        artist: 'Artist',
        filePath: uri,
        fileName: 'song.mp3',
        fileFormat: 'MP3',
      );
      final app = AppController()..songs = [song];
      MethodCall? shared;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(DeviceMusic.channel, (call) async {
            if (call.method == 'share') shared = call;
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(DeviceMusic.channel, null),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appProvider.overrideWith((ref) => app)],
          child: MaterialApp(
            theme: melodyTheme(Brightness.dark),
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, child) => TextButton(
                  onPressed: () => songActions(context, ref, song),
                  child: const Text('Song menu'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Song menu'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Share'));
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(shared?.method, 'share');
      expect(shared?.arguments, {
        'uri': uri,
        'title': 'My song',
        'format': 'MP3',
      });
      expect(find.text('Add to favorites'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
