import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';

/// Driver-only look: header gradients, Ready/Operating/Completed
/// labels, colours and icons, and small text formatters.
/// Colours, text styles and cards come from AppTheme.
class DriverUi {
  DriverUi._();

  // Bus Operation header shades (driver screens only).
  static const Color _operatingDark = Color(0xFF3A2A12); // dark amber
  static const Color _operatingDarkEnd = Color(0xFF5C3D0E);
  static const Color _completedDark = Color(0xFF0B3B2E); // dark green
  static const Color _completedDarkEnd = Color(0xFF14532D);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    transform: GradientRotation(160 * math.pi / 180),
    colors: [
      AppTheme.darkColor,
      AppTheme.heroColor,
    ],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppTheme.primaryColor,
      AppTheme.secondaryColor,
    ],
  );

  /// "Razi Bin Ahmad" -> "RA".
  static String initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first[0].toUpperCase();

    return (words[0][0] + words[1][0]).toUpperCase();
  }

  /// UserID 42 -> "DRV-0042".
  static String employeeId(int userId) {
    return 'DRV-${userId.toString().padLeft(4, '0')}';
  }

  /// "Thursday, 29 Oct 2026" without the intl package.
  static String fullDate(DateTime date) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${days[date.weekday - 1]}, ${date.day} '
        '${months[date.month - 1]} ${date.year}';
  }

  static String greeting() {
    final hour = DateTime.now().hour;

    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';

    return 'Good evening,';
  }

  static String operationLabel(String state) {
    switch (state) {
      case 'operating':
        return 'Operating';
      case 'completed':
        return 'Completed';
      default:
        return 'Ready';
    }
  }

  static Color operationColor(String state) {
    switch (state) {
      case 'operating':
        return AppTheme.warningColor;
      case 'completed':
        return AppTheme.successColor;
      default:
        return AppTheme.primaryColor;
    }
  }

  static String operationSublabel(String state) {
    switch (state) {
      case 'operating':
        return 'Trip in progress';
      case 'completed':
        return 'Trip finished';
      default:
        return 'Vehicle ready to depart';
    }
  }

  static IconData operationIcon(String state) {
    switch (state) {
      case 'operating':
        return Icons.directions_bus_rounded;
      case 'completed':
        return Icons.check_circle_rounded;
      default:
        return Icons.play_circle_fill_rounded;
    }
  }

  /// Bus Operation header: deep blue / dark amber / dark green.
  static LinearGradient operationHeaderGradient(String state) {
    List<Color> colors;

    switch (state) {
      case 'operating':
        colors = const [_operatingDark, _operatingDarkEnd];
        break;
      case 'completed':
        colors = const [_completedDark, _completedDarkEnd];
        break;
      default:
        colors = const [AppTheme.darkColor, AppTheme.heroColor];
    }

    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      transform: const GradientRotation(160 * math.pi / 180),
      colors: colors,
    );
  }

  /// "12:05" from a DateTime, or "--:--".
  static String clock(DateTime? value) {
    if (value == null) return '--:--';

    return '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
  }
}
