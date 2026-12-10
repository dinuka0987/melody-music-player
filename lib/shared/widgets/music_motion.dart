import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

abstract final class MusicMotion {
  static const duration = Duration(milliseconds: 420);
  static const reverseDuration = Duration(milliseconds: 300);
  static const curve = Curves.easeOutCubic;
  static Duration durationOf(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// A straight shared-element flight follows the same timing as its page reveal.
RectTween collectionArtworkTween(Rect? begin, Rect? end) =>
    RectTween(begin: begin, end: end);

/// Full-width, interruptible panel slides. Each visited page keeps its state;
/// only visible pages paint, receive input or run tickers.
class MusicTabView extends StatefulWidget {
  final int index;
  final List<Widget> children;
  final ValueChanged<int>? onSwipe;
  const MusicTabView({
    super.key,
    required this.index,
    required this.children,
    this.onSwipe,
  });
  @override
  State<MusicTabView> createState() => _MusicTabViewState();
}

class _MusicTabViewState extends State<MusicTabView> {
  late final controller = PageController(initialPage: widget.index);
  bool userScrolling = false;
  @override
  void didUpdateWidget(MusicTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index && controller.hasClients) {
      FocusScope.of(context).unfocus();
      userScrolling = false;
      if (MediaQuery.disableAnimationsOf(context)) {
        controller.jumpToPage(widget.index);
      } else {
        controller.animateToPage(
          widget.index,
          duration: MusicMotion.duration,
          curve: MusicMotion.curve,
        );
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && controller.hasClients) {
          controller.jumpToPage(widget.index);
        }
      });
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.depth != 0) {
            return false;
          }
          if (notification is ScrollStartNotification &&
              notification.dragDetails != null) {
            userScrolling = true;
          }
          if (notification is ScrollEndNotification && userScrolling) {
            userScrolling = false;
            final selected = (controller.page ?? widget.index.toDouble())
                .round()
                .clamp(0, widget.children.length - 1);
            if (selected != widget.index) {
              widget.onSwipe?.call(selected);
            }
          }
          return false;
        },
        child: PageView.builder(
          controller: controller,
          physics: widget.onSwipe == null
              ? const NeverScrollableScrollPhysics()
              : const PageScrollPhysics(),
          itemCount: widget.children.length,
          itemBuilder: (context, index) => _KeepMusicPage(
            key: ValueKey(index),
            child: AnimatedBuilder(
              animation: controller,
              child: widget.children[index],
              builder: (context, child) {
                final page =
                    controller.hasClients &&
                        controller.position.hasContentDimensions
                    ? controller.page ?? widget.index.toDouble()
                    : widget.index.toDouble();
                final visible = (page - index).abs() < .9999;
                return Offstage(
                  offstage: !visible,
                  child: TickerMode(
                    enabled: visible,
                    child: IgnorePointer(
                      ignoring: index != widget.index,
                      child: ExcludeSemantics(
                        excluding: index != widget.index,
                        child: child!,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
}

class _KeepMusicPage extends StatefulWidget {
  final Widget child;
  const _KeepMusicPage({super.key, required this.child});
  @override
  State<_KeepMusicPage> createState() => _KeepMusicPageState();
}

class _KeepMusicPageState extends State<_KeepMusicPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Expands the selected collection in place instead of sliding a new screen
/// across it. The Navigator keeps the source list alive for the reverse flight.
class MusicCollectionRoute extends PageRouteBuilder<void> {
  final Rect origin;
  final bool reducedMotion;
  MusicCollectionRoute({
    required Widget page,
    required this.origin,
    required this.reducedMotion,
  }) : super(
         transitionDuration: reducedMotion
             ? Duration.zero
             : const Duration(milliseconds: 560),
         reverseTransitionDuration: reducedMotion
             ? Duration.zero
             : const Duration(milliseconds: 420),
         pageBuilder: (_, animation, secondaryAnimation) => page,
       );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reducedMotion) return child;
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final progress = MusicMotion.curve.transform(animation.value);
        final viewport = Offset.zero & MediaQuery.sizeOf(context);
        final start = origin.intersect(viewport);
        final bounds = Rect.lerp(start, viewport, progress)!;
        return ClipRRect(
          clipper: _CollectionRevealClipper(
            RRect.fromRectAndRadius(
              bounds,
              Radius.circular(5 * (1 - progress)),
            ),
          ),
          child: child,
        );
      },
    );
  }
}

class _CollectionRevealClipper extends CustomClipper<RRect> {
  final RRect bounds;
  const _CollectionRevealClipper(this.bounds);
  @override
  RRect getClip(Size size) => bounds;
  @override
  bool shouldReclip(_CollectionRevealClipper old) => old.bounds != bounds;
}

class MusicPageRoute extends PageRouteBuilder<void> {
  final bool reducedMotion, fromBottom;
  bool dragging = false;
  double dragDistance = 0;
  NavigatorState? gestureNavigator;
  AnimationStatusListener? gestureStatusListener;
  MusicPageRoute({
    required Widget page,
    required this.reducedMotion,
    this.fromBottom = false,
  }) : super(
         transitionDuration: reducedMotion
             ? Duration.zero
             : MusicMotion.duration,
         reverseTransitionDuration: reducedMotion
             ? Duration.zero
             : MusicMotion.reverseDuration,
         pageBuilder: (context, animation, secondaryAnimation) => page,
       );

  bool startCollapse() {
    if (!fromBottom ||
        !isCurrent ||
        isFirst ||
        dragging ||
        controller!.isAnimating) {
      return false;
    }
    dragging = true;
    dragDistance = 0;
    gestureNavigator = navigator;
    gestureNavigator!.didStartUserGesture();
    return true;
  }

  void updateCollapse(double delta, double height) {
    if (!dragging) {
      return;
    }
    dragDistance = (dragDistance + delta / height).clamp(0.0, 1.0);
    if (!reducedMotion) {
      controller!.value = (controller!.value - delta / height).clamp(0.0, 1.0);
    }
  }

  void endCollapse({double velocity = 0, bool cancelled = false}) {
    if (!dragging) {
      return;
    }
    final progress = reducedMotion ? dragDistance : 1 - controller!.value;
    final close =
        !cancelled &&
        (velocity > 700 && progress > .02 || progress > .2 && velocity >= -700);
    final finish = !isCurrent ? !isActive : close;
    final animationController = controller!;
    if (finish) {
      if (isCurrent) {
        navigator!.pop();
      }
      if (animationController.isAnimating) {
        animationController.animateBack(
          0,
          duration: reducedMotion ? Duration.zero : MusicMotion.reverseDuration,
          curve: MusicMotion.curve,
        );
      }
    } else {
      animationController.animateTo(
        1,
        duration: reducedMotion
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: MusicMotion.curve,
      );
    }
    if (animationController.isAnimating) {
      gestureStatusListener = (status) {
        if (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed) {
          animationController.removeStatusListener(gestureStatusListener!);
          gestureStatusListener = null;
          finishGesture();
        }
      };
      animationController.addStatusListener(gestureStatusListener!);
    } else {
      finishGesture();
    }
  }

  void finishGesture() {
    if (!dragging) {
      return;
    }
    dragging = false;
    gestureNavigator?.didStopUserGesture();
    gestureNavigator = null;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reducedMotion) {
      return child;
    }
    final progress = dragging
        ? animation
        : animation.drive(CurveTween(curve: MusicMotion.curve));
    return SlideTransition(
      position: Tween<Offset>(
        begin: fromBottom ? const Offset(0, 1) : const Offset(1, 0),
        end: Offset.zero,
      ).animate(progress),
      child: child,
    );
  }

  @override
  void dispose() {
    if (gestureStatusListener != null) {
      controller?.removeStatusListener(gestureStatusListener!);
    }
    finishGesture();
    super.dispose();
  }
}

/// Only the player header and the non-seeking upper artwork use this region.
/// The route animation follows the finger, then closes or returns to its origin.
class PlayerCollapseRegion extends StatefulWidget {
  final Widget child;
  const PlayerCollapseRegion({super.key, required this.child});
  @override
  State<PlayerCollapseRegion> createState() => _PlayerCollapseRegionState();
}

class _PlayerCollapseRegionState extends State<PlayerCollapseRegion> {
  bool accepted = false;
  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route is! MusicPageRoute || !route.fromBottom) {
      return widget.child;
    }
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      dragStartBehavior: DragStartBehavior.down,
      onVerticalDragStart: (_) => accepted = route.startCollapse(),
      onVerticalDragUpdate: (event) {
        if (accepted) {
          route.updateCollapse(
            event.delta.dy,
            MediaQuery.sizeOf(context).height,
          );
        }
      },
      onVerticalDragEnd: (event) {
        if (accepted) {
          accepted = false;
          route.endCollapse(velocity: event.primaryVelocity ?? 0);
        }
      },
      onVerticalDragCancel: () {
        if (accepted) {
          accepted = false;
          route.endCollapse(cancelled: true);
        }
      },
      child: widget.child,
    );
  }
}
