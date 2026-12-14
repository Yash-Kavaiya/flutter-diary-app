import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'design/diary_colors.dart';
import 'design/tokens.dart';

/// The app's design system: a warm "ink on paper" take on Material 3.
///
/// Colour roles come from one terracotta seed, so every surface, container
/// and accent is a tone of the same family in light and dark mode. Headlines
/// are set in Fraunces (a soft serif that feels like a printed journal); the
/// rest of the interface uses Google Sans.
class AppTheme {
  const AppTheme._();

  static const seed = Color(0xFFB85C38);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final base = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    // Lift the light background a touch towards warm paper.
    final scheme = isDark
        ? base
        : base.copyWith(
            surface: const Color(0xFFFFF9F5),
            surfaceContainerLowest: const Color(0xFFFFFFFF),
          );
    final text = _textTheme(scheme);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: Fonts.text,
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      splashFactory: InkSparkle.splashFactory,
      extensions: [isDark ? DiaryColors.dark : DiaryColors.light],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.card),
        clipBehavior: Clip.antiAlias,
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        labelStyle: text.labelLarge,
        selectedColor: scheme.secondaryContainer,
        showCheckmark: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: text.labelLarge),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 3,
        highlightElevation: 6,
        extendedTextStyle: text.labelLarge?.copyWith(fontSize: 16),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        border: InputBorder.none,
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        titleTextStyle: text.titleMedium?.copyWith(color: scheme.onSurface),
        subtitleTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.6),
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xxl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(Radii.xxl)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: Radii.tile),
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.primaryContainer,
        thumbColor: scheme.primary,
      ),
      switchTheme: SwitchThemeData(
        thumbIcon: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const Icon(Icons.check, size: 16)
              : null,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: const BorderRadius.all(Radius.circular(Radii.sm)),
        ),
        textStyle: text.labelMedium?.copyWith(color: scheme.onInverseSurface),
      ),
    );
  }

  /// Material 3 type scale. Display, headline and title-large roles use the
  /// serif; everything else the sans. Weights stay light, as in M3.
  static TextTheme _textTheme(ColorScheme scheme) {
    TextStyle serif(double size, double height, {FontWeight? weight}) =>
        TextStyle(
          fontFamily: Fonts.display,
          fontSize: size,
          height: height / size,
          fontWeight: weight ?? FontWeight.w400,
          letterSpacing: 0,
          color: scheme.onSurface,
        );
    TextStyle sans(
      double size,
      double height,
      double tracking, {
      FontWeight weight = FontWeight.w400,
    }) => TextStyle(
      fontFamily: Fonts.text,
      fontSize: size,
      height: height / size,
      letterSpacing: tracking,
      fontWeight: weight,
      color: scheme.onSurface,
    );

    return TextTheme(
      displayLarge: serif(57, 64),
      displayMedium: serif(45, 52),
      displaySmall: serif(36, 44),
      headlineLarge: serif(32, 40, weight: FontWeight.w500),
      headlineMedium: serif(28, 36, weight: FontWeight.w500),
      headlineSmall: serif(24, 32, weight: FontWeight.w500),
      titleLarge: serif(22, 28, weight: FontWeight.w500),
      titleMedium: sans(16, 24, 0.15, weight: FontWeight.w500),
      titleSmall: sans(14, 20, 0.1, weight: FontWeight.w500),
      bodyLarge: sans(16, 24, 0.2),
      bodyMedium: sans(14, 20, 0.2),
      bodySmall: sans(12, 16, 0.3),
      labelLarge: sans(14, 20, 0.1, weight: FontWeight.w500),
      labelMedium: sans(12, 16, 0.4, weight: FontWeight.w500),
      labelSmall: sans(11, 16, 0.5, weight: FontWeight.w500),
    );
  }
}

/// Extra text styles used across screens.
extension DiaryText on TextTheme {
  /// Title of an entry in lists.
  TextStyle get entryTitle => titleLarge!.copyWith(fontSize: 19, height: 1.3);

  /// Body of an entry while writing: roomy line height for long reading.
  TextStyle get entryBody => bodyLarge!.copyWith(fontSize: 17, height: 1.65);

  /// Spaced-out overline ("SUNDAY, 14 DECEMBER").
  TextStyle get overline => labelMedium!.copyWith(letterSpacing: 1.4);
}
