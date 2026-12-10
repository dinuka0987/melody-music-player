import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class EffectDial extends StatelessWidget {
  final String label;
  final double value;
  final bool enabled;
  final ValueChanged<double> onChanged, onChangeEnd;
  const EffectDial({
    super.key,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
    required this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = math.min(150.0, constraints.maxWidth);
      final valueLabel = '${(value / 10).round()}%';
      var latest = value;
      void adjust(double next) {
        final bounded = next.clamp(0.0, 1000.0);
        onChanged(bounded);
        onChangeEnd(bounded);
      }

      void point(Offset point, {bool commit = false}) {
        final delta = point - Offset(size / 2, size / 2);
        if (delta.distance < size * .2) {
          return;
        }
        final angle =
            (math.atan2(delta.dy, delta.dx) + math.pi / 2) % (math.pi * 2);
        var ratio = angle / (math.pi * 2);
        if (value > 900 && ratio < .1) {
          ratio = 1;
        } else if (value < 100 && ratio > .9) {
          ratio = 0;
        }
        final next = (ratio * 100).round() * 10.0;
        latest = next;
        onChanged(next);
        if (commit) {
          onChangeEnd(next);
        }
      }

      return Center(
        child: Semantics(
          label: label.replaceAll('\n', ' '),
          enabled: enabled,
          value: enabled ? valueLabel : 'Unavailable',
          increasedValue: enabled
              ? '${((value + 50).clamp(0, 1000) / 10).round()}%'
              : null,
          decreasedValue: enabled
              ? '${((value - 50).clamp(0, 1000) / 10).round()}%'
              : null,
          onIncrease: enabled ? () => adjust(value + 50) : null,
          onDecrease: enabled ? () => adjust(value - 50) : null,
          child: GestureDetector(
            onTapUp: enabled
                ? (event) => point(event.localPosition, commit: true)
                : null,
            onPanUpdate: enabled ? (event) => point(event.localPosition) : null,
            onPanStart: enabled ? (event) => point(event.localPosition) : null,
            onPanEnd: enabled ? (_) => onChangeEnd(latest) : null,
            child: SizedBox.square(
              dimension: size,
              child: CustomPaint(
                painter: _DialPainter(
                  value / 1000,
                  enabled
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outline,
                  Theme.of(context).colorScheme.outlineVariant,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        enabled ? valueLabel : '—',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _DialPainter extends CustomPainter {
  final double value;
  final Color color, track;
  const _DialPainter(this.value, this.color, this.track);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(9, 9, size.width - 18, size.height - 18);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(rect.center, rect.width / 2, pen..color = track);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      pen..color = color,
    );
    final angle = -math.pi / 2 + math.pi * 2 * value;
    canvas.drawCircle(
      rect.center + Offset(math.cos(angle), math.sin(angle)) * rect.width / 2,
      9,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.value != value || old.color != color || old.track != track;
}
