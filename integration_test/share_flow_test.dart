import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:music_player/core/services/device_music.dart';

import 'browser_audio_fixture.dart';

class _ShareLifecycle extends WidgetsBindingObserver {
  final returned = Completer<void>();
  bool inactive = false;
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) inactive = true;
    if (state == AppLifecycleState.resumed &&
        inactive &&
        !returned.isCompleted) {
      returned.complete();
    }
  }
}

/// The host dismisses the system chooser without selecting or sending to an app.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Android shares private imports and MediaStore audio with a chooser',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: Text('Share verification'))),
        ),
      );
      await tester.pumpAndSettle();
      final root = await getApplicationSupportDirectory();
      final file = File('${root.path}/imports/Melody_share_verification.mp3');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(browserAudioFixture);
      final device = DeviceMusic();
      Future<void> open(String uri) async {
        final observer = _ShareLifecycle();
        WidgetsBinding.instance.addObserver(observer);
        try {
          await device.share(
            uri,
            title: 'Melody share verification',
            format: 'MP3',
          );
          await observer.returned.future.timeout(const Duration(seconds: 30));
        } finally {
          WidgetsBinding.instance.removeObserver(observer);
        }
      }

      try {
        await tester.runAsync(() async {
          await open(file.uri.toString());
          if (await device.permission() == 'granted') {
            final songs = await device.scan();
            expect(songs, isNotEmpty);
            await open(songs.first['filePath'] as String);
          }
          await expectLater(
            device.share(
              'https://example.org/song.mp3',
              title: 'Remote',
              format: 'MP3',
            ),
            throwsA(isA<PlatformException>()),
          );
          await expectLater(
            device.share(
              '${file.parent.uri}missing.mp3',
              title: 'Missing',
              format: 'MP3',
            ),
            throwsA(isA<PlatformException>()),
          );
        });
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      } finally {
        await file.delete();
      }
    },
    skip: !const bool.fromEnvironment('VERIFY_ANDROID_SHARE'),
  );
}
