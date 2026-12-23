import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';

/// Sign-in screen look per role: teal for students, amber for drivers.
class LoginStyle {
  LoginStyle._();

  /// Only used for hint text; the server decides what is allowed.
  static const String studentDomain = 'adab.umpsa.edu.my';

  static const Color studentPrimary = AppTheme.primaryColor;
  static const Color studentSecondary = AppTheme.secondaryColor;
  static const Color driverPrimary = AppTheme.warningColor;
  static const Color driverSecondary = AppTheme.warningDarkColor;

  static Color primary(bool isStudent) =>
      isStudent ? studentPrimary : driverPrimary;

  static Color secondary(bool isStudent) =>
      isStudent ? studentSecondary : driverSecondary;
}
