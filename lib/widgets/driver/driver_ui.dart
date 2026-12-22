import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/themes/app_theme.dart';
import '../../models/driver_schedule_model.dart';
import '../../models/driver_trip_model.dart';

/// Driver design colours (driver design spec, section 1).
/// Driver palette = the app palette (AppTheme). Kept only so the driver
/// screens don't change yet; removed when driver_ui.dart is split.
class DriverColors {
  DriverColors._();

  static const Color primary = AppTheme.primaryColor;
  static const Color secondary = AppTheme.secondaryColor;
  static const Color navy = AppTheme.darkColor;
  static const Color navyVariant = AppTheme.heroColor;
  static const Color text = AppTheme.textColor;
  static const Color muted = AppTheme.mutedColor;
  static const Color extraLight = AppTheme.faintColor;
  static const Color background = AppTheme.backgroundColor;
  static const Color border = AppTheme.borderColor;
  static const Color success = AppTheme.successColor;
  static const Color live = AppTheme.liveDotColor;
  static const Color warning = AppTheme.warningColor;
  static const Color error = AppTheme.errorColor;
  static const Color routeBlue = AppTheme.infoColor;
  static const Color purple = AppTheme.accentColor;
}

class DriverUi {
  DriverUi._();

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    transform: GradientRotation(160 * math.pi / 180),
    colors: [
      DriverColors.navy,
      DriverColors.navyVariant,
    ],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      DriverColors.primary,
      DriverColors.secondary,
    ],
  );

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

  static TextStyle poppins(
    double size, {
    FontWeight weight = FontWeight.w700,
    Color color = DriverColors.navy,
    double? height,
  }) {
    return TextStyle(
      fontFamily: AppTheme.headingFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  static TextStyle inter(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = DriverColors.text,
    double? letterSpacing,
    double? height,
  }) {
    return TextStyle(
      fontFamily: AppTheme.bodyFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  /// Uppercase eyebrow label.
  static TextStyle eyebrow({Color color = DriverColors.muted}) {
    return inter(
      10.5,
      weight: FontWeight.w700,
      color: color,
      letterSpacing: 1,
    );
  }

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
        return DriverColors.warning;
      case 'completed':
        return DriverColors.success;
      default:
        return DriverColors.primary;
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
        colors = const [Color(0xFF3A2A12), Color(0xFF5C3D0E)];
        break;
      case 'completed':
        colors = const [Color(0xFF0B3B2E), Color(0xFF14532D)];
        break;
      default:
        colors = const [DriverColors.navy, Color(0xFF123A5C)];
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

  /// Snackbar for screens that are built in a later step.
  static void comingSoon(String feature, String step) {
    Get.snackbar(
      feature,
      'This will be connected in $step.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: DriverColors.navy,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
    );
  }
}

// ==============================================================
// PROGRESS RING
// ==============================================================

class DriverProgressRing extends StatelessWidget {
  final double size;
  final double value;
  final Color color;
  final double strokeWidth;
  final Color trackColor;
  final Widget child;

  const DriverProgressRing({
    super.key,
    required this.size,
    required this.value,
    required this.color,
    required this.child,
    this.strokeWidth = 6,
    this.trackColor = const Color(0x1FFFFFFF),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: value.clamp(0.0, 1.0).toDouble(),
              strokeWidth: strokeWidth,
              color: color,
              backgroundColor: trackColor,
              strokeCap: StrokeCap.round,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

// ==============================================================
// GRADIENT ACTION BUTTON
// ==============================================================

class DriverActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool loading;
  final Gradient gradient;

  const DriverActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.loading = false,
    this.gradient = DriverUi.primaryGradient,
  });

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null && !loading;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: enabled ? 1 : 0.55,
        child: Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: DriverColors.primary.withOpacity(enabled ? 0.30 : 0),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 19, color: Colors.white),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DriverUi.inter(
                            14.5,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

// ==============================================================
// BADGE
// ==============================================================

class DriverBadge extends StatelessWidget {
  final String text;
  final Color color;
  final bool onDark;
  final IconData? icon;

  const DriverBadge({
    super.key,
    required this.text,
    required this.color,
    this.onDark = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(onDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withOpacity(onDark ? 0.45 : 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: DriverUi.inter(
              10,
              weight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ==============================================================
// DETAIL HEADER (full-screen overlays and tab headers)
// ==============================================================

class DriverDetailHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? badge;
  final bool showBack;
  final Widget? bottom;

  const DriverDetailHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.badge,
    this.showBack = true,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
      decoration: const BoxDecoration(
        gradient: DriverUi.headerGradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (showBack) ...[
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DriverUi.poppins(18, color: Colors.white),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DriverUi.inter(
                          11.5,
                          color: Colors.white.withOpacity(0.55),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 10),
                badge!,
              ],
            ],
          ),
          if (bottom != null) ...[
            const SizedBox(height: 16),
            bottom!,
          ],
        ],
      ),
    );
  }
}

// ==============================================================
// SECTION TITLE
// ==============================================================

class DriverSectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const DriverSectionTitle(
    this.title, {
    super.key,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: DriverUi.poppins(14),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

// ==============================================================
// PROGRESS BAR
// ==============================================================

class DriverProgressBar extends StatelessWidget {
  final double value;
  final bool onDark;
  final Gradient gradient;

  const DriverProgressBar({
    super.key,
    required this.value,
    this.onDark = false,
    this.gradient = DriverUi.primaryGradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 6,
      decoration: BoxDecoration(
        color:
            onDark ? Colors.white.withOpacity(0.10) : DriverColors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0).toDouble(),
          child: Container(
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
    );
  }
}

// ==============================================================
// STATE CARDS (loading / empty / error)
// ==============================================================

class DriverMessageCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color color;

  const DriverMessageCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.color = DriverColors.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: DriverUi.card(),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: DriverUi.poppins(14),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: DriverUi.inter(12, color: DriverColors.muted, height: 1.4),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: DriverColors.primary,
                side: const BorderSide(color: DriverColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                actionLabel!,
                style: DriverUi.inter(
                  12.5,
                  weight: FontWeight.w600,
                  color: DriverColors.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class DriverLoadingCard extends StatelessWidget {
  const DriverLoadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: DriverUi.card(),
      child: const Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: DriverColors.primary,
          ),
        ),
      ),
    );
  }
}

// ==============================================================
// STOP TIMELINE (Assignment + Assigned Route)
// ==============================================================

class DriverStopTimeline extends StatelessWidget {
  final List<DriverStopModel> stops;

  /// Index of the current/next stop, or -1 for none.
  final int currentIndex;

  /// Colour of the current stop (cyan on Assignment, blue on Route).
  final Color accent;

  /// Label shown on the current stop.
  final String currentLabel;

  /// Bigger nodes for the first and last stop (Assigned Route).
  final bool largeTerminals;

  const DriverStopTimeline({
    super.key,
    required this.stops,
    required this.currentIndex,
    this.accent = DriverColors.primary,
    this.currentLabel = 'Next stop',
    this.largeTerminals = false,
  });

  @override
  Widget build(BuildContext context) {
    if (stops.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'No stops have been set for this schedule yet.',
          style: DriverUi.inter(12, color: DriverColors.muted),
        ),
      );
    }

    return Column(
      children: List.generate(stops.length, (index) {
        return _buildRow(index);
      }),
    );
  }

  Widget _buildRow(int index) {
    final stop = stops[index];
    final bool isFirst = index == 0;
    final bool isLast = index == stops.length - 1;
    final bool isCompleted = currentIndex >= 0 && index < currentIndex;
    final bool isCurrent = index == currentIndex;
    final bool isTerminal = largeTerminals && (isFirst || isLast);

    final double nodeSize = isTerminal ? 20 : 16;

    final Color lineColor =
        isCompleted ? DriverColors.success : DriverColors.border;

    Widget node;

    if (isCompleted) {
      node = Container(
        width: nodeSize,
        height: nodeSize,
        decoration: const BoxDecoration(
          color: DriverColors.success,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, size: 11, color: Colors.white),
      );
    } else if (isCurrent) {
      node = Container(
        width: nodeSize,
        height: nodeSize,
        decoration: BoxDecoration(
          color: accent,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(0.35),
              blurRadius: 0,
              spreadRadius: 4,
            ),
          ],
        ),
      );
    } else {
      node = Container(
        width: nodeSize,
        height: nodeSize,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: isTerminal ? accent : DriverColors.extraLight,
            width: 2,
          ),
        ),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                const SizedBox(height: 14),
                node,
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(top: 4),
                      color: lineColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: isLast ? 0 : 8),
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: isCompleted
                    ? DriverColors.success.withOpacity(0.06)
                    : isCurrent
                        ? accent.withOpacity(0.08)
                        : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isCurrent
                      ? accent.withOpacity(0.35)
                      : DriverColors.border,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stop.routeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DriverUi.inter(
                            12.5,
                            weight: FontWeight.w600,
                            color: DriverColors.navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Stop ${index + 1} of ${stops.length}',
                          style: DriverUi.inter(
                            10.5,
                            color: DriverColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isCurrent)
                    DriverBadge(text: currentLabel, color: accent)
                  else if (isFirst)
                    const DriverBadge(
                      text: 'Origin',
                      color: DriverColors.success,
                    )
                  else if (isLast)
                    const DriverBadge(
                      text: 'Destination',
                      color: DriverColors.error,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==============================================================
// TRIP LIST (Home, Profile, Trip Logs)
// ==============================================================

class DriverTripList extends StatelessWidget {
  final List<DriverTripModel> trips;

  const DriverTripList({
    super.key,
    required this.trips,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: DriverUi.card(),
      child: Column(
        children: List.generate(trips.length, (index) {
          final trip = trips[index];
          final Color color =
              trip.isCancelled ? DriverColors.error : DriverColors.success;

          return Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              border: index == trips.length - 1
                  ? null
                  : const Border(
                      bottom: BorderSide(color: DriverColors.background),
                    ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    trip.isCancelled
                        ? Icons.close_rounded
                        : Icons.check_rounded,
                    size: 18,
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${trip.scheduleCode} · ${trip.scheduleName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DriverUi.inter(
                          12.5,
                          weight: FontWeight.w600,
                          color: DriverColors.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${trip.dateLabel} · ${trip.timeRange}',
                        style: DriverUi.inter(
                          10.5,
                          color: DriverColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                trip.isCancelled
                    ? Text(
                        'Cancelled',
                        style: DriverUi.inter(
                          11,
                          weight: FontWeight.w700,
                          color: DriverColors.error,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${trip.passengers}',
                            style: DriverUi.poppins(14),
                          ),
                          Text(
                            'passengers',
                            style: DriverUi.inter(
                              9.5,
                              color: DriverColors.muted,
                            ),
                          ),
                        ],
                      ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
// ==============================================================
// "ARRIVED AT ...?" CARD (Home + Operation, during a trip)
// ==============================================================

/// Shown when the bus is within 50 m of the next stop.
/// "Yes, next stop" = the Next Stop action; "Not yet" hides it.
class DriverArrivalCard extends StatelessWidget {
  final String stopName;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onDismiss;

  const DriverArrivalCard({
    super.key,
    required this.stopName,
    required this.busy,
    required this.onConfirm,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DriverColors.live.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: DriverColors.live.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: DriverColors.live.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.where_to_vote_rounded,
                  color: DriverColors.success,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STOP REACHED?',
                      style: DriverUi.eyebrow(color: DriverColors.success),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Arrived at $stopName?',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: DriverUi.poppins(15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Confirm so students see the right stop.',
                      style: DriverUi.inter(
                        11.5,
                        color: DriverColors.muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    onPressed: busy ? null : onDismiss,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: DriverColors.text,
                      side: const BorderSide(color: DriverColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Not yet',
                      style: DriverUi.inter(
                        13,
                        weight: FontWeight.w600,
                        color: DriverColors.text,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: busy ? null : onConfirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: DriverColors.success,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      'Yes, next stop',
                      style: DriverUi.inter(
                        13,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
