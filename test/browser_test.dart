import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_player/app/theme/app_theme.dart';
import 'package:music_player/features/browser/data/music_downloads.dart';
import 'package:music_player/features/browser/domain/browser_address.dart';
import 'package:music_player/features/browser/presentation/browser_screen.dart';
import 'package:music_player/features/settings/data/preferences.dart';
import 'package:music_player/shared/providers/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Browser addresses distinguish websites from search terms and block local schemes', () {
    expect(
      browserAddress('example.org/music').toString(),
      'https://example.org/music',
    );
    expect(browserAddress('https://example.org/a.mp3').path, '/a.mp3');
    expect(browserAddress('http://example.org/song.wav').scheme, 'http');
    expect(browserAddress('example.org:8443/music').port, 8443);
    expect(browserAddress('localhost:8080/music').host, 'localhost');
    final search = browserAddress('a song & artist');
    expect(search.host, 'duckduckgo.com');
    expect(search.queryParameters['q'], 'a song & artist');
    for (final address in [
      '',
      'javascript:alert(1)',
      'file:///music.mp3',
      'data:text/html,test',
      'https://user:pass@example.org/a.mp3',
    ]) {
      expect(() => browserAddress(address), throwsFormatException);
    }
  });

  testWidgets(
    'Audio link confirmation queues a real request shape and cancellation updates the list',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final app = AppController()
        ..preferences = Preferences(await SharedPreferences.getInstance())
        ..ready = true;
      var queued = false, cancelled = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MusicDownloads.channel, (call) async {
            switch (call.method) {
              case 'list':
                return queued && !cancelled
                    ? [
                        {
                          'id': 17,
                          'name': 'Local song.mp3',
                          'url': 'https://example.org/audio',
                          'state': 'queued',
                          'received': 0,
                          'total': 2048,
                          'message': 'Queued',
                        },
                      ]
                    : [];
              case 'prepare':
                expect(
                  (call.arguments as Map)['url'],
                  'https://example.org/audio',
                );
                return {
                  'token': 'verified-link',
                  'name': 'Local song.mp3',
                  'host': 'example.org',
                  'size': 2048,
                };
              case 'enqueue':
                expect((call.arguments as Map)['token'], 'verified-link');
                expect((call.arguments as Map)['wifiOnly'], true);
                queued = true;
                return 17;
              case 'cancel':
                expect((call.arguments as Map)['id'], 17);
                cancelled = true;
                return null;
              default:
                throw StateError('Unexpected download method: ${call.method}');
            }
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(MusicDownloads.channel, null),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appProvider.overrideWith((ref) => app)],
          child: MaterialApp(
            theme: melodyTheme(Brightness.dark),
            home: const Scaffold(body: BrowserScreen(active: true)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Download audio link'),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        'https://example.org/audio',
      );
      await tester.tap(find.text('Check link'));
      await tester.pumpAndSettle();
      expect(find.text('Download audio'), findsOneWidget);
      await tester.tap(find.text('Wi-Fi only'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Download'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(queued, true);
      expect(find.text('Local song.mp3'), findsOneWidget);
      expect(find.text('Queued'), findsOneWidget);
      await tester.tap(find.byTooltip('Options for Local song.mp3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel download'));
      await tester.pumpAndSettle();
      expect(cancelled, true);
      expect(find.text('No downloads yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
