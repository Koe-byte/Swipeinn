import 'package:flutter/material.dart';

class AppTheme {
  // Kotnie Organic Sage & Blush Palette (refreshed, calming, high-trust)
  static const Color sageLight = Color(0xFFA3D9C9);
  static const Color sage = Color(0xFF7BBDAA);
  static const Color sageDeep = Color(0xFF5C9E8C);
  static const Color blush = Color(0xFFF4D3D6);
  static const Color blushDeep = Color(0xFFF4B4B9);

  // Aliases for backwards compatibility with previous amber theme
  static const Color primaryAmber = sage;
  static const Color primaryDarkAmber = sageDeep;

  static const Color navyDark = Color(0xFF1E293B);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color backgroundLight = Color(0xFFF5F4F0);
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color verifiedBlue = Color(0xFF0284C7);
  static const Color passRed = Color(0xFFB96876);
  static const Color likeGreen = sageDeep;

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: sage,
        primary: sageDeep,
        secondary: navyDark,
        surface: surfaceCard,
      ),
      scaffoldBackgroundColor: backgroundLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: navyDark),
        titleTextStyle: TextStyle(
          color: navyDark,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: sage,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
        ),
      ),
      chipTheme: ChipThemeData(
        selectedColor: sageLight.withValues(alpha: 0.35),
        secondarySelectedColor: sageLight.withValues(alpha: 0.35),
        checkmarkColor: sageDeep,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}
