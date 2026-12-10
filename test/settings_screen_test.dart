import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_player/app/theme/app_theme.dart';
import 'package:music_player/core/services/device_music.dart';
import 'package:music_player/features/browser/data/music_downloads.dart';
import 'package:music_player/features/library/domain/library_folders.dart';
import 'package:music_player/features/library/domain/song.dart';
import 'package:music_player/features/settings/data/preferences.dart';
import 'package:music_player/features/settings/presentation/settings_screen.dart';
import 'package:music_player/shared/providers/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SettingsApp extends AppController {
  int scans = 0;
  @override
  Future<void> scan({bool requestPermission = false}) async {
    scans++;
    notifyListeners();
  }
}

void main() {
  late _SettingsApp app;
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'excludedFolders': ['/storage/emulated/0/Old'],
    });
    app = _SettingsApp()
      ..preferences = Preferences(await SharedPreferences.getInstance())
      ..ready = true
      ..songs = [
        for (final folder in ['Rock', 'Rock Live'])
          Song(
            id: folder,
            title: folder,
            folder: '/storage/emulated/0/Music/$folder',
            filePath: 'content://media/$folder',
            fileName: '$folder.mp3',
            fileFormat: 'MP3',
          ),
      ];
  });

  Future<void> show(
    WidgetTester tester, {
    double scale = 1,
    Brightness brightness = Brightness.dark,
  }) async {
    tester.view.physicalSize = const Size(360, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appProvider.overrideWith((ref) => app)],
        child: MaterialApp(
          theme: melodyTheme(brightness),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    if (find.text(label).evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        find.text(label),
        180,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  test('Folder selections hide descendants without hiding similarly named siblings', () {
    const hidden = ['/storage/emulated/0/Music/Rock'];
    expect(isExcludedFolder('/storage/emulated/0/Music/Rock', hidden), true);
    expect(
      isExcludedFolder('/storage/emulated/0/Music/Rock/Live', hidden),
      true,
    );
    expect(
      isExcludedFolder('/storage/emulated/0/Music/Rock Live', hidden),
      false,
    );
    expect(
      isExcludedFolder('/storage/emulated/0/Old music', ['OLD MUSIC']),
      true,
    );
  });

  testWidgets(
    'Appearance and playback choices save preferences through simple pages',
    (tester) async {
      await show(tester);
      expect(find.byType(SwitchListTile), findsNothing);
      await tap(tester, 'Appearance');
      await tap(tester, 'Theme');
      await tap(tester, 'Light');
      expect(app.preferences.get('theme', 0), 1);
      await tap(tester, 'Opening tab');
      await tap(tester, 'Browser');
      expect(app.preferences.get('startupTab', 0), 4);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, 'Playback');
      await tap(tester, 'Speed');
      await tap(tester, '1.25\u00d7');
      expect(app.preferences.get('speed', 1.0), 1.25);
      await tap(tester, 'Repeat');
      await tap(tester, 'All songs');
      expect(app.preferences.get('repeat', 0), 2);
      await tap(tester, 'Keep my queue');
      expect(app.preferences.get('rememberSong', true), false);
      final progress = tester.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, 'Save song progress'),
      );
      final resume = tester.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, 'Auto-play on open'),
      );
      expect(progress.onChanged, isNull);
      expect(resume.onChanged, isNull);
      await tap(tester, 'Keep my queue');
      await tap(tester, 'Auto-play on open');
      expect(app.preferences.get('resume', false), true);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Folder checklist and download controls remain functional', (
    tester,
  ) async {
    var cleared = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(MusicDownloads.channel, (call) async {
          expect(call.method, 'clearBrowsing');
          cleared = true;
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MusicDownloads.channel, null),
    );
    await show(tester);
    await tap(tester, 'Music library');
    await tap(tester, 'Hidden folders');
    await tap(tester, 'Old');
    await tap(tester, 'Rock');
    await tap(tester, 'Save');
    expect(app.preferences.get('excludedFolders', <String>[]), [
      '/storage/emulated/0/Music/Rock',
    ]);
    expect(app.scans, 1);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, 'Browser & downloads');
    await tap(tester, 'Wi-Fi only');
    expect(app.preferences.get('wifiDownloads', false), true);
    await tap(tester, 'Clear website data');
    await tap(tester, 'Confirm');
    expect(cleared, true);
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets('Settings stay readable with larger text in $brightness', (
      tester,
    ) async {
      await show(tester, scale: 1.7, brightness: brightness);
      await tap(tester, 'Appearance');
      await tap(tester, 'Opening tab');
      await tap(tester, 'Browser');
      expect(app.preferences.get('startupTab', 0), 4);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, 'About Melody');
      await tap(tester, 'Supported audio files');
      await tap(tester, 'Close');
      await tap(tester, 'Developer details');
      expect(find.text('Dinuka Dilshan'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Contact developer'),
        180,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Contact developer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Developer actions open separate drafts and support copying email',
    (tester) async {
      final drafts = <bool>[];
      String? copied;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(DeviceMusic.channel, (call) async {
        expect(call.method, 'contactDeveloper');
        drafts.add((call.arguments as Map)['feedback'] as bool);
        return true;
      });
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(DeviceMusic.channel, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      await show(tester);
      await tap(tester, 'About Melody');
      await tap(tester, 'Developer details');
      expect(find.text('Dinuka Dilshan'), findsOneWidget);
      expect(find.text('dinukadilshan1009@gmail.com'), findsOneWidget);
      await tap(tester, 'Copy email');
      expect(copied, 'dinukadilshan1009@gmail.com');
      await tap(tester, 'Feedback');
      await tap(tester, 'Contact developer');
      expect(drafts, [true, false]);
      expect(find.text('Unable to open email'), findsNothing);
      messenger.setMockMethodCallHandler(
        DeviceMusic.channel,
        (_) async => false,
      );
      await tap(tester, 'Feedback');
      expect(find.text('Unable to open email'), findsOneWidget);
      copied = null;
      await tester.tap(find.widgetWithText(TextButton, 'Copy email').last);
      await tester.pumpAndSettle();
      expect(copied, 'dinukadilshan1009@gmail.com');
      expect(find.text('Unable to open email'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
