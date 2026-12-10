import 'package:material_ui/material_ui.dart';

/// Each route paints its own background so transitions cannot reveal another
/// page's text through a transparent scaffold.
class MelodyScaffold extends StatelessWidget {
  const MelodyScaffold({
    super.key,
    this.appBar,
    this.body,
    this.bottomNavigationBar,
    this.background,
    this.extendBody = false,
  });

  final PreferredSizeWidget? appBar;
  final Widget? body, bottomNavigationBar, background;
  final bool extendBody;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final scaffold = Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: extendBody,
      appBar: appBar,
      body: body,
      bottomNavigationBar: bottomNavigationBar,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, .5, 1],
          colors: [
            Color.alphaBlend(
              colors.secondary.withValues(alpha: .08),
              colors.surfaceContainerHigh,
            ),
            colors.surface,
            Color.alphaBlend(
              colors.primary.withValues(alpha: .10),
              colors.surfaceContainerLow,
            ),
          ],
        ),
      ),
      child: background == null
          ? scaffold
          : Stack(fit: StackFit.expand, children: [background!, scaffold]),
    );
  }
}
