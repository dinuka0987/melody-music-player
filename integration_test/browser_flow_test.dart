import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_player/app/app.dart';
import 'package:music_player/features/browser/data/music_downloads.dart';
import 'package:music_player/features/browser/presentation/browser_screen.dart';
import 'package:music_player/shared/providers/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'browser_audio_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Browser navigates and real MP3 downloads validate, persist, scan and play',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarded', true);
      await prefs.setBool('resume', false);
      await prefs.setInt('startupTab', 4);
      await prefs.setInt('theme', 0);
      final app = AppController(automaticDiscovery: false);
      await app.initialize();
      final service = MusicDownloads();
      final ids = <int>[];
      final paths = <String>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final root = 'http://127.0.0.1:${server.port}';
      var audioRequests = 0;
      final requests = server.listen((request) async {
        try {
          if (request.uri.path == '/missing.mp3') {
            request.response.statusCode = 404;
          } else if (request.uri.path == '/fake.mp3') {
            request.response.headers.contentType = ContentType.html;
            request.response.write('<html>This is not audio</html>');
          } else if (request.uri.path.endsWith('.mp3') ||
              request.uri.path == '/audio') {
            audioRequests++;
            request.response.headers.contentType = ContentType('audio', 'mpeg');
            request.response.headers.set(
              'Content-Disposition',
              'attachment; filename="Melody browser QA.mp3"',
            );
            request.response.headers.set('Accept-Ranges', 'bytes');
            if (request.headers.value('range') != null) {
              final end = browserAudioFixture.length > 1024
                  ? 1023
                  : browserAudioFixture.length - 1;
              request.response.statusCode = HttpStatus.partialContent;
              request.response.headers.set(
                'Content-Range',
                'bytes 0-$end/${browserAudioFixture.length}',
              );
              request.response.add(browserAudioFixture.sublist(0, end + 1));
            } else {
              request.response.contentLength = browserAudioFixture.length;
              request.response.add(browserAudioFixture);
            }
          } else if (request.uri.path == '/redirect') {
            request.response.statusCode = 302;
            request.response.headers.set('Location', '/audio');
          } else if (request.uri.path == '/missing.mp3') {
            request.response.statusCode = 404;
          } else {
            request.response.headers.contentType = ContentType.html;
            request.response.write(
              '<html><head><title>Melody browser check</title></head><body><h1>Local music page</h1><a href="/audio">Download audio</a><a href="/second">Next page</a></body></html>',
            );
          }
        } finally {
          await request.response.close();
        }
      });
      final key = GlobalKey();
      Future<void> until(bool Function() check, {int seconds = 30}) async {
        final watch = Stopwatch()..start();
        while (!check()) {
          if (watch.elapsed.inSeconds > seconds) {
            fail('Timed out waiting for download/browser state');
          }
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }

      Future<void> capture(String name) async {
        await tester.pump();
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          final dir = await app.scanner.imports;
          await File('${dir.parent.path}/$name.png')
              .writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
      }

      try {
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: ProviderScope(
              overrides: [
                appProvider.overrideWith((ref) => app),
                bootstrapProvider.overrideWith((ref) async {}),
              ],
              child: const MelodyApp(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(BrowserScreen), findsOneWidget);
        expect(
          tester.widget<NavigationBar>(find.byType(NavigationBar)).destinations,
          hasLength(5),
        );
        await capture('design-browser-home');
        await tester.enterText(
          find.byKey(const ValueKey('browser-address')),
          '$root/page',
        );
        await tester.testTextInput.receiveAction(TextInputAction.go);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(AndroidView), findsOneWidget);
        RenderAndroidView? platform;
        void visit(RenderObject object) {
          if (object is RenderAndroidView) {
            platform = object;
          } else {
            object.visitChildren(visit);
          }
        }

        visit(tester.renderObject(find.byType(AndroidView)));
        expect(platform, isNotNull);
        final browser = MethodChannel(
          'melody/browser/${platform!.controller.viewId}',
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(seconds: 2));
          await browser.invokeMethod('load', {'url': '$root/second'});
          await Future<void>.delayed(const Duration(seconds: 2));
        });
        await tester.pump();
        await tester.tap(find.byTooltip('Previous webpage'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.runAsync(() async {
          await expectLater(
            service.prepare('$root/page'),
            throwsA(isA<PlatformException>()),
          );
          await expectLater(
            service.prepare('file:///test.mp3'),
            throwsA(isA<PlatformException>()),
          );
          await expectLater(
            service.prepare('$root/fake.mp3'),
            throwsA(isA<PlatformException>()),
          );
          await expectLater(
            service.prepare('$root/missing.mp3'),
            throwsA(isA<PlatformException>()),
          );
          final prepared = await service.prepare('$root/redirect');
          expect(prepared['name'], 'Melody browser QA.mp3');
          expect(prepared['size'], browserAudioFixture.length);
          final id = await service.enqueue(
            prepared['token'] as String,
            prepared['name'] as String,
            false,
          );
          ids.add(id);
          Map<String, dynamic>? completed;
          final watch = Stopwatch()..start();
          while (completed == null) {
            final row = (await service.list()).firstWhere(
              (row) => row['id'] == id,
            );
            if (row['state'] == 'complete') {
              completed = row;
              break;
            }
            if (['failed', 'invalid'].contains(row['state'])) {
              fail('Download failed: $row');
            }
            if (watch.elapsed.inSeconds > 45) {
              fail('MP3 download timed out: $row');
            }
            await Future<void>.delayed(const Duration(milliseconds: 250));
          }
          expect(
            (await MusicDownloads().list()).any(
              (row) => row['id'] == id && row['state'] == 'complete',
            ),
            true,
          );
          final song = await service.song(id);
          expect(song.title, 'Melody browser QA');
          expect(song.artist, 'Melody verification');
          expect(song.duration, greaterThan(1800));
          paths.add('/storage/emulated/0/Download/Melody/${completed['name']}');
          final disk = File(paths.last);
          expect(await disk.readAsBytes(), browserAudioFixture);
          await app.audio!.load([song]);
          await until(() => app.audio!.player.playing);
          await Future<void>.delayed(const Duration(milliseconds: 300));
          expect(app.audio!.player.position.inMilliseconds, greaterThan(0));
          await app.audio!.pause();
          if (app.permission == 'granted') {
            await app.scan();
            expect(
              app.songs.any((item) => item.fileName == completed!['name']),
              true,
            );
          }
          expect(audioRequests, greaterThanOrEqualTo(2));
        });
        await tester.tap(find.byTooltip('Your downloads'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.runAsync(
          () async => Future<void>.delayed(const Duration(seconds: 2)),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Complete'), findsWidgets);
        await capture('design-downloads');
        // Follow a download link through the actual WebView -> Flutter confirmation.
        final before = await tester.runAsync(
          () async => (await service.list()).map((row) => row['id']).toSet(),
        );
        await tester.tap(find.byTooltip('Return to browser'));
        await tester.pump();
        await tester.runAsync(() async {
          await browser.invokeMethod('load', {'url': '$root/song.mp3'});
          await Future<void>.delayed(const Duration(seconds: 1));
        });
        await tester.pumpAndSettle();
        expect(find.text('Download audio'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Download'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.runAsync(() async {
          Map<String, dynamic>? uiDownload;
          final watch = Stopwatch()..start();
          while (uiDownload == null) {
            final fresh = (await service.list())
                .where((row) => !before!.contains(row['id']))
                .toList();
            if (fresh.isNotEmpty) {
              final item = fresh.first;
              final id = item['id'] as int;
              if (!ids.contains(id)) ids.add(id);
              if (item['state'] == 'complete') {
                uiDownload = item;
                break;
              }
              if (['failed', 'invalid'].contains(item['state'])) {
                fail('WebView download failed: $item');
              }
            }
            if (watch.elapsed.inSeconds > 30) {
              fail('The WebView download did not complete');
            }
            await Future<void>.delayed(const Duration(milliseconds: 100));
          }
          final cancelled = await service.prepare('$root/audio');
          final cancelledId = await service.enqueue(
            cancelled['token'] as String,
            'Melody cancelled check.mp3',
            false,
          );
          ids.add(cancelledId);
          await service.cancel(cancelledId);
          ids.remove(cancelledId);
          expect(
            (await service.list()).any((row) => row['id'] == cancelledId),
            false,
          );
        });
        await tester.pump(const Duration(milliseconds: 300));
        await capture('design-downloads');
        expect(tester.takeException(), isNull);
      } finally {
        await prefs.setInt('startupTab', 0);
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(() async {
          await app.audio?.clear();
          // Only IDs created by this test are removed; never touch the user's downloads.
          for (final id in ids) {
            await service.cancel(id);
          }
          await server.close(force: true);
          await requests.cancel();
        });
      }
    },
  );
}
