import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/melody_icons.dart';

abstract final class MelodyColors {
  static const ink = Color(0xFF1D1F2E);
  static const background = Color(0xFF202B36);
  static const panel = Color(0xFF19232D);
  static const raised = Color(0xFF344251);
  static const pink = Color(0xFFE32A76);
  static const cyan = Color(0xFF67D5FE);
  static const muted = Color(0xFFA9B5C1);
}

ThemeData melodyTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: MelodyColors.pink,
    brightness: brightness,
    primary: MelodyColors.pink,
    onPrimary: Colors.white,
    secondary: dark ? MelodyColors.cyan : const Color(0xFF007CA5),
    surface: dark ? MelodyColors.background : const Color(0xFFF0F9FC),
    onSurface: dark ? const Color(0xFFF4F6FA) : MelodyColors.ink,
    onSurfaceVariant: dark ? MelodyColors.muted : const Color(0xFF576774),
    surfaceContainerLow: dark ? MelodyColors.panel : const Color(0xFFE5F0F5),
    surfaceContainerHigh: dark ? MelodyColors.raised : const Color(0xFFDCEAF0),
    outline: dark ? const Color(0xFF485665) : const Color(0xFFA2B4BF),
    outlineVariant: dark ? const Color(0xFF303D49) : const Color(0xFFD3E2E9),
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Poppins',
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
  );
  return base.copyWith(
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const MelodyIcon(MelodyGlyph.back),
      closeButtonIconBuilder: (_) => const MelodyIcon(MelodyGlyph.close),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.scrolledUnder)
            ? scheme.surface.withValues(alpha: .96)
            : Colors.transparent,
      ),
      scrolledUnderElevation: 0,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 23,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: .6,
      space: 1,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 65,
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primary.withValues(alpha: .16),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? scheme.secondary
              : scheme.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 23,
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHigh,
      hintStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: BorderSide.none,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.transparent,
      selectedColor: scheme.primary.withValues(alpha: .18),
      side: BorderSide(color: scheme.secondary.withValues(alpha: .5)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      labelStyle: TextStyle(
        fontFamily: 'Poppins',
        color: scheme.secondary,
        fontSize: 12,
      ),
      iconTheme: IconThemeData(color: scheme.secondary, size: 18),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.secondary,
        side: BorderSide(color: scheme.secondary.withValues(alpha: .6)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 3,
      activeTrackColor: scheme.primary,
      inactiveTrackColor: scheme.outlineVariant,
      thumbColor: scheme.onSurface,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
    ),
    textTheme: base.textTheme.copyWith(
      headlineLarge: base.textTheme.headlineLarge?.copyWith(
        fontSize: 30,
        fontWeight: FontWeight.w600,
        letterSpacing: -.8,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: base.textTheme.titleSmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 12),
      bodySmall: base.textTheme.bodySmall?.copyWith(
        fontSize: 10,
        color: scheme.onSurfaceVariant,
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}
