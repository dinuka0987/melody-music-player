import 'melody_icons.dart';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../features/library/domain/song.dart';
import 'common.dart';
import 'music_motion.dart';

class MelodyWordmark extends StatelessWidget {
  const MelodyWordmark({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        'M',
        style: TextStyle(
          fontSize: 17,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      const MelodyIcon(
        MelodyIcons.music_note_outlined,
        size: 23,
        color: MelodyColors.pink,
      ),
      Text(
        'lody',
        style: TextStyle(
          fontSize: 17,
          letterSpacing: 1,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    ],
  );
}

/// A record sleeve uses real embedded artwork; the label remains useful for
/// songs with no cover. No remote artwork or sample library is required.
HeroFlightShuttleBuilder recordArtworkFlight(Song? song) =>
    (context, animation, direction, from, to) => FittedBox(
      fit: BoxFit.contain,
      child: RecordArtwork(song: song, size: 240, centerLabel: true),
    );

class RecordArtwork extends StatelessWidget {
  final Song? song;
  final double size;
  final bool centerLabel;
  const RecordArtwork({
    super.key,
    this.song,
    this.size = 48,
    this.centerLabel = false,
  });
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * .065),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xFF0D121A),
      border: Border.all(color: const Color(0xFF44515E), width: .7),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .25),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Artwork(song: song, size: size * .87, radius: size),
        if (centerLabel || song?.artworkPath == null)
          Container(
            width: size * .21,
            height: size * .21,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: MelodyColors.pink,
            ),
            child: Center(
              child: Container(
                width: size * .075,
                height: size * .075,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF10151E),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class MusicCategoryBar extends StatefulWidget {
  final List<String> categories;
  final String selected;
  final ValueChanged<String> onSelected;
  const MusicCategoryBar({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelected,
  });
  @override
  State<MusicCategoryBar> createState() => _MusicCategoryBarState();
}

class _MusicCategoryBarState extends State<MusicCategoryBar>
    with TickerProviderStateMixin {
  TabController? controller;
  Duration? duration;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = MusicMotion.durationOf(context);
    if (controller == null || next != duration) {
      createController(next);
    }
  }

  void createController(Duration next) {
    controller?.dispose();
    duration = next;
    controller = TabController(
      length: widget.categories.length,
      initialIndex: widget.categories
          .indexOf(widget.selected)
          .clamp(0, widget.categories.length - 1),
      vsync: this,
      animationDuration: next,
    );
  }

  @override
  void didUpdateWidget(MusicCategoryBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.categories.length != widget.categories.length) {
      createController(MusicMotion.durationOf(context));
    }
    final selected = widget.categories.indexOf(widget.selected);
    if (selected >= 0 && controller!.index != selected) {
      controller!.animateTo(
        selected,
        duration: duration,
        curve: MusicMotion.curve,
      );
    }
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: MelodyColors.pink,
    child: SizedBox(
      height: 49,
      child: TabBar(
        controller: controller,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        labelPadding: const EdgeInsets.symmetric(horizontal: 13),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withValues(alpha: .65),
        labelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        indicatorColor: MelodyColors.cyan,
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorWeight: 3,
        dividerColor: Colors.transparent,
        onTap: (index) => widget.onSelected(widget.categories[index]),
        tabs: [for (final category in widget.categories) Tab(text: category)],
      ),
    ),
  );
}

class AlphabetHeading extends StatelessWidget {
  final String letter;
  const AlphabetHeading(this.letter, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: Theme.of(context).colorScheme.surfaceContainerHigh
        .withValues(alpha: .5),
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
    child: Text(
      letter,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
    ),
  );
}

/// The reference genre tile uses an angled image, a dark right panel and
/// centered type. Artwork remains the same shared element in its detail header.
HeroFlightShuttleBuilder genreArtworkFlight(Song? song) =>
    (context, animation, direction, from, to) => AnimatedBuilder(
      animation: animation,
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: Artwork(song: song, size: 512, radius: 0),
      ),
      builder: (_, child) => ClipPath(
        clipper: _GenreArtworkClipper(expansion: animation.value),
        child: child,
      ),
    );

class GenreSelectionCard extends StatelessWidget {
  final String title, heroTag;
  final List<Song> songs;
  final VoidCallback onTap;
  const GenreSelectionCard({
    super.key,
    required this.title,
    required this.songs,
    required this.heroTag,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$title, ${songs.length} tracks',
    child: Material(
      color: MelodyColors.panel,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 112 + (MediaQuery.textScalerOf(context).scale(35) - 35),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Hero(
                tag: heroTag,
                flightShuttleBuilder: genreArtworkFlight(songs.firstOrNull),
                curve: MusicMotion.curve,
                reverseCurve: MusicMotion.curve,
                createRectTween: collectionArtworkTween,
                child: ClipPath(
                  clipper: const _GenreArtworkClipper(),
                  child: LayoutBuilder(
                    builder: (_, constraints) => Artwork(
                      song: songs.firstOrNull,
                      size: constraints.maxWidth,
                      radius: 0,
                    ),
                  ),
                ),
              ),
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0x1019232D), Color(0x8819232D)],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(.45, .15),
                child: FractionallySizedBox(
                  widthFactor: .66,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const MelodyIcon(
                              MelodyGlyph.library,
                              color: Colors.white70,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${songs.length} Tracks',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _GenreArtworkClipper extends CustomClipper<Path> {
  final double expansion;
  const _GenreArtworkClipper({this.expansion = 0});
  @override
  Path getClip(Size size) => Path()
    ..lineTo(size.width * (.66 + .34 * expansion), 0)
    ..lineTo(size.width * (.47 + .53 * expansion), size.height)
    ..lineTo(0, size.height)
    ..close();
  @override
  bool shouldReclip(_GenreArtworkClipper old) => old.expansion != expansion;
}

class CollectionBanner extends StatelessWidget {
  final String title, subtitle;
  final Song? song;
  final VoidCallback? onPlay;
  final Widget? artwork;
  final String? heroTag;
  const CollectionBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.song,
    this.onPlay,
    this.artwork,
    this.heroTag,
  });
  Widget background(BuildContext context) => artwork != null
      ? Opacity(
          opacity: .5,
          child: FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: artwork,
          ),
        )
      : Artwork(song: song, size: MediaQuery.sizeOf(context).width, radius: 0);
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 205 + (MediaQuery.textScalerOf(context).scale(70) - 70),
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (heroTag != null)
          Hero(
            tag: heroTag!,
            flightShuttleBuilder: heroTag!.startsWith('collection-Genres-')
                ? genreArtworkFlight(song)
                : null,
            curve: MusicMotion.curve,
            reverseCurve: MusicMotion.curve,
            createRectTween: collectionArtworkTween,
            child: background(context),
          )
        else
          background(context),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                MelodyColors.ink.withValues(alpha: .35),
                MelodyColors.panel,
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const MelodyIcon(
                    MelodyIcons.library_music_outlined,
                    size: 14,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      subtitle,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    tooltip: 'Play collection',
                    onPressed: onPlay,
                    style: IconButton.styleFrom(
                      backgroundColor: MelodyColors.pink,
                      foregroundColor: Colors.white,
                      fixedSize: const Size(54, 54),
                    ),
                    icon: const MelodyIcon(
                      MelodyIcons.play_arrow_outlined,
                      size: 35,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Painter shared by the player seek ring and the effects dials.
class MusicArcPainter extends CustomPainter {
  final double progress;
  final Color color, track;
  final double stroke;
  const MusicArcPainter({
    required this.progress,
    required this.color,
    required this.track,
    this.stroke = 4,
  });
  static const start = math.pi;
  static const sweep = -math.pi;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      stroke * 2,
      stroke * 2,
      size.width - stroke * 4,
      size.height - stroke * 4,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, start, sweep, false, paint..color = track);
    canvas.drawArc(rect, start, sweep * progress, false, paint..color = color);
    final angle = start + sweep * progress;
    final center =
        rect.center + Offset(math.cos(angle), math.sin(angle)) * rect.width / 2;
    canvas.drawCircle(center, stroke * 1.6, Paint()..color = color);
  }

  @override
  bool shouldRepaint(MusicArcPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      color != oldDelegate.color ||
      track != oldDelegate.track;
}
