import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// A bounded, blurred cover image supplies the glass-like color wash. The
/// player's existing gradient remains visible if artwork is missing/unreadable.
class PlayerArtworkBackground extends StatelessWidget {
  const PlayerArtworkBackground({
    super.key,
    this.artworkPath,
    this.compact = false,
  });

  final String? artworkPath;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final surface = compact ? colors.surfaceContainerLow : colors.surface;
    final path = artworkPath;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ClipRect(
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 600),
            switchInCurve: Curves.easeInOut,
            switchOutCurve: Curves.easeInOut,
            child: path == null || path.isEmpty
                ? const SizedBox.expand(key: ValueKey('no-player-artwork'))
                : RepaintBoundary(
                    key: ValueKey(path),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Transform.scale(
                          scale: 1.15,
                          child: ImageFiltered(
                            imageFilter: ui.ImageFilter.blur(
                              sigmaX: compact ? 18 : 28,
                              sigmaY: compact ? 18 : 28,
                              tileMode: TileMode.clamp,
                            ),
                            child: Image.file(
                              File(path),
                              fit: BoxFit.cover,
                              cacheWidth: 384,
                              excludeFromSemantics: true,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.expand(),
                            ),
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: compact
                                  ? Alignment.centerLeft
                                  : Alignment.topCenter,
                              end: compact
                                  ? Alignment.centerRight
                                  : Alignment.bottomCenter,
                              colors: [
                                surface.withValues(alpha: dark ? .60 : .78),
                                surface.withValues(alpha: dark ? .64 : .82),
                                surface.withValues(
                                  alpha: compact
                                      ? (dark ? .74 : .88)
                                      : (dark ? .88 : .94),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
