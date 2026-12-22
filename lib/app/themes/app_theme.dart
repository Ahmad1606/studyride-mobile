import 'package:flutter/material.dart';

class AppTheme {
  // ---- Fonts: change only these two lines to restyle the whole app ----
  // null = the phone's default font (Roboto on Android).
  // For a custom font: bundle it in pubspec.yaml, then put its name here.
  static const String? bodyFont = null;
  static const String? headingFont = null;
  AppTheme._();

  // StudyRide Brand Colors
  static const Color primaryColor = Color(0xFF08BBD0);
  static const Color secondaryColor = Color(0xFF2C7C96);
  static const Color darkColor = Color(0xFF17253A);
  static const Color textColor = Color(0xFF4B5A70);
  static const Color mutedColor = Color(0xFF8994A5);
  static const Color backgroundColor = Color(0xFFF5F7F9);

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    fontFamily: bodyFont,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryColor,
      primary: primaryColor,
      secondary: secondaryColor,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: backgroundColor,
    appBarTheme: const AppBarTheme(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        color: darkColor,
        fontWeight: FontWeight.bold,
      ),
      headlineMedium: TextStyle(
        color: darkColor,
        fontWeight: FontWeight.bold,
      ),
      titleLarge: TextStyle(
        color: darkColor,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: TextStyle(
        color: textColor,
        fontWeight: FontWeight.w500,
      ),
      bodyLarge: TextStyle(
        color: textColor,
      ),
      bodyMedium: TextStyle(
        color: textColor,
      ),
      bodySmall: TextStyle(
        color: mutedColor,
      ),
    ),
    cardTheme: CardTheme(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 15,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: primaryColor,
          width: 1.5,
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
