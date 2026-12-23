import 'package:flutter/material.dart';

/// Shared by Report & Feedback and the after-trip rating sheet.
class FeedbackStyle {
  FeedbackStyle._();

  /// Icon for each report category (also used in the history list).
  static const Map<String, IconData> categoryIcons = {
    'Bus Delay': Icons.schedule_rounded,
    'Driver Behaviour': Icons.person_outline_rounded,
    'Bus Condition': Icons.directions_bus_outlined,
    'Overcrowding': Icons.groups_outlined,
    'App Issue': Icons.phone_android_rounded,
    'Other': Icons.more_horiz_rounded,
  };

  /// 1–5 stars -> "Poor" ... "Excellent"; 0 -> the hint.
  static String ratingLabel(int value) {
    switch (value) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very good';
      case 5:
        return 'Excellent';
      default:
        return 'Tap a star to rate';
    }
  }
}
