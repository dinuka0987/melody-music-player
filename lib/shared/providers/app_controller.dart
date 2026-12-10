import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/app_database.dart';
import '../../core/services/device_music.dart';
import '../../features/library/data/music_repository.dart';
import '../../features/library/data/music_scanner.dart';
import '../../features/library/domain/song.dart';
import '../../features/library/domain/library_folders.dart';
import '../../features/player/data/melody_audio_handler.dart';
import '../../features/settings/data/preferences.dart';

final appProvider = ChangeNotifierProvider<AppController>(
  (ref) => AppController(),
);
final bootstrapProvider = FutureProvider<void>(
  (ref) => ref.read(appProvider).initialize(),
);

class AppController extends ChangeNotifier {
  /// Tests can isolate their private fixture library; normal app discovery is always on.
  final bool automaticDiscovery;
  AppController({this.automaticDiscovery = true});
  late LocalMusicRepository repository;
  late Preferences preferences;
  MelodyAudioHandler? audio;
  final DeviceMusic device = DeviceMusic();
  late final MusicScanner scanner = MusicScanner(device);
  List<Song> _songs = [];
  Map<String, Song> _songsById = {};
  List<Song> get songs => _songs;
  set songs(List<Song> value) {
    _songs = value;
    _songsById = {for (final song in value) song.id: song};
  }

  List<Map<String, Object?>> playlists = [];
  String permission = 'denied';
  String? error;
  bool ready = false, scanning = false;
  StreamSubscription<String>? _errors;
  StreamSubscription<dynamic>? _libraryChanges;
  Timer? _refreshDebounce;
  int get themeIndex => ready ? preferences.get('theme', 0) : 0;

  Future<void> initialize() async {
    if (ready) {
      return;
    }
    preferences = Preferences(await SharedPreferences.getInstance());
    // Capture before the player's initial empty stream can save an empty queue.
    final savedQueue = preferences.savedQueue;
    final savedQueueIndex = preferences.get('queueIndex', 0);
    final savedPosition = preferences.get('position', 0);
    if (!DeviceMusic.supported) {
      throw UnsupportedError(
        'Melody currently supports Android. Run on an Android device or emulator.',
      );
    }
    repository = LocalMusicRepository(await AppDatabase.open());
    try {
      audio = await AudioService.init<MelodyAudioHandler>(
        builder: () => MelodyAudioHandler(preferences),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'melody.playback',
          androidNotificationChannelName: 'Music playback',
          androidNotificationOngoing: false,
          androidStopForegroundOnPause: false,
          androidNotificationIcon: 'drawable/ic_notification',
          fastForwardInterval: Duration(seconds: 10),
          rewindInterval: Duration(seconds: 10),
        ),
      );
      audio!.onPlayed = (id) async {
        await run(() async {
          await repository.played(id);
          final updated = await repository.song(id);
          if (updated != null && _songsById.containsKey(id)) {
            final index = _songs.indexWhere((song) => song.id == id);
            songs = List<Song>.of(_songs)..[index] = updated;
            notifyListeners();
          }
        });
      };
      audio!.onDuration = (id, duration) =>
          run(() => repository.recordDuration(id, duration));
      _errors = audio!.errors.stream.listen((message) {
        error = message;
        notifyListeners();
      });
      await audio!.configure();
    } catch (e) {
      error = 'Audio initialization failed. Restart Melody to retry. $e';
    }
    permission = await device.permission();
    _watchLibrary();
    ready = true;
    await reload();
    if (permission == 'granted' && automaticDiscovery) {
      await scan();
    }
    if (audio != null && preferences.get('rememberSong', true)) {
      final byId = {for (final s in songs) s.id: s};
      final ids = savedQueue;
      final savedIndex = savedQueueIndex;
      final currentId = ids.isNotEmpty
          ? ids[savedIndex.clamp(0, ids.length - 1)]
          : null;
      final tracks = ids.map((id) => byId[id]).whereType<Song>().toList();
      if (tracks.isNotEmpty) {
        final index = tracks.indexWhere((s) => s.id == currentId);
        await audio!.load(
          tracks,
          index: index < 0 ? 0 : index,
          position: Duration(
            milliseconds: preferences.get('rememberPosition', true)
                ? savedPosition
                : 0,
          ),
          autoplay: preferences.get('resume', false),
        );
      }
    }
    notifyListeners();
  }

  Future<void> reload() async {
    songs = await repository.songs();
    playlists = await repository.playlists();
    audio?.refreshMetadata(songs);
    notifyListeners();
  }

  void _scheduleRefresh() {
    if (!ready || permission != 'granted' || !automaticDiscovery) {
      return;
    }
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 800), () {
      if (scanning) {
        _scheduleRefresh();
        return;
      }
      unawaited(scan());
    });
  }

  void _watchLibrary() {
    if (permission != 'granted' || !automaticDiscovery) {
      return;
    }
    _libraryChanges ??= device.libraryChanges.listen(
      (_) => _scheduleRefresh(),
      onError: (Object _) {
        // Startup and lifecycle refreshes remain available if observation stops.
      },
    );
  }

  Future<void> run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      error = 'The operation could not finish: $e';
      notifyListeners();
    }
  }

  Future<void> scan({bool requestPermission = false}) async {
    if (scanning) {
      return;
    }
    scanning = true;
    notifyListeners();
    await run(() async {
      permission = await device.permission(request: requestPermission);
      _watchLibrary();
      if (permission == 'granted') {
        final found = await scanner.deviceSongs();
        final exclusions = preferences.get('excludedFolders', <String>[]);
        await repository.mergeScan(
          found.where((s) => !isExcludedFolder(s.folder, exclusions)).toList(),
          'device',
        );
      }
      await repository.mergeScan(await scanner.importedSongs(), 'import');
      await reload();
    });
    scanning = false;
    notifyListeners();
  }

  Future<void> importFiles() async {
    if (scanning) {
      return;
    }
    scanning = true;
    notifyListeners();
    await run(() async {
      await repository.mergeScan(await scanner.importFiles(), 'import');
      await reload();
    });
    scanning = false;
    notifyListeners();
  }

  Future<void> importFolder() async {
    if (scanning) {
      return;
    }
    scanning = true;
    notifyListeners();
    await run(() async {
      await device.importFolder((await scanner.imports).path);
      await repository.mergeScan(await scanner.importedSongs(), 'import');
      await reload();
    });
    scanning = false;
    notifyListeners();
  }

  Future<void> favorite(Song s) => run(() async {
    await repository.favorite(s);
    await reload();
  });
  Future<void> setting(String key, Object value) async {
    await preferences.set(key, value);
    notifyListeners();
  }

  Song latest(Song song) => _songsById[song.id] ?? song;
  void clearError() {
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_errors?.cancel());
    _refreshDebounce?.cancel();
    unawaited(_libraryChanges?.cancel());
    super.dispose();
  }
}
