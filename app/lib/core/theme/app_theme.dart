import 'package:flutter/material.dart';

abstract final class AppColors {
  static const mint = Color(0xFF72E6BE);
  static const Color primary = Color(0xFF006D58);
  static const Color primaryDeep = Color(0xFF063835);
  static const Color sea = Color(0xFF004647);
  static const Color foam = Color(0xFFE2F7F1);
  static const Color onHero = Color(0xFFF4FFFA);
  static const Color heroMuted = Color(0xFFB8DCD2);

  static const Color tertiary = Color(0xFF005357);

  // Light surfaces
  static const Color surfaceLight = Color(0xFFF4F8F6);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color outlineLight = Color(0xFFDDE9E4);
  static const Color textPrimaryLight = Color(0xFF0E2628);
  static const Color textSecondaryLight = Color(0xFF516863);

  // Dark surfaces
  static const Color surfaceDark = Color(0xFF081A1C);
  static const Color cardDark = Color(0xFF11292A);
  static const Color outlineDark = Color(0xFF254142);

  // Semantic tokens (high contrast foreground/background pairs)
  static const Color success = Color(0xFF005357);
  static const Color successContainer = Color(0xFFDAF6E7);
  static const Color warning = Color(0xFF864508);
  static const Color warningContainer = Color(0xFFFFF0D8);
  static const Color danger = Color(0xFFA62F32);
  static const Color dangerContainer = Color(0xFFFFE6E2);

  static const Color infoContainer = Color(0xFFD8F3E9);

  // Gradients
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDeep, Color(0xFF06524A), primary],
  );

  static const LinearGradient darkHeroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF123838), Color(0xFF104741), Color(0xFF095C4F)],
  );
}

abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final card = dark ? AppColors.cardDark : AppColors.cardLight;
    final canvas = dark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final line = dark ? AppColors.outlineDark : AppColors.outlineLight;
    final ink = dark ? const Color(0xFFEEF9F5) : AppColors.textPrimaryLight;
    final muted = dark ? const Color(0xFFADC6C0) : AppColors.textSecondaryLight;
    final accent = dark ? AppColors.mint : AppColors.primary;
    final tint = dark ? const Color(0xFF17463F) : AppColors.infoContainer;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      primary: accent,
      onPrimary: dark ? AppColors.primaryDeep : Colors.white,
      primaryContainer: tint,
      onPrimaryContainer: accent,
      secondary: dark ? AppColors.mint : AppColors.tertiary,
      secondaryContainer: tint,
      onSecondaryContainer: accent,
      surface: card,
      surfaceContainerLowest: card,
      surfaceContainer: dark
          ? const Color(0xFF193332)
          : const Color(0xFFEAF2EF),
      surfaceContainerHigh: dark
          ? const Color(0xFF213E3C)
          : const Color(0xFFE4EFEA),
      surfaceContainerHighest: dark
          ? const Color(0xFF294643)
          : const Color(0xFFE3EEE9),
      tertiary: dark ? const Color(0xFF94DAD6) : AppColors.sea,
      tertiaryContainer: dark
          ? const Color(0xFF143B40)
          : const Color(0xFFD9EFEE),
      onTertiaryContainer: dark ? const Color(0xFFADE8E3) : AppColors.sea,
      error: dark ? const Color(0xFFFFB4AF) : AppColors.danger,
      errorContainer: dark
          ? const Color(0xFF512929)
          : AppColors.dangerContainer,
      onErrorContainer: dark ? const Color(0xFFFFC8C4) : AppColors.danger,

      surfaceContainerLow: canvas,
      onSurface: ink,
      onSurfaceVariant: muted,
      outlineVariant: line,
    );
    const family = 'Plus Jakarta Sans';
    final base = ThemeData(colorScheme: scheme, fontFamily: family);
    final type = base.textTheme;
    TextStyle heading(double size) => TextStyle(
      fontFamily: family,
      color: ink,
      fontSize: size,
      height: 1.23,
      letterSpacing: -size * .035,
      fontWeight: FontWeight.w700,
    );
    RoundedRectangleBorder shape(double radius) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );
    const action = TextStyle(
      fontFamily: family,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    );
    return base.copyWith(
      scaffoldBackgroundColor: canvas,
      textTheme: type.copyWith(
        headlineMedium: heading(30),
        headlineSmall: heading(26),
        titleLarge: heading(22),
        titleMedium: heading(17),
        titleSmall: heading(
          14,
        ).copyWith(letterSpacing: -.2, fontWeight: FontWeight.w700),
        bodyMedium: type.bodyMedium?.copyWith(height: 1.45, letterSpacing: 0),
        bodySmall: type.bodySmall?.copyWith(height: 1.45, letterSpacing: 0),
        labelLarge: action.copyWith(color: ink, letterSpacing: -.15),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: heading(22),
        titleSpacing: 18,
        toolbarHeight: 70,
        actionsIconTheme: IconThemeData(color: accent),
      ),
      cardTheme: CardThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape(22),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: accent,
        subtitleTextStyle: type.bodySmall?.copyWith(color: muted, height: 1.4),
        titleTextStyle: heading(
          14,
        ).copyWith(letterSpacing: -.15, fontWeight: FontWeight.w700),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
        shape: shape(18),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: accent,
        textColor: scheme.onPrimary,
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.transparent : muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? accent
              : scheme.surfaceContainerHighest,
        ),
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.onPrimary : muted,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: card,
        selectedColor: tint,
        showCheckmark: true,
        checkmarkColor: accent,
        shape: const StadiumBorder(),
        side: BorderSide.none,
        labelStyle: action.copyWith(fontSize: 13, color: ink),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: shape(17),
          textStyle: action,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: shape(16),
          textStyle: action,
          side: BorderSide(color: accent.withValues(alpha: .38)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: action),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: shape(14),
          selectedBackgroundColor: tint,
          selectedForegroundColor: accent,
          side: BorderSide(color: line),
          textStyle: action.copyWith(fontSize: 13),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: scheme.onPrimary,
        elevation: 3,
        shape: const StadiumBorder(),
        extendedTextStyle: action,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: card,
        prefixIconColor: muted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: field(line),
        enabledBorder: field(line),
        focusedBorder: field(accent, 1.8),
        errorBorder: field(scheme.error),
        errorMaxLines: 3,
      ),
      dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape(16),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: heading(20),
        shape: shape(26),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: tint,
        borderRadius: BorderRadius.circular(12),
        linearMinHeight: 8,
      ),
    );
  }
}
