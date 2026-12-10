import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../../library/domain/song.dart';
import '../../../core/services/serial_executor.dart';
import '../../settings/data/preferences.dart';

/// Owns the single decoder and media session for both UI and system controls.
class MelodyAudioHandler extends BaseAudioHandler with SeekHandler {
  final Preferences preferences;
  final AudioPlayer player = AudioPlayer(maxSkipsOnError: 5);
  final errors = StreamController<String>.broadcast();
  final timerChanges = StreamController<DateTime?>.broadcast();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  List<Song> songs = [];
  DateTime? sleepDeadline;
  Timer? _sleepTimer, _saveTimer;
  Future<void> Function(String id)? onPlayed;
  Future<void> Function(String id, int milliseconds)? onDuration;
  String? _lastRecorded;
  final _operations = SerialExecutor();
  bool _loading = false, _desiredPlaying = false, _disposed = false;
  int _loadRequest = 0, _commandRevision = 0;
  int get commandRevision => _commandRevision;
  int _fadeGeneration = 0;
  int _transportGeneration = 0;
  double volume = 1;

  MelodyAudioHandler(this.preferences) {
    _subscriptions.add(
      player.playbackEventStream.listen(
        (_) => _broadcast(),
        onError: (Object e) => report(e),
      ),
    );
    _subscriptions.add(player.errorStream.listen((e) => report(e)));
    _subscriptions.add(
      player.positionDiscontinuityStream.listen((event) {
        if (event.reason == PositionDiscontinuityReason.autoAdvance &&
            event.previousEvent.currentIndex == event.event.currentIndex) {
          _lastRecorded = null;
          _record();
        }
      }),
    );
    _subscriptions.add(
      player.currentIndexStream.listen((index) {
        if (index != null && index < songs.length) {
          mediaItem.add(item(songs[index]));
        }
        _record();
        _broadcast();
        unawaited(save());
      }),
    );
    _subscriptions.add(
      player.playerStateStream.listen((s) {
        if (s.processingState == ProcessingState.completed) {
          _desiredPlaying = false;
          unawaited(player.pause());
        }
        _record();
        _broadcast();
      }),
    );
    _subscriptions.add(
      player.durationStream.listen((duration) {
        final current = mediaItem.value;
        if (current != null && duration != null) {
          mediaItem.add(current.copyWith(duration: duration));
        }
      }),
    );
    _saveTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (player.playing) {
        unawaited(save());
      }
      if (player.playing && current != null) {
        unawaited(onDuration?.call(current!.id, 5000));
      }
    });
  }

  Future<void> configure() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    volume = preferences.get('volume', 1.0).clamp(0.0, 1.0);
    await player.setVolume(volume);
    await player.setSpeed(preferences.get('speed', 1.0).clamp(.5, 2.0));
    await setRepeatMode(
      AudioServiceRepeatMode.values[preferences.get('repeat', 0).clamp(0, 3)],
    );
    await setShuffleMode(
      preferences.get('shuffle', false)
          ? AudioServiceShuffleMode.all
          : AudioServiceShuffleMode.none,
    );
    final deadline = preferences.get('sleepDeadline', 0);
    if (deadline > DateTime.now().millisecondsSinceEpoch) {
      setSleepTimer(
        DateTime.fromMillisecondsSinceEpoch(deadline)
            .difference(DateTime.now()),
      );
    } else {
      await preferences.set('sleepDeadline', 0);
    }
  }

  Song? get current {
    final i = player.currentIndex;
    return i != null && i < songs.length ? songs[i] : null;
  }

  MediaItem item(Song s) => MediaItem(
    id: s.id,
    title: s.title,
    artist: s.artist,
    album: s.album,
    genre: s.genre,
    duration: Duration(milliseconds: s.duration),
    artUri: s.artworkPath == null ? null : Uri.file(s.artworkPath!),
  );
  AudioSource source(Song s) =>
      AudioSource.uri(Uri.parse(s.filePath), tag: item(s));
  void refreshMetadata(List<Song> library) {
    if (songs.isEmpty) {
      return;
    }
    final byId = {for (final song in library) song.id: song};
    songs = [for (final song in songs) byId[song.id] ?? song];
    queue.add(songs.map(item).toList());
    if (current != null) {
      mediaItem.add(
        item(current!).copyWith(
          duration:
              player.duration ?? Duration(milliseconds: current!.duration),
        ),
      );
    }
  }

  void report(Object error) {
    if (_disposed) {
      return;
    }
    errors.add(
      'Could not play this file. It may be missing, damaged, or unsupported by this device.',
    );
    playbackState.add(
      playbackState.value.copyWith(errorCode: 1, errorMessage: '$error'),
    );
  }

  void _record() {
    if (player.playing &&
        player.processingState == ProcessingState.ready &&
        current != null &&
        current!.id != _lastRecorded) {
      _lastRecorded = current!.id;
      unawaited(onPlayed?.call(current!.id));
    }
  }

  void _broadcast() {
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          player.playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: switch (player.processingState) {
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: player.playing,
        updatePosition: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
        queueIndex: player.currentIndex,
        repeatMode: switch (player.loopMode) {
          LoopMode.off => AudioServiceRepeatMode.none,
          LoopMode.one => AudioServiceRepeatMode.one,
          LoopMode.all => AudioServiceRepeatMode.all,
        },
        shuffleMode: player.shuffleModeEnabled
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
      ),
    );
  }

  Future<void> load(
    List<Song> tracks, {
    int index = 0,
    bool autoplay = true,
    Duration? position,
  }) {
    if (tracks.isEmpty || _disposed) {
      return Future.value();
    }
    final request = ++_loadRequest;
    ++_commandRevision;
    ++_transportGeneration;
    ++_fadeGeneration;
    _desiredPlaying = autoplay;
    _loading = true;
    final next = List<Song>.of(tracks);
    return _operations.run(() async {
      if (request != _loadRequest || _disposed) {
        return;
      }
      try {
        await player.pause();
        if (request != _loadRequest) {
          return;
        }
        _lastRecorded = null;
        songs = next;
        queue.add(songs.map(item).toList());
        await player.setAudioSources(
          songs.map(source).toList(),
          initialIndex: index.clamp(0, songs.length - 1),
          initialPosition: position ?? Duration.zero,
        );
        if (request != _loadRequest || _disposed) {
          return;
        }
        _loading = false;
        if (_desiredPlaying) {
          await _playForGeneration(_transportGeneration);
        }
        await save();
      } catch (error) {
        if (request == _loadRequest && error is! PlayerInterruptedException) {
          report(error);
        }
      } finally {
        if (request == _loadRequest) {
          _loading = false;
        }
      }
    });
  }

  @override
  Future<void> play() async {
    if (_disposed) {
      return;
    }
    ++_commandRevision;
    final generation = ++_transportGeneration;
    _desiredPlaying = true;
    if (!_loading) {
      await _playForGeneration(generation);
    }
  }

  Future<void> _playForGeneration(int generation) async {
    bool cancelled() =>
        generation != _transportGeneration || !_desiredPlaying || _disposed;
    try {
      if (songs.isEmpty || cancelled()) {
        return;
      }
      if (player.processingState == ProcessingState.completed) {
        _lastRecorded = null;
        await player.seek(Duration.zero, index: 0);
      }
      if (cancelled()) {
        return;
      }
      final fade = preferences.get('fade', false);
      if (fade) {
        await player.setVolume(0);
      } else {
        ++_fadeGeneration;
        await player.setVolume(volume);
      }
      if (cancelled()) {
        return;
      }
      unawaited(
        player.play().catchError((Object error) {
          if (!cancelled()) {
            report(error);
          }
        }),
      );
      if (fade) {
        await _fadeTo(volume);
      }
    } catch (error) {
      if (!cancelled()) {
        report(error);
      }
    }
  }

  @override
  Future<void> pause() async {
    if (_disposed) {
      return;
    }
    ++_commandRevision;
    _desiredPlaying = false;
    final generation = ++_transportGeneration;
    if (preferences.get('fade', false) && player.playing) {
      await _fadeTo(0);
      if (generation != _transportGeneration) {
        return;
      }
    } else {
      ++_fadeGeneration;
    }
    await player.pause();
    await player.setVolume(volume);
    await save();
  }

  Future<void> _fadeTo(double target) async {
    final generation = ++_fadeGeneration;
    final start = player.volume;
    for (var i = 1; i <= 15; i++) {
      if (generation != _fadeGeneration) {
        return;
      }
      await player.setVolume(start + (target - start) * i / 15);
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
  }

  Future<void> setVolume(double value) async {
    volume = value.clamp(0.0, 1.0);
    ++_fadeGeneration;
    await player.setVolume(volume);
    await preferences.set('volume', volume);
  }

  Future<void> _editQueue(Future<void> Function() action) {
    ++_commandRevision;
    return _operations.run(() async {
      if (_disposed) {
        return;
      }
      try {
        await action();
        await save();
      } catch (error) {
        report(error);
      }
    });
  }

  Future<void> _seek(Duration position) async {
    final duration =
        player.duration ?? Duration(milliseconds: current?.duration ?? 0);
    await player.seek(
      Duration(
        milliseconds: position.inMilliseconds.clamp(0, duration.inMilliseconds),
      ),
    );
  }

  @override
  Future<void> seek(Duration position) => _editQueue(() => _seek(position));
  @override
  Future<void> skipToNext() => _editQueue(() async {
    if (player.hasNext) {
      await player.seekToNext();
    } else if (player.loopMode == LoopMode.all && songs.isNotEmpty) {
      await player.seek(Duration.zero, index: player.effectiveIndices.first);
    }
  });
  @override
  Future<void> skipToPrevious() => _editQueue(() async {
    if (player.position.inSeconds > 3) {
      await _seek(Duration.zero);
    } else if (player.hasPrevious) {
      await player.seekToPrevious();
    } else {
      await _seek(Duration.zero);
    }
  });
  @override
  Future<void> skipToQueueItem(int index) => _editQueue(() async {
    if (index < 0 || index >= songs.length) {
      return;
    }
    await player.seek(Duration.zero, index: index);
    await play();
  });

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    await player.setLoopMode(
      repeatMode == AudioServiceRepeatMode.one
          ? LoopMode.one
          : repeatMode == AudioServiceRepeatMode.all
          ? LoopMode.all
          : LoopMode.off,
    );
    await preferences.set('repeat', repeatMode.index);
    _broadcast();
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    if (shuffleMode != AudioServiceShuffleMode.none) {
      await player.shuffle();
    }
    await player.setShuffleModeEnabled(
      shuffleMode != AudioServiceShuffleMode.none,
    );
    await preferences.set(
      'shuffle',
      shuffleMode != AudioServiceShuffleMode.none,
    );
    _broadcast();
  }

  @override
  Future<void> setSpeed(double speed) async {
    final bounded = speed.clamp(.5, 2.0);
    await player.setSpeed(bounded);
    await preferences.set('speed', bounded);
  }

  void _publishQueue() {
    queue.add(songs.map(item).toList());
    if (current != null) {
      mediaItem.add(
        item(current!).copyWith(
          duration:
              player.duration ?? Duration(milliseconds: current!.duration),
        ),
      );
    } else if (songs.isEmpty) {
      mediaItem.add(null);
    }
    _broadcast();
    _record();
  }

  Future<void> append(List<Song> tracks) {
    final additions = List<Song>.of(tracks);
    return _editQueue(() async {
      if (additions.isEmpty) {
        return;
      }
      final before = List<Song>.of(songs);
      songs = [...songs, ...additions];
      try {
        if (before.isEmpty) {
          await player.setAudioSources(additions.map(source).toList());
          if (_desiredPlaying) {
            await _playForGeneration(_transportGeneration);
          }
        } else {
          await player.addAudioSources(additions.map(source).toList());
        }
      } catch (error) {
        songs = before;
        _publishQueue();
        rethrow;
      }
      _publishQueue();
    });
  }

  Future<void> remove(int index) => _editQueue(() async {
    if (index < 0 || index >= songs.length) {
      return;
    }
    final before = List<Song>.of(songs);
    songs = List<Song>.of(songs)..removeAt(index);
    try {
      await player.removeAudioSourceAt(index);
      if (songs.isEmpty) {
        _desiredPlaying = false;
        ++_transportGeneration;
        await player.stop();
      }
    } catch (error) {
      songs = before;
      _publishQueue();
      rethrow;
    }
    _publishQueue();
  });
  Future<void> move(int oldIndex, int newIndex) => _editQueue(() async {
    if (oldIndex < 0 ||
        oldIndex >= songs.length ||
        newIndex < 0 ||
        newIndex >= songs.length) {
      return;
    }
    final before = List<Song>.of(songs);
    songs = List<Song>.of(songs);
    songs.insert(newIndex, songs.removeAt(oldIndex));
    try {
      await player.moveAudioSource(oldIndex, newIndex);
    } catch (error) {
      songs = before;
      _publishQueue();
      rethrow;
    }
    _publishQueue();
  });
  Future<void> clear() {
    ++_loadRequest;
    ++_transportGeneration;
    ++_fadeGeneration;
    _desiredPlaying = false;
    _loading = false;
    return _editQueue(() async {
      await player.stop();
      await player.clearAudioSources();
      songs = [];
      _lastRecorded = null;
      _publishQueue();
      await preferences.set('queue', '[]');
      await super.stop();
    });
  }

  Future<void> save() => preferences.saveQueue(
    songs.map((s) => s.id).toList(),
    player.currentIndex ?? 0,
    player.position.inMilliseconds,
  );
  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    sleepDeadline = duration == null ? null : DateTime.now().add(duration);
    unawaited(
      preferences.set(
        'sleepDeadline',
        sleepDeadline?.millisecondsSinceEpoch ?? 0,
      ),
    );
    timerChanges.add(sleepDeadline);
    if (duration != null) {
      _sleepTimer = Timer(duration, () {
        unawaited(pause());
        setSleepTimer(null);
      });
    }
  }

  @override
  Future<void> stop() async {
    ++_commandRevision;
    ++_transportGeneration;
    _desiredPlaying = false;
    ++_fadeGeneration;
    await player.stop();
    await save();
    await super.stop();
  }

  Future<void> dispose() async {
    _disposed = true;
    ++_loadRequest;
    ++_transportGeneration;
    ++_fadeGeneration;
    _sleepTimer?.cancel();
    _saveTimer?.cancel();
    await _operations.idle;
    for (final s in _subscriptions) {
      await s.cancel();
    }
    await player.dispose();
    await errors.close();
    await timerChanges.close();
  }
}
