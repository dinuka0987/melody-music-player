import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/music_design.dart';
import '../../../shared/widgets/music_motion.dart';
import '../../library/domain/song.dart';

class Turntable extends StatefulWidget {
  final Song song;
  final bool playing;
  final Duration position, duration;
  final ValueChanged<Duration> onSeek;
  final double size;
  const Turntable({
    super.key,
    required this.song,
    required this.playing,
    required this.position,
    required this.duration,
    required this.onSeek,
    required this.size,
  });
  @override
  State<Turntable> createState() => _TurntableState();
}

class _TurntableState extends State<Turntable>
    with SingleTickerProviderStateMixin {
  late final rotation = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  double? drag;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncAnimation();
  }

  @override
  void didUpdateWidget(Turntable oldWidget) {
    super.didUpdateWidget(oldWidget);
    syncAnimation();
  }

  void syncAnimation() {
    if (widget.playing &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled) {
      if (!rotation.isAnimating) {
        rotation.repeat();
      }
    } else {
      rotation.stop();
    }
  }

  @override
  void dispose() {
    rotation.dispose();
    super.dispose();
  }

  void seekAt(Offset local, {bool commit = false}) {
    final center = Offset(widget.size / 2, widget.size / 2);
    final delta = local - center;
    // Only the lower semicircle is the seek control. The sleeve stays inert.
    if (delta.dy < 0 ||
        delta.distance < widget.size * .4 ||
        widget.duration.inMilliseconds <= 0) {
      return;
    }
    final value = (1 - math.atan2(delta.dy, delta.dx) / math.pi).clamp(
      0.0,
      1.0,
    );
    setState(() => drag = value);
    if (commit) {
      commitSeek();
    }
  }

  void commitSeek() {
    if (drag != null) {
      widget.onSeek(
        Duration(
          milliseconds: (drag! * widget.duration.inMilliseconds).round(),
        ),
      );
    }
    setState(() => drag = null);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress =
        drag ??
        (widget.position.inMilliseconds /
                math.max(1, widget.duration.inMilliseconds))
            .clamp(0.0, 1.0);
    final current = Duration(
      milliseconds: (progress * widget.duration.inMilliseconds).round(),
    );
    return Semantics(
      label: 'Playback position',
      value: '${timeLabel(current)} of ${timeLabel(widget.duration)}',
      increasedValue:
          '${timeLabel(Duration(milliseconds: (widget.position.inMilliseconds + 10000).clamp(0, widget.duration.inMilliseconds)))} of ${timeLabel(widget.duration)}',
      decreasedValue:
          '${timeLabel(Duration(milliseconds: (widget.position.inMilliseconds - 10000).clamp(0, widget.duration.inMilliseconds)))} of ${timeLabel(widget.duration)}',
      onIncrease: () =>
          widget.onSeek(widget.position + const Duration(seconds: 10)),
      onDecrease: () =>
          widget.onSeek(widget.position - const Duration(seconds: 10)),
      child: GestureDetector(
        key: const ValueKey('turntable-seek'),
        onTapUp: (event) => seekAt(event.localPosition, commit: true),
        onPanUpdate: (event) => seekAt(event.localPosition),
        onPanEnd: (_) => commitSeek(),
        onPanCancel: () => setState(() => drag = null),
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(widget.size),
                painter: MusicArcPainter(
                  progress: progress,
                  color: scheme.primary,
                  track: scheme.outline,
                  stroke: 4,
                ),
              ),
              Hero(
                tag: 'now-playing-artwork',
                transitionOnUserGestures: true,
                flightShuttleBuilder: recordArtworkFlight(widget.song),
                child: RotationTransition(
                  turns: rotation,
                  child: RecordArtwork(
                    song: widget.song,
                    size: widget.size * .76,
                    centerLabel: true,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: widget.size * .41,
                child: Text(
                  timeLabel(current),
                  style: const TextStyle(fontSize: 9),
                ),
              ),
              Positioned(
                right: 0,
                top: widget.size * .41,
                child: Text(
                  '-${timeLabel(widget.duration - current)}',
                  style: const TextStyle(fontSize: 9),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: widget.size * .4,
                child: const PlayerCollapseRegion(
                  key: ValueKey('player-artwork-drag'),
                  child: SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
