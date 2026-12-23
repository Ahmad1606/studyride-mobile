import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/student/live_track_controller.dart';

/// Strip under the header: the student's bus, or how many buses run.
class HomeLiveStatus extends StatelessWidget {
  final VoidCallback onTrack;

  const HomeLiveStatus({super.key, required this.onTrack});

  @override
  Widget build(BuildContext context) {
    final live = Get.find<LiveTrackController>();

    return Obx(() {
      final buses = live.buses;
      final myBus = live.checkedInBus;
      final hasBuses = buses.isNotEmpty;

      String title;
      String subtitle;

      if (myBus != null) {
        final next =
            myBus.nextStopModel?.name ?? myBus.currentStopModel?.name ?? '-';
        title = "You're on ${myBus.plateLabel}";
        subtitle = myBus.hasSeatLimit
            ? 'Next stop: $next · ${myBus.seatsAvailable} seats left'
            : 'Next stop: $next · ${myBus.passengers} on board';
      } else if (hasBuses) {
        title = buses.length == 1
            ? '1 bus running now'
            : '${buses.length} buses running now';
        subtitle = 'Tap Track to see live bus locations';
      } else {
        title = 'No buses running right now';
        subtitle = 'Buses appear here when a driver starts a trip';
      }

      final Color dotColor =
          hasBuses ? AppTheme.primaryColor : AppTheme.mutedColor;

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.15),
          border: Border.all(
            color: AppTheme.primaryColor.withOpacity(0.25),
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: dotColor.withOpacity(0.30),
                    spreadRadius: 3,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.body(
                      12,
                      weight: FontWeight.w600,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(10.5, color: AppTheme.mutedColor),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: onTrack,
              child: Text(
                'Track →',
                style: AppTheme.body(
                  11,
                  weight: FontWeight.w600,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
