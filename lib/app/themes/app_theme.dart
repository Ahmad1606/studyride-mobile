import 'package:flutter/material.dart';

class AppTheme {
  // ---- Fonts: change only these two lines to restyle the whole app ----
  // null = the phone's default font (Roboto on Android).
  // For a custom font: bundle it in pubspec.yaml, then put its name here.
  static const String? bodyFont = null;
  static const String? headingFont = null;
  AppTheme._();

  // ---- Colours: the only place colours are defined ----

  // Brand
  static const Color primaryColor = Color(0xFF08BBD0);
  static const Color secondaryColor = Color(0xFF2C7C96);

  // Text
  static const Color darkColor = Color(0xFF17253A); // titles
  static const Color textColor = Color(0xFF4B5A70); // body text
  static const Color mutedColor = Color(0xFF8994A5); // secondary text
  static const Color faintColor =
      Color(0xFFC4CBD6); // hints, chevrons, disabled

  // Surfaces
  static const Color backgroundColor = Color(0xFFF5F7F9); // page background
  static const Color fieldColor = Color(0xFFEFF2F5); // read-only inputs, chips
  static const Color borderColor = Color(0xFFE2E8F0); // borders, dividers
  static const Color heroColor = Color(0xFF1E3A56); // dark header cards

  // Status
  static const Color successColor = Color(0xFF059669); // on time, verified
  static const Color successSoft = Color(0xFFDCFDF5);
  static const Color liveDotColor = Color(0xFF22C55E); // pulsing live dot only
  static const Color warningColor = Color(0xFFF59E0B); // late, pending, ratings
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color warningDarkColor = Color(0xFFD97706); // offline, no GPS
  static const Color errorColor = Color(0xFFDC2626); // cancelled, errors
  static const Color errorSoft = Color(0xFFFEE2E2);
  static const Color infoColor = Color(0xFF3B82F6); // next bus, route line
  static const Color infoSoft = Color(0xFFEFF6FF);
  static const Color accentColor = Color(0xFF8B5CF6); // purple route accent
  static const Color successDarkColor =
      Color(0xFF047857); // end of green gradients
  static const Color warningTextColor =
      Color(0xFF92400E); // text on warningSoft
  static const Color errorTextColor =
      Color(0xFF991B1B); // text on red banners

  // ---- Text styles and cards: use these instead of a new TextStyle ----

  /// Titles and big numbers (heading font).
  static TextStyle heading(
    double size, {
    FontWeight weight = FontWeight.w700,
    Color color = darkColor,
    double? height,
  }) {
    return TextStyle(
      fontFamily: headingFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  /// Body text, labels and captions (body font).
  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = textColor,
    double? letterSpacing,
    double? height,
  }) {
    return TextStyle(
      fontFamily: bodyFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  /// Small uppercase label above a section ("NEXT STOP").
  static TextStyle eyebrow({Color color = mutedColor}) {
    return body(
      10.5,
      weight: FontWeight.w700,
      color: color,
      letterSpacing: 1,
    );
  }

  /// White rounded card with a soft shadow.
  static BoxDecoration card({double radius = 24}) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
          color: Color.fromRGBO(23, 37, 58, 0.07),
          blurRadius: 12,
          offset: Offset(0, 2),
        ),
      ],
    );
  }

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
