import 'package:flutter/material.dart';

import '../design/damascus_colors.dart';

/// Legacy palette names kept so existing widgets keep compiling; new code
/// should use [Dm].
class DaleelPalette {
  static const teal = Color(0xFF155C55);
  static const deepTeal = Color(0xFF103F3B);
  static const ivory = Color(0xFFF7F1E6);
  static const gold = Color(0xFFC29A55);
  static const pomegranate = Color(0xFF9E3F48);
  static const olive = Color(0xFF64734D);
  static const sandstone = Color(0xFFD8C5A6);
  static const ink = Color(0xFF262C2A);
}

class DaleelTheme {
  static const String bodyFont = 'Cairo';
  static const String displayFont = 'ReemKufi';

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: Dm.teal,
      brightness: Brightness.light,
      primary: Dm.teal,
      onPrimary: Colors.white,
      secondary: Dm.goldDeep,
      tertiary: Dm.copper,
      surface: Dm.ivory,
    );
    return _build(scheme, Brightness.light);
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: Dm.teal,
      brightness: Brightness.dark,
      primary: Dm.gold,
      onPrimary: Dm.navy,
      secondary: const Color(0xFF7FD0BD),
      tertiary: Dm.copper,
      surface: Dm.midnight,
    );
    return _build(scheme, Brightness.dark);
  }

  static ThemeData _build(ColorScheme scheme, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final onGround = dark ? const Color(0xFFEAF0EE) : Dm.ink;
    final accent = dark ? Dm.gold : Dm.teal;
    final shape20 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    );
    final base = ThemeData(brightness: brightness, fontFamily: bodyFont);
    return ThemeData(
      useMaterial3: true,
      fontFamily: bodyFont,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? Dm.navy : Dm.ivory,
      canvasColor: dark ? Dm.midnight : Dm.ivory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: onGround,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: displayFont,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: dark ? Dm.gold : Dm.teal,
        ),
      ),
      cardTheme: CardThemeData(
        color: dark ? Dm.midnight.withValues(alpha: 0.85) : Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: accent.withValues(alpha: 0.18)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? Dm.midnight : Dm.ivory,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: accent.withValues(alpha: 0.45)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? Dm.midnight : Dm.ivory,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? Colors.white.withValues(alpha: 0.06) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent.withValues(alpha: 0.25)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent.withValues(alpha: 0.25)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          backgroundColor: dark ? Dm.gold : Dm.teal,
          foregroundColor: dark ? Dm.navy : Colors.white,
          shape: shape20,
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: accent,
          shape: shape20,
          side: BorderSide(color: accent.withValues(alpha: 0.6)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: accent),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Dm.navy : Colors.grey,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? accent
              : Colors.grey.withValues(alpha: 0.3),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        thumbColor: accent,
        inactiveTrackColor: accent.withValues(alpha: 0.2),
        overlayColor: accent.withValues(alpha: 0.12),
      ),
      radioTheme: RadioThemeData(fillColor: WidgetStatePropertyAll(accent)),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      textTheme: base.textTheme
          .apply(bodyColor: onGround, displayColor: onGround)
          .copyWith(
            headlineMedium: const TextStyle(
              fontFamily: displayFont,
              fontWeight: FontWeight.w700,
              fontSize: 30,
            ),
            titleLarge: const TextStyle(
              fontFamily: displayFont,
              fontWeight: FontWeight.w700,
              fontSize: 22,
            ),
            titleMedium: const TextStyle(fontWeight: FontWeight.w700),
          ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? Dm.deepTeal : Dm.ink,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(color: accent.withValues(alpha: 0.2)),
    );
  }
}
