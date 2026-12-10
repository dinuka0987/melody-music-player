import 'package:material_ui/material_ui.dart';

class EqualizerGraph extends StatelessWidget {
  final List<double> levels;
  final List<int> frequencies;
  final double minimum, maximum;
  final bool enabled;
  final void Function(int, double) onChanged;
  final VoidCallback onChangeEnd;
  const EqualizerGraph({
    super.key,
    required this.levels,
    required this.frequencies,
    required this.minimum,
    required this.maximum,
    required this.enabled,
    required this.onChanged,
    required this.onChangeEnd,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const height = 255.0;
      void update(Offset point) {
        if (!enabled || levels.isEmpty || maximum <= minimum) {
          return;
        }
        final rect = Rect.fromLTRB(
          24,
          35,
          constraints.maxWidth - 32,
          height - 20,
        );
        final index =
            (((point.dx - rect.left) / rect.width) * (levels.length - 1))
                .round()
                .clamp(0, levels.length - 1);
        final value =
            maximum -
            ((point.dy - rect.top) / rect.height).clamp(0.0, 1.0) *
                (maximum - minimum);
        onChanged(index, value);
      }

      return Semantics(
        label: 'Equalizer frequency curve. Drag the white points to adjust frequency bands.',
        child: GestureDetector(
          key: const ValueKey('equalizer-graph'),
          onPanUpdate: enabled ? (e) => update(e.localPosition) : null,
          onPanEnd: enabled ? (_) => onChangeEnd() : null,
          onTapUp: enabled
              ? (e) {
                  update(e.localPosition);
                  onChangeEnd();
                }
              : null,
          child: Stack(
            children: [
              CustomPaint(
                size: Size(constraints.maxWidth, height),
                painter: _CurvePainter(
                  levels: List.of(levels),
                  frequencies: frequencies,
                  minimum: minimum,
                  maximum: maximum,
                  accent: enabled
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outline,
                  grid: Theme.of(context).colorScheme.outlineVariant,
                  foreground: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (maximum > minimum)
                for (var i = 0; i < levels.length; i++)
                  Positioned(
                    left:
                        (levels.length == 1
                            ? (constraints.maxWidth - 8) / 2
                            : 24 +
                                  (constraints.maxWidth - 56) *
                                      i /
                                      (levels.length - 1)) -
                        16,
                    top:
                        35 +
                        (height - 55) *
                            (1 - (levels[i] - minimum) / (maximum - minimum))
                                .clamp(0.0, 1.0) -
                        16,
                    child: Semantics(
                      label: '${frequencies[i]} Hertz',
                      value: '${(levels[i] / 100).toStringAsFixed(1)} decibels',
                      increasedValue: enabled
                          ? '${((levels[i] + 100).clamp(minimum, maximum) / 100).toStringAsFixed(1)} decibels'
                          : null,
                      decreasedValue: enabled
                          ? '${((levels[i] - 100).clamp(minimum, maximum) / 100).toStringAsFixed(1)} decibels'
                          : null,
                      onIncrease: enabled
                          ? () {
                              onChanged(
                                i,
                                (levels[i] + 100).clamp(minimum, maximum),
                              );
                              onChangeEnd();
                            }
                          : null,
                      onDecrease: enabled
                          ? () {
                              onChanged(
                                i,
                                (levels[i] - 100).clamp(minimum, maximum),
                              );
                              onChangeEnd();
                            }
                          : null,
                      child: const SizedBox(width: 32, height: 32),
                    ),
                  ),
            ],
          ),
        ),
      );
    },
  );
}

class _CurvePainter extends CustomPainter {
  final List<double> levels;
  final List<int> frequencies;
  final double minimum, maximum;
  final Color accent, grid, foreground;
  const _CurvePainter({
    required this.levels,
    required this.frequencies,
    required this.minimum,
    required this.maximum,
    required this.accent,
    required this.grid,
    required this.foreground,
  });
  void label(Canvas canvas, String text, Offset position) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontFamily: 'Poppins', fontSize: 8, color: foreground),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, position - Offset(painter.width / 2, 0));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (levels.isEmpty || maximum <= minimum) {
      return;
    }
    final rect = Rect.fromLTRB(24, 35, size.width - 32, size.height - 20);
    final points = <Offset>[];
    for (var i = 0; i < levels.length; i++) {
      final x = levels.length == 1
          ? rect.center.dx
          : rect.left + rect.width * i / (levels.length - 1);
      final y =
          rect.top +
          rect.height *
              (1 - (levels[i] - minimum) / (maximum - minimum)).clamp(0.0, 1.0);
      points.add(Offset(x, y));
      canvas.drawLine(
        Offset(x, rect.top),
        Offset(x, rect.bottom),
        Paint()
          ..color = grid
          ..strokeWidth = .6,
      );
      final f = frequencies[i];
      label(
        canvas,
        f >= 1000
            ? '${(f / 1000).toStringAsFixed(f % 1000 == 0 ? 0 : 1)}kHz'
            : '${f}Hz',
        Offset(x, 10),
      );
    }
    for (var i = 0; i <= 8; i++) {
      final y = rect.top + rect.height * i / 8;
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()
          ..color = grid
          ..strokeWidth = .6,
      );
      label(
        canvas,
        ((maximum - (maximum - minimum) * i / 8) / 100).toStringAsFixed(0),
        Offset(size.width - 12, y - 5),
      );
    }
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final mid = (points[i - 1].dx + points[i].dx) / 2;
      path.cubicTo(
        mid,
        points[i - 1].dy,
        mid,
        points[i].dy,
        points[i].dx,
        points[i].dy,
      );
    }
    final fill = Path.from(path)
      ..lineTo(points.last.dx, rect.bottom)
      ..lineTo(points.first.dx, rect.bottom)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [accent.withValues(alpha: .5), accent.withValues(alpha: .02)],
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = accent
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
    for (final point in points) {
      canvas.drawCircle(point, 9, Paint()..color = const Color(0xFFF4F6FA));
    }
  }

  @override
  bool shouldRepaint(_CurvePainter oldDelegate) => true;
}
