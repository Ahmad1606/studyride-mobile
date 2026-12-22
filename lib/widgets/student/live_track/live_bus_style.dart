import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';
import '../../../models/live_bus_model.dart';

/// How a live bus is shown (route colour, status dot, status text).
/// One place, so the header, chips, map and panel always agree.
class LiveBusStyle {
  LiveBusStyle._();

  /// Each schedule gets one of these colours on the map and chips.
  static const List<Color> routeColors = [
    AppTheme.primaryColor,
    AppTheme.infoColor,
    AppTheme.liveDotColor,
    AppTheme.warningColor,
    AppTheme.accentColor,
  ];

  static Color routeColor(LiveBusModel bus) =>
      routeColors[(bus.scheduleId - 1).abs() % routeColors.length];

  static String statusLabel(LiveBusModel bus) {
    if (bus.position == null) {
      return 'Waiting for GPS';
    }
    return bus.isLive ? 'Live' : 'No signal';
  }

  static Color statusColor(LiveBusModel bus) {
    if (bus.position == null) {
      return AppTheme.mutedColor;
    }
    return bus.isLive ? AppTheme.successColor : AppTheme.warningDarkColor;
  }
}
