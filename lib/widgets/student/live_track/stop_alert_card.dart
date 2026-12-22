import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/student/stop_alert_controller.dart';
import '../../../models/live_bus_model.dart';

/// In the bus panel: "Notify me at my stop", or the alert that is set.
class StopAlertCard extends StatelessWidget {
  final LiveBusModel bus;

  /// The alert the student has set (on any bus), or null.
  final StopAlert? alert;

  /// The alert is being started (button disabled meanwhile).
  final bool starting;

  final VoidCallback onPickStop;
  final VoidCallback onCancel;

  const StopAlertCard({
    super.key,
    required this.bus,
    required this.alert,
    required this.starting,
    required this.onPickStop,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final a = alert;
    final bool onThisBus = a != null && a.operationId == bus.operationId;

    if (onThisBus) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        decoration: BoxDecoration(
          color: AppTheme.successColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.successColor.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.notifications_active_rounded,
              size: 18,
              color: AppTheme.successColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                "We'll notify you at ${a.stopName}",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkColor,
                ),
              ),
            ),
            TextButton(
              onPressed: onPickStop,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.successColor,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
              ),
              child: const Text('Change'),
            ),
            TextButton(
              onPressed: onCancel,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.errorColor,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
              ),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
    }

    // Nothing ahead of the bus: nothing to be notified about.
    if (bus.currentIndex + 1 >= bus.stops.length) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        width: double.infinity,
        height: 42,
        child: OutlinedButton.icon(
          onPressed: starting ? null : onPickStop,
          icon: const Icon(Icons.notifications_none_rounded, size: 18),
          label: const Text(
            'Notify me at my stop',
            style: TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primaryColor,
            side: BorderSide(color: AppTheme.primaryColor.withOpacity(0.4)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
    );
  }
}

/// Alert set on another bus than the one shown: quick way back to it.
class OtherBusAlertBanner extends StatelessWidget {
  final StopAlert alert;
  final VoidCallback onView;

  const OtherBusAlertBanner({
    super.key,
    required this.alert,
    required this.onView,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onView,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.successColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.successColor.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.notifications_active_rounded,
              size: 18,
              color: AppTheme.successColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Alert set: ${alert.stopName} on ${alert.busLabel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkColor,
                ),
              ),
            ),
            const Text(
              'View',
              style: TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.successColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet: pick the stop to be notified at (only stops ahead).
void showStopPickerSheet({
  required LiveBusModel bus,
  required Color color,
  required bool Function(LiveStopModel stop) isWatching,
  required void Function(LiveStopModel stop) onPick,
}) {
  Get.bottomSheet(
    Container(
      constraints: BoxConstraints(maxHeight: Get.height * 0.75),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.borderColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Notify me on ${bus.plateLabel}',
              style: const TextStyle(
                fontFamily: AppTheme.headingFont,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkColor,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Pick your stop. You get an alert when the bus is '
              'approaching and when it arrives.',
              style: TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 12,
                color: AppTheme.mutedColor,
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: bus.stops.length,
                itemBuilder: (context, i) {
                  final stop = bus.stops[i];
                  final bool ahead = i > bus.currentIndex;
                  final bool here = i == bus.currentIndex;
                  final bool watching = isWatching(stop);
                  final int away = i - bus.currentIndex;

                  final String status = here
                      ? 'Bus is here'
                      : !ahead
                          ? 'Bus has passed this stop'
                          : away == 1
                              ? 'Next stop'
                              : '$away stops away';

                  return ListTile(
                    enabled: ahead,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 13,
                      backgroundColor: ahead
                          ? color.withOpacity(0.12)
                          : AppTheme.backgroundColor,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontFamily: AppTheme.bodyFont,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: ahead ? color : AppTheme.mutedColor,
                        ),
                      ),
                    ),
                    title: Text(
                      stop.name,
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: ahead ? AppTheme.darkColor : AppTheme.mutedColor,
                      ),
                    ),
                    subtitle: Text(
                      status,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 11.5,
                        color: AppTheme.mutedColor,
                      ),
                    ),
                    trailing: ahead
                        ? Icon(
                            watching
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_none_rounded,
                            color: watching ? AppTheme.successColor : color,
                          )
                        : null,
                    onTap: ahead
                        ? () {
                            Navigator.of(context).pop();
                            onPick(stop);
                          }
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
}