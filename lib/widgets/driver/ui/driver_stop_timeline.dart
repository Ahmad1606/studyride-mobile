import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';
import '../../../models/driver_schedule_model.dart';
import 'driver_badge.dart';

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
    this.accent = AppTheme.primaryColor,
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
          style: AppTheme.body(12, color: AppTheme.mutedColor),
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
        isCompleted ? AppTheme.successColor : AppTheme.borderColor;

    Widget node;

    if (isCompleted) {
      node = Container(
        width: nodeSize,
        height: nodeSize,
        decoration: const BoxDecoration(
          color: AppTheme.successColor,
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
            color: isTerminal ? accent : AppTheme.faintColor,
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
                    ? AppTheme.successColor.withOpacity(0.06)
                    : isCurrent
                        ? accent.withOpacity(0.08)
                        : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isCurrent
                      ? accent.withOpacity(0.35)
                      : AppTheme.borderColor,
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
                          style: AppTheme.body(
                            12.5,
                            weight: FontWeight.w600,
                            color: AppTheme.darkColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Stop ${index + 1} of ${stops.length}',
                          style: AppTheme.body(
                            10.5,
                            color: AppTheme.mutedColor,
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
                      color: AppTheme.successColor,
                    )
                  else if (isLast)
                    const DriverBadge(
                      text: 'Destination',
                      color: AppTheme.errorColor,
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
