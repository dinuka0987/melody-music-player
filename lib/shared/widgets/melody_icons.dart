import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum MelodyGlyph {
  mail,
  feedback,
  share,
  globe,
  download,
  library,
  heart,
  heartFilled,
  timer,
  album,
  playlistAdd,
  settings,
  equalizer,
  repeat,
  repeatOne,
  back,
  forward,
  next,
  previous,
  note,
  shuffle,
  more,
  moreHorizontal,
  play,
  fastForward,
  rewind,
  pause,
  add,
  search,
  searchOff,
  playlist,
  recentlyAdded,
  recentlyPlayed,
  mostPlayed,
  favoritePlaylist,
  home,
  folder,
  folderAdd,
  artists,
  genres,
  close,
  edit,
  lyrics,
  info,
  error,
  remove,
  check,
  radio,
  radioOff,
  refresh,
  radar,
  sort,
  up,
  down,
  grid,
  list,
  headphones,
  moon,
  volumeLow,
  volumeHigh,
  copy,
  clean,
  privacy,
  external,
  bolt,
  audioFile,
}

/// Hand-drawn vector symbols based on the supplied music-player icon sheet.
/// These are paths, not Material Icons or another icon font.
class MelodyIcon extends StatelessWidget {
  final MelodyGlyph icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  const MelodyIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });
  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final resolved =
        (color ?? theme.color ?? Theme.of(context).colorScheme.onSurface)
            .withValues(
              alpha:
                  (color ??
                          theme.color ??
                          Theme.of(context).colorScheme.onSurface)
                      .a *
                  (theme.opacity ?? 1),
            );
    final child = Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox.square(
        dimension: size ?? theme.size ?? 24,
        child: CustomPaint(painter: MelodyIconPainter(icon, resolved)),
      ),
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: child)
        : Semantics(label: semanticLabel, image: true, child: child);
  }
}

class MelodyIconPainter extends CustomPainter {
  final MelodyGlyph glyph;
  final Color color;
  const MelodyIconPainter(this.glyph, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final ink = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    void line(double x, double y, double x2, double y2) =>
        canvas.drawLine(Offset(x, y), Offset(x2, y2), pen);
    void path(Path p) => canvas.drawPath(p, pen);
    void circle(double x, double y, double r) =>
        canvas.drawCircle(Offset(x, y), r, pen);
    void dot(double x, double y, double r) =>
        canvas.drawCircle(Offset(x, y), r, ink);
    void box(double x, double y, double w, double h, [double radius = 0]) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(radius),
          ),
          pen,
        );
    void triangle(double x, {double opacity = 1}) => canvas.drawPath(
      Path()
        ..moveTo(x, 5.5)
        ..lineTo(x + 10, 12)
        ..lineTo(x, 18.5)
        ..close(),
      Paint()
        ..color = color.withValues(alpha: color.a * opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    void musicNote() {
      path(
        Path()
          ..moveTo(11, 17)
          ..lineTo(11, 5)
          ..lineTo(20, 2),
      );
      canvas.drawOval(const Rect.fromLTWH(4, 15, 7, 5), ink);
    }

    void playlist({Color? badge, MelodyGlyph? mark}) {
      line(3, 6, 12, 6);
      line(3, 9, 12, 9);
      line(3, 12, 8, 12);
      path(
        Path()
          ..moveTo(15, 17)
          ..lineTo(15, 5)
          ..lineTo(21, 3),
      );
      canvas.drawOval(const Rect.fromLTWH(9, 15, 6, 5), ink);
      if (badge != null) {
        // A solid badge leaves the tiny symbol clear on either app theme.
        canvas.drawCircle(
          const Offset(5, 16),
          4,
          Paint()..color = badge.withValues(alpha: color.a),
        );
        final old = pen.color;
        pen
          ..color = Colors.white.withValues(alpha: color.a)
          ..strokeWidth = .85;
        if (mark == MelodyGlyph.recentlyAdded) {
          line(3.2, 16, 6.8, 16);
          line(5, 14.2, 5, 17.8);
        }
        if (mark == MelodyGlyph.recentlyPlayed) {
          line(5, 14, 5, 16);
          line(5, 16, 6.3, 16.7);
        }
        if (mark == MelodyGlyph.mostPlayed) {
          path(
            Path()
              ..moveTo(5, 13.8)
              ..lineTo(5.7, 15.2)
              ..lineTo(7.2, 15.5)
              ..lineTo(6.1, 16.6)
              ..lineTo(6.3, 18)
              ..lineTo(5, 17.3)
              ..lineTo(3.7, 18)
              ..lineTo(3.9, 16.6)
              ..lineTo(2.8, 15.5)
              ..lineTo(4.3, 15.2)
              ..close(),
          );
        }
        if (mark == MelodyGlyph.favoritePlaylist) {
          path(
            Path()
              ..moveTo(5, 17.6)
              ..cubicTo(1.6, 15.8, 3.5, 13.8, 5, 15)
              ..cubicTo(6.5, 13.8, 8.4, 15.8, 5, 17.6)
              ..close(),
          );
        }
        pen
          ..color = old
          ..strokeWidth = 1.8;
      }
    }

    switch (glyph) {
      case MelodyGlyph.play:
        triangle(7);
      case MelodyGlyph.next:
        triangle(4);
        line(18, 5, 18, 19);
      case MelodyGlyph.previous:
        canvas.translate(24, 0);
        canvas.scale(-1, 1);
        triangle(4);
        line(18, 5, 18, 19);
      case MelodyGlyph.fastForward:
        triangle(12.5, opacity: .28);
        triangle(3);
      case MelodyGlyph.rewind:
        canvas.translate(24, 0);
        canvas.scale(-1, 1);
        triangle(12.5, opacity: .28);
        triangle(3);
      case MelodyGlyph.pause:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6.2, 3, 3.6, 18),
            const Radius.circular(1.8),
          ),
          ink,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(14.2, 3, 3.6, 18),
            const Radius.circular(1.8),
          ),
          ink,
        );
      case MelodyGlyph.shuffle:
        path(
          Path()
            ..moveTo(3, 5)
            ..lineTo(6, 5)
            ..cubicTo(10, 5, 13, 19, 18, 19)
            ..lineTo(21, 19),
        );
        path(
          Path()
            ..moveTo(3, 19)
            ..lineTo(6, 19)
            ..cubicTo(8, 19, 9, 16, 10, 14),
        );
        path(
          Path()
            ..moveTo(13, 8)
            ..cubicTo(15, 5, 16, 5, 18, 5)
            ..lineTo(21, 5),
        );
        path(
          Path()
            ..moveTo(18, 2.5)
            ..lineTo(21, 5)
            ..lineTo(18, 7.5),
        );
        path(
          Path()
            ..moveTo(18, 16.5)
            ..lineTo(21, 19)
            ..lineTo(18, 21.5),
        );
      case MelodyGlyph.repeat || MelodyGlyph.repeatOne:
        path(
          Path()
            ..moveTo(12, 4)
            ..lineTo(8, 4)
            ..cubicTo(1, 4, 1, 14, 8, 14)
            ..lineTo(14, 14),
        );
        path(
          Path()
            ..moveTo(11, 11)
            ..lineTo(14, 14)
            ..lineTo(11, 17),
        );
        path(
          Path()
            ..moveTo(12, 20)
            ..lineTo(16, 20)
            ..cubicTo(23, 20, 23, 10, 16, 10)
            ..lineTo(15, 10),
        );
        path(
          Path()
            ..moveTo(15, 7)
            ..lineTo(12, 4)
            ..lineTo(15, 1),
        );
        if (glyph == MelodyGlyph.repeatOne) {
          pen.strokeWidth = 1;
          line(11, 8, 12, 7);
          line(12, 7, 12, 11);
        }
      case MelodyGlyph.heart || MelodyGlyph.heartFilled:
        final heart = Path()
          ..moveTo(12, 21)
          ..cubicTo(7, 17, 2, 13, 2, 7.5)
          ..cubicTo(2, 1.5, 9, 1, 12, 6)
          ..cubicTo(15, 1, 22, 1.5, 22, 7.5)
          ..cubicTo(22, 13, 17, 17, 12, 21)
          ..close();
        canvas.drawPath(heart, glyph == MelodyGlyph.heartFilled ? ink : pen);
      case MelodyGlyph.globe:
        circle(12, 12, 10);
        line(2, 12, 22, 12);
        path(
          Path()
            ..moveTo(12, 2)
            ..cubicTo(5, 7, 5, 17, 12, 22)
            ..cubicTo(19, 17, 19, 7, 12, 2),
        );
      case MelodyGlyph.download:
        line(12, 2, 12, 16);
        path(
          Path()
            ..moveTo(7, 11)
            ..lineTo(12, 16)
            ..lineTo(17, 11),
        );
        path(
          Path()
            ..moveTo(3, 16)
            ..lineTo(3, 22)
            ..lineTo(21, 22)
            ..lineTo(21, 16),
        );
      case MelodyGlyph.back:
        path(
          Path()
            ..moveTo(15, 5)
            ..lineTo(8, 12)
            ..lineTo(15, 19),
        );
      case MelodyGlyph.forward:
        path(
          Path()
            ..moveTo(9, 5)
            ..lineTo(16, 12)
            ..lineTo(9, 19),
        );
      case MelodyGlyph.more:
        dot(12, 5, 1.45);
        dot(12, 12, 1.45);
        dot(12, 19, 1.45);
      case MelodyGlyph.moreHorizontal:
        dot(5, 12, 1.45);
        dot(12, 12, 1.45);
        dot(19, 12, 1.45);
      case MelodyGlyph.search || MelodyGlyph.searchOff:
        circle(10, 10, 7);
        line(15.2, 15.2, 21, 21);
        if (glyph == MelodyGlyph.searchOff) {
          line(3, 3, 17, 17);
        }
      case MelodyGlyph.add:
        line(12, 3, 12, 21);
        line(3, 12, 21, 12);
      case MelodyGlyph.close:
        line(5, 5, 19, 19);
        line(19, 5, 5, 19);
      case MelodyGlyph.note:
        musicNote();
      case MelodyGlyph.audioFile:
        path(
          Path()
            ..moveTo(14, 2)
            ..lineTo(4, 2)
            ..lineTo(4, 22)
            ..lineTo(20, 22)
            ..lineTo(20, 8)
            ..lineTo(14, 2)
            ..lineTo(14, 8)
            ..lineTo(20, 8),
        );
        path(
          Path()
            ..moveTo(13, 17)
            ..lineTo(13, 11)
            ..lineTo(17, 10),
        );
        canvas.drawOval(const Rect.fromLTWH(8, 16, 5, 3.5), ink);
      case MelodyGlyph.library || MelodyGlyph.copy:
        path(
          Path()
            ..moveTo(7, 2)
            ..lineTo(21, 2)
            ..lineTo(21, 17)
            ..lineTo(18, 17),
        );
        path(
          Path()
            ..moveTo(4, 5)
            ..lineTo(18, 5)
            ..lineTo(18, 20)
            ..lineTo(15, 20),
        );
        box(1, 8, 14, 15);
      case MelodyGlyph.album:
        path(
          Path()
            ..moveTo(10, 21)
            ..cubicTo(-2, 17, 0, 2, 11, 2)
            ..cubicTo(18, 2, 21, 8, 19, 13),
        );
        circle(10, 10, 2.3);
        path(
          Path()
            ..moveTo(15, 18)
            ..lineTo(15, 10)
            ..lineTo(22, 8)
            ..lineTo(22, 17),
        );
        canvas.drawOval(const Rect.fromLTWH(10, 17, 5, 3.5), ink);
        canvas.drawOval(const Rect.fromLTWH(17, 16, 5, 3.5), ink);
      case MelodyGlyph.timer:
        circle(12, 13, 8.5);
        line(12, 1, 12, 4);
        line(9, 1, 15, 1);
        line(12, 7, 12, 13);
        line(18, 4, 20, 6);
      case MelodyGlyph.playlistAdd:
        line(2, 5, 11, 5);
        line(2, 8, 11, 8);
        line(2, 11, 8, 11);
        line(16, 6, 16, 21);
        line(9, 14, 23, 14);
      case MelodyGlyph.playlist:
        playlist();
      case MelodyGlyph.recentlyAdded:
        playlist(badge: const Color(0xFF36BFDF), mark: glyph);
      case MelodyGlyph.recentlyPlayed:
        playlist(badge: const Color(0xFFEE8A24), mark: glyph);
      case MelodyGlyph.mostPlayed:
        playlist(badge: const Color(0xFF60BA32), mark: glyph);
      case MelodyGlyph.favoritePlaylist:
        playlist(badge: const Color(0xFFE32A76), mark: glyph);
      case MelodyGlyph.settings:
        final gear = Path();
        for (var i = 0; i < 32; i++) {
          final angle = i * math.pi / 16 - math.pi / 2;
          final radius = (i % 4 == 1 || i % 4 == 2) ? 10.5 : 8.2;
          final p = Offset(
            12 + math.cos(angle) * radius,
            12 + math.sin(angle) * radius,
          );
          if (i == 0) {
            gear.moveTo(p.dx, p.dy);
          } else {
            gear.lineTo(p.dx, p.dy);
          }
        }
        gear.close();
        path(gear);
        circle(12, 12, 4.8);
      case MelodyGlyph.equalizer:
        for (final bar in [
          (3.0, 9.0, 5.0),
          (7.5, 5.0, 13.0),
          (12.0, 2.0, 19.0),
          (16.5, 6.5, 10.0),
          (21.0, 9.0, 5.0),
        ]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(bar.$1 - 1, bar.$2, 2, bar.$3),
              const Radius.circular(.7),
            ),
            ink,
          );
        }
      case MelodyGlyph.home:
        path(
          Path()
            ..moveTo(2, 11)
            ..lineTo(12, 2)
            ..lineTo(22, 11)
            ..moveTo(5, 9)
            ..lineTo(5, 22)
            ..lineTo(10, 22)
            ..lineTo(10, 15)
            ..lineTo(15, 15)
            ..lineTo(15, 22)
            ..lineTo(20, 22)
            ..lineTo(20, 9),
        );
      case MelodyGlyph.folder || MelodyGlyph.folderAdd:
        path(
          Path()
            ..moveTo(2, 6)
            ..lineTo(2, 21)
            ..lineTo(22, 21)
            ..lineTo(22, 7)
            ..lineTo(12, 7)
            ..lineTo(10, 3)
            ..lineTo(2, 3)
            ..close(),
        );
        if (glyph == MelodyGlyph.folderAdd) {
          line(12, 10, 12, 18);
          line(8, 14, 16, 14);
        }
      case MelodyGlyph.artists:
        circle(9, 7, 3.5);
        path(
          Path()
            ..moveTo(2, 22)
            ..lineTo(2, 18)
            ..cubicTo(2, 11, 16, 11, 16, 18)
            ..lineTo(16, 22),
        );
        path(
          Path()
            ..moveTo(17, 4)
            ..cubicTo(22, 4, 22, 11, 17, 11)
            ..moveTo(19, 14)
            ..cubicTo(23, 15, 23, 19, 23, 22),
        );
      case MelodyGlyph.genres || MelodyGlyph.grid:
        box(3, 3, 7, 7, 1);
        box(14, 3, 7, 7, 1);
        box(3, 14, 7, 7, 1);
        box(14, 14, 7, 7, 1);
      case MelodyGlyph.list:
        for (final y in [5.0, 12.0, 19.0]) {
          dot(3, y, 1);
          line(8, y, 22, y);
        }
      case MelodyGlyph.lyrics:
        box(2, 3, 20, 15, 2);
        path(
          Path()
            ..moveTo(6, 18)
            ..lineTo(6, 22)
            ..lineTo(11, 18),
        );
        line(6, 7, 18, 7);
        line(6, 11, 16, 11);
        line(6, 15, 12, 15);
      case MelodyGlyph.edit:
        path(
          Path()
            ..moveTo(3, 16)
            ..lineTo(16, 3)
            ..lineTo(21, 8)
            ..lineTo(8, 21)
            ..lineTo(3, 21)
            ..close(),
        );
        line(13, 6, 18, 11);
      case MelodyGlyph.info || MelodyGlyph.error:
        circle(12, 12, 10);
        if (glyph == MelodyGlyph.info) {
          dot(12, 7, 1);
          line(12, 11, 12, 17);
        } else {
          line(12, 6, 12, 13);
          dot(12, 17, 1);
        }
      case MelodyGlyph.remove:
        circle(12, 12, 9);
        line(6, 12, 18, 12);
      case MelodyGlyph.check:
        circle(12, 12, 9);
        path(
          Path()
            ..moveTo(7, 12)
            ..lineTo(10, 15)
            ..lineTo(17, 8),
        );
      case MelodyGlyph.radio || MelodyGlyph.radioOff:
        circle(12, 12, 9);
        if (glyph == MelodyGlyph.radio) {
          dot(12, 12, 4);
        }
      case MelodyGlyph.refresh:
        path(
          Path()
            ..moveTo(20, 7)
            ..cubicTo(12, -3, 0, 4, 3, 15)
            ..cubicTo(6, 24, 18, 24, 21, 15),
        );
        path(
          Path()
            ..moveTo(20, 2)
            ..lineTo(20, 8)
            ..lineTo(14, 8),
        );
      case MelodyGlyph.radar:
        circle(12, 12, 9);
        circle(12, 12, 5);
        line(12, 12, 20, 4);
        dot(8, 10, 1);
      case MelodyGlyph.sort:
        line(3, 5, 21, 5);
        line(3, 12, 15, 12);
        line(3, 19, 9, 19);
      case MelodyGlyph.up || MelodyGlyph.down:
        if (glyph == MelodyGlyph.down) {
          canvas.translate(24, 24);
          canvas.rotate(math.pi);
        }
        line(12, 3, 12, 21);
        path(
          Path()
            ..moveTo(5, 10)
            ..lineTo(12, 3)
            ..lineTo(19, 10),
        );
      case MelodyGlyph.headphones:
        path(
          Path()
            ..moveTo(3, 16)
            ..lineTo(3, 11)
            ..cubicTo(3, -1, 21, -1, 21, 11)
            ..lineTo(21, 16),
        );
        box(2, 12, 5, 9, 2);
        box(17, 12, 5, 9, 2);
      case MelodyGlyph.moon:
        path(
          Path()
            ..moveTo(18, 2)
            ..cubicTo(0, 0, -1, 23, 15, 22)
            ..cubicTo(19, 22, 22, 20, 23, 16)
            ..cubicTo(11, 21, 7, 7, 18, 2)
            ..close(),
        );
      case MelodyGlyph.volumeLow || MelodyGlyph.volumeHigh:
        path(
          Path()
            ..moveTo(3, 9)
            ..lineTo(7, 9)
            ..lineTo(12, 5)
            ..lineTo(12, 19)
            ..lineTo(7, 15)
            ..lineTo(3, 15)
            ..close(),
        );
        path(
          Path()
            ..moveTo(16, 8)
            ..cubicTo(19, 10, 19, 14, 16, 16),
        );
        if (glyph == MelodyGlyph.volumeHigh) {
          path(
            Path()
              ..moveTo(19, 4)
              ..cubicTo(25, 8, 25, 16, 19, 20),
          );
        }
      case MelodyGlyph.privacy:
        path(
          Path()
            ..moveTo(12, 2)
            ..lineTo(21, 6)
            ..lineTo(20, 15)
            ..cubicTo(19, 19, 15, 21, 12, 23)
            ..cubicTo(9, 21, 5, 19, 4, 15)
            ..lineTo(3, 6)
            ..close(),
        );
        path(
          Path()
            ..moveTo(8, 12)
            ..lineTo(11, 15)
            ..lineTo(17, 8),
        );
      case MelodyGlyph.mail:
        box(3, 5, 18, 14, 2);
        path(
          Path()
            ..moveTo(3, 6)
            ..lineTo(12, 13)
            ..lineTo(21, 6),
        );
      case MelodyGlyph.feedback:
        path(
          Path()
            ..moveTo(5, 3)
            ..lineTo(19, 3)
            ..quadraticBezierTo(22, 3, 22, 6)
            ..lineTo(22, 15)
            ..quadraticBezierTo(22, 18, 19, 18)
            ..lineTo(10, 18)
            ..lineTo(5, 22)
            ..lineTo(5, 18)
            ..quadraticBezierTo(2, 18, 2, 15)
            ..lineTo(2, 6)
            ..quadraticBezierTo(2, 3, 5, 3),
        );
        circle(7, 10.5, .65);
        circle(12, 10.5, .65);
        circle(17, 10.5, .65);
      case MelodyGlyph.external:
        path(
          Path()
            ..moveTo(12, 4)
            ..lineTo(3, 4)
            ..lineTo(3, 21)
            ..lineTo(20, 21)
            ..lineTo(20, 13),
        );
        path(
          Path()
            ..moveTo(14, 2)
            ..lineTo(22, 2)
            ..lineTo(22, 10)
            ..moveTo(22, 2)
            ..lineTo(11, 13),
        );
      case MelodyGlyph.share:
        line(6, 11, 17, 5);
        line(6, 13, 17, 19);
        circle(4, 12, 2.5);
        circle(19, 4, 2.5);
        circle(19, 20, 2.5);
      case MelodyGlyph.clean:
        line(15, 2, 10, 11);
        path(
          Path()
            ..moveTo(5, 10)
            ..lineTo(14, 14)
            ..lineTo(12, 22)
            ..lineTo(1, 17)
            ..close(),
        );
        line(5, 15, 3, 18);
        line(8, 16, 6, 20);
      case MelodyGlyph.bolt:
        path(
          Path()
            ..moveTo(14, 1)
            ..lineTo(3, 14)
            ..lineTo(11, 14)
            ..lineTo(9, 23)
            ..lineTo(21, 9)
            ..lineTo(13, 9)
            ..close(),
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(MelodyIconPainter oldDelegate) =>
      glyph != oldDelegate.glyph || color != oldDelegate.color;
}

// ignore: avoid_classes_with_only_static_members
abstract final class MelodyIcons {
  // ignore: constant_identifier_names
  static const add = MelodyGlyph.add;
  // ignore: constant_identifier_names
  static const album_outlined = MelodyGlyph.album;
  // ignore: constant_identifier_names
  static const audio_file_outlined = MelodyGlyph.audioFile;
  // ignore: constant_identifier_names
  static const auto_awesome_mosaic_outlined = MelodyGlyph.genres;
  // ignore: constant_identifier_names
  static const bar_chart_rounded = MelodyGlyph.mostPlayed;
  // ignore: constant_identifier_names
  static const bedtime_outlined = MelodyGlyph.moon;
  // ignore: constant_identifier_names
  static const check_circle_outline = MelodyGlyph.check;
  // ignore: constant_identifier_names
  static const chevron_left = MelodyGlyph.back;
  // ignore: constant_identifier_names
  static const chevron_right = MelodyGlyph.forward;
  // ignore: constant_identifier_names
  static const cleaning_services_outlined = MelodyGlyph.clean;
  // ignore: constant_identifier_names
  static const close = MelodyGlyph.close;
  // ignore: constant_identifier_names
  static const copy_all_outlined = MelodyGlyph.copy;
  // ignore: constant_identifier_names
  static const create_new_folder_outlined = MelodyGlyph.folderAdd;
  // ignore: constant_identifier_names
  static const edit_note = MelodyGlyph.edit;
  // ignore: constant_identifier_names
  static const edit_outlined = MelodyGlyph.edit;
  // ignore: constant_identifier_names
  static const equalizer = MelodyGlyph.equalizer;
  // ignore: constant_identifier_names
  static const error_outline = MelodyGlyph.error;
  // ignore: constant_identifier_names
  static const fast_forward = MelodyGlyph.fastForward;
  // ignore: constant_identifier_names
  static const fast_rewind = MelodyGlyph.rewind;
  // ignore: constant_identifier_names
  static const favorite = MelodyGlyph.heartFilled;
  // ignore: constant_identifier_names
  static const favorite_border = MelodyGlyph.heart;
  // ignore: constant_identifier_names
  static const favorite_outline = MelodyGlyph.heart;
  // ignore: constant_identifier_names
  static const favorite_playlist = MelodyGlyph.favoritePlaylist;
  // ignore: constant_identifier_names
  static const folder_outlined = MelodyGlyph.folder;
  // ignore: constant_identifier_names
  static const graphic_eq_rounded = MelodyGlyph.equalizer;
  // ignore: constant_identifier_names
  static const grid_view = MelodyGlyph.grid;
  // ignore: constant_identifier_names
  static const headphones_rounded = MelodyGlyph.headphones;
  // ignore: constant_identifier_names
  static const history = MelodyGlyph.recentlyPlayed;
  // ignore: constant_identifier_names
  static const history_rounded = MelodyGlyph.recentlyPlayed;
  // ignore: constant_identifier_names
  static const home_outlined = MelodyGlyph.home;
  // ignore: constant_identifier_names
  static const home_rounded = MelodyGlyph.home;
  // ignore: constant_identifier_names
  static const info_outline = MelodyGlyph.info;
  // ignore: constant_identifier_names
  static const library_music_outlined = MelodyGlyph.library;
  // ignore: constant_identifier_names
  static const library_music_rounded = MelodyGlyph.library;
  // ignore: constant_identifier_names
  static const lyrics_outlined = MelodyGlyph.lyrics;
  // ignore: constant_identifier_names
  static const more_horiz = MelodyGlyph.moreHorizontal;
  // ignore: constant_identifier_names
  static const more_vert = MelodyGlyph.more;
  // ignore: constant_identifier_names
  static const music_note_outlined = MelodyGlyph.note;
  // ignore: constant_identifier_names
  static const music_note_rounded = MelodyGlyph.note;
  // ignore: constant_identifier_names
  static const new_releases_outlined = MelodyGlyph.recentlyAdded;
  // ignore: constant_identifier_names
  static const north = MelodyGlyph.up;
  // ignore: constant_identifier_names
  static const offline_bolt_outlined = MelodyGlyph.bolt;
  // ignore: constant_identifier_names
  static const open_in_new = MelodyGlyph.external;
  // ignore: constant_identifier_names
  static const pause_rounded = MelodyGlyph.pause;
  // ignore: constant_identifier_names
  static const people_outline = MelodyGlyph.artists;
  // ignore: constant_identifier_names
  static const play_arrow = MelodyGlyph.play;
  // ignore: constant_identifier_names
  static const play_arrow_outlined = MelodyGlyph.play;
  // ignore: constant_identifier_names
  static const play_arrow_rounded = MelodyGlyph.play;
  // ignore: constant_identifier_names
  static const playlist_add = MelodyGlyph.playlistAdd;
  // ignore: constant_identifier_names
  static const playlist_play = MelodyGlyph.playlist;
  // ignore: constant_identifier_names
  static const playlist_play_rounded = MelodyGlyph.playlist;
  // ignore: constant_identifier_names
  static const playlist_remove = MelodyGlyph.remove;
  // ignore: constant_identifier_names
  static const privacy_tip_outlined = MelodyGlyph.privacy;
  // ignore: constant_identifier_names
  static const queue_music = MelodyGlyph.playlist;
  // ignore: constant_identifier_names
  static const queue_music_outlined = MelodyGlyph.playlist;
  // ignore: constant_identifier_names
  static const queue_music_rounded = MelodyGlyph.playlist;
  // ignore: constant_identifier_names
  static const radar = MelodyGlyph.radar;
  // ignore: constant_identifier_names
  static const radar_rounded = MelodyGlyph.radar;
  // ignore: constant_identifier_names
  static const radio_button_checked = MelodyGlyph.radio;
  // ignore: constant_identifier_names
  static const radio_button_off = MelodyGlyph.radioOff;
  // ignore: constant_identifier_names
  static const refresh_outlined = MelodyGlyph.refresh;
  // ignore: constant_identifier_names
  static const remove_circle_outline = MelodyGlyph.remove;
  // ignore: constant_identifier_names
  static const repeat = MelodyGlyph.repeat;
  // ignore: constant_identifier_names
  static const repeat_one = MelodyGlyph.repeatOne;
  // ignore: constant_identifier_names
  static const search = MelodyGlyph.search;
  // ignore: constant_identifier_names
  static const search_off = MelodyGlyph.searchOff;
  // ignore: constant_identifier_names
  static const search_rounded = MelodyGlyph.search;
  // ignore: constant_identifier_names
  static const settings_outlined = MelodyGlyph.settings;
  // ignore: constant_identifier_names
  static const shuffle = MelodyGlyph.shuffle;
  // ignore: constant_identifier_names
  static const skip_next_outlined = MelodyGlyph.next;
  // ignore: constant_identifier_names
  static const skip_previous_outlined = MelodyGlyph.previous;
  // ignore: constant_identifier_names
  static const sort = MelodyGlyph.sort;
  // ignore: constant_identifier_names
  static const south = MelodyGlyph.down;
  // ignore: constant_identifier_names
  static const timer_outlined = MelodyGlyph.timer;
  // ignore: constant_identifier_names
  static const tune = MelodyGlyph.settings;
  // ignore: constant_identifier_names
  static const tune_rounded = MelodyGlyph.settings;
  // ignore: constant_identifier_names
  static const view_list = MelodyGlyph.list;
  // ignore: constant_identifier_names
  static const volume_down_outlined = MelodyGlyph.volumeLow;
  // ignore: constant_identifier_names
  static const volume_up_outlined = MelodyGlyph.volumeHigh;
}
