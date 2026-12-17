import 'package:flutter/material.dart';

class AppTheme {
  // Brand Lavender/Purple Palette
  static const Color primaryPurple = Color(0xFF6C5CE7);
  static const Color primaryDark = Color(0xFF5342B5);
  static const Color primaryLight = Color(0xFFA29BFE);
  static const Color softLavender = Color(0xFFF3F1FA);
  static const Color background = Color(0xFFF9F8FD);
  static const Color cardBg = Colors.white;
  static const Color textDark = Color(0xFF221F33);
  static const Color textGray = Color(0xFF86829D);
  static const Color borderLight = Color(0xFFE8E4F5);
  static const Color accentGreen = Color(0xFF25D366); // WhatsApp signature green

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryPurple,
        primary: primaryPurple,
        surface: background,
        surfaceContainerLowest: cardBg,
      ),
      scaffoldBackgroundColor: background,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textDark),
        titleTextStyle: TextStyle(
          color: textDark,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryPurple,
          foregroundColor: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

