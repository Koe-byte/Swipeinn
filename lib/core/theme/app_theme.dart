import 'package:flutter/material.dart';

/// Swipeinn's light glassmorphic design language.
///
/// Every token here mirrors the interactive prototype: an organic sage and
/// blush palette over warm cream surfaces, frosted glass panels, and Inter
/// typography.
class AppTheme {
  // ---------------------------------------------------------------------------
  // Palette
  // ---------------------------------------------------------------------------
  static const Color sageLight = Color(0xFFA3D9C9);
  static const Color sage = Color(0xFF7BBDAA);
  static const Color sageDeep = Color(0xFF5C9E8C);
  static const Color sandWarm = Color(0xFFEBE0D4);
  static const Color creamFrost = Color(0xFFF9F8F5);
  static const Color blush = Color(0xFFF4D3D6);
  static const Color blushDeep = Color(0xFFF4B4B9);

  static const Color navyDark = Color(0xFF1E293B);
  static const Color backgroundLight = Color(0xFFF6F5F1);
  static const Color surfaceCard = Colors.white;
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color verifiedBlue = Color(0xFF0284C7);
  static const Color passRed = Color(0xFFB96876);
  static const Color likeGreen = sageDeep;

  /// Page backdrop behind the phone frame in the prototype.
  static const Color canvas = Color(0xFFEAE8E1);

  // Backwards-compatible aliases used by older widgets.
  static const Color primaryAmber = sage;
  static const Color primaryDarkAmber = sageDeep;

  static const String fontFamily = 'Inter';

  // ---------------------------------------------------------------------------
  // Theme
  // ---------------------------------------------------------------------------
  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: sage,
        primary: sageDeep,
        secondary: navyDark,
        surface: creamFrost,
        onSurface: navyDark,
        error: passRed,
      ),
      scaffoldBackgroundColor: backgroundLight,
    );

    final textTheme = base.textTheme.apply(
      fontFamily: fontFamily,
      bodyColor: navyDark,
      displayColor: navyDark,
    );

    return base.copyWith(
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: navyDark),
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: navyDark,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: const Color(0xFFCBD5E1).withValues(alpha: 0.55),
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: creamFrost,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: sageDeep,
          foregroundColor: Colors.white,
          disabledBackgroundColor: sageDeep.withValues(alpha: 0.45),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 14,
            letterSpacing: -0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 22),
          minimumSize: const Size(64, 50),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: navyDark,
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.95),
            width: 1.1,
          ),
          backgroundColor: Colors.white.withValues(alpha: 0.72),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 22),
          minimumSize: const Size(64, 50),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: sageDeep,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.82),
        hintStyle: const TextStyle(
          fontFamily: fontFamily,
          color: textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          color: textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        floatingLabelStyle: const TextStyle(
          fontFamily: fontFamily,
          color: sageDeep,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.9),
            width: 1.1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.9),
            width: 1.1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: sageDeep, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: passRed.withValues(alpha: 0.6)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: passRed, width: 1.4),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.65),
        selectedColor: sageLight.withValues(alpha: 0.55),
        disabledColor: Colors.white.withValues(alpha: 0.4),
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          color: navyDark,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: fontFamily,
          color: textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.9)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        checkmarkColor: sageDeep,
        showCheckmark: false,
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        activeTrackColor: sageDeep,
        inactiveTrackColor: sageLight.withValues(alpha: 0.42),
        thumbColor: sageDeep,
        overlayColor: sageDeep.withValues(alpha: 0.12),
        trackShape: const RoundedRectSliderTrackShape(),
        rangeThumbShape: const RoundRangeSliderThumbShape(
          enabledThumbRadius: 11,
          elevation: 3,
        ),
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 11,
          elevation: 3,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? sageDeep
              : const Color(0xFFCBD5E1).withValues(alpha: 0.8),
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: sageDeep,
        linearTrackColor: Color(0x33A3D9C9),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: creamFrost.withValues(alpha: 0.98),
        elevation: 12,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.9)),
        ),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: navyDark,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
        actionTextColor: sageDeep,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalBarrierColor: Color(0x401E293B),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: creamFrost,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: navyDark,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: textSecondary,
          fontSize: 13,
          height: 1.45,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: creamFrost,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        textStyle: const TextStyle(
          fontFamily: fontFamily,
          color: navyDark,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
