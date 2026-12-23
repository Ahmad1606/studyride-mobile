import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';
import '../../../models/driver_trip_model.dart';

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
      decoration: AppTheme.card(),
      child: Column(
        children: List.generate(trips.length, (index) {
          final trip = trips[index];
          final Color color =
              trip.isCancelled ? AppTheme.errorColor : AppTheme.successColor;

          return Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              border: index == trips.length - 1
                  ? null
                  : const Border(
                      bottom: BorderSide(color: AppTheme.backgroundColor),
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
                        style: AppTheme.body(
                          12.5,
                          weight: FontWeight.w600,
                          color: AppTheme.darkColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${trip.dateLabel} · ${trip.timeRange}',
                        style: AppTheme.body(
                          10.5,
                          color: AppTheme.mutedColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                trip.isCancelled
                    ? Text(
                        'Cancelled',
                        style: AppTheme.body(
                          11,
                          weight: FontWeight.w700,
                          color: AppTheme.errorColor,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${trip.passengers}',
                            style: AppTheme.heading(14),
                          ),
                          Text(
                            'passengers',
                            style: AppTheme.body(
                              9.5,
                              color: AppTheme.mutedColor,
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
