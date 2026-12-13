import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Official Pitch Deck Palette
  static const Color primary = Color(0xFF1E7A57);      // Brand Emerald #1E7A57
  static const Color darkSurface = Color(0xFF15201B);  // Deep Forest-Charcoal #15201B
  static const Color background = Color(0xFFEEF3F8);   // Ice Slate #EEF3F8
  static const Color surface = Color(0xFFF9FBFD);      // Light Card Surface #F9FBFD
  static const Color border = Color(0xFFDCE6EF);       // Light Card Border #DCE6EF

  static const Color mintTint = Color(0xFFC4DDD6);     // Soft Mint #C4DDD6
  static const Color softEmerald = Color(0xFF52987F);  // Soft Emerald #52987F

  // Semantic Status Colors
  static const Color emerald = Color(0xFF1E7A57);      // Valid / Win
  static const Color amber = Color(0xFFD97706);        // Warning / Incomplete (Dark Amber for high contrast)
  static const Color rose = Color(0xFFDC2626);         // Error / Invalid

  // Text Colors
  static const Color textPrimary = Color(0xFF15201B);  // Deep Forest Dark #15201B
  static const Color textSecondary = Color(0xFF4B5452); // Muted Slate #4B5452

  // Alias for backward compatibility & active accents
  static const Color cyan = Color(0xFF52987F);         // Active Accent (Soft Emerald)
}

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: AppColors.primary,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.softEmerald,
        surface: AppColors.surface,
        error: AppColors.rose,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.textPrimary,
        onError: Colors.white,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      textTheme: GoogleFonts.interTextTheme(
        ThemeData.light().textTheme,
      ).apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        elevation: 8,
      ),
    );
  }
}
