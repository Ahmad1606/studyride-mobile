import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/student/stop_alert_controller.dart';
import '../../../models/live_bus_model.dart';
import 'check_in_section.dart';
import 'live_bus_style.dart';
import 'next_stop_banner.dart';
import 'stop_alert_card.dart';

/// White card under the map for the selected bus: name, next stop,
/// stop alert, seats, check-in and last GPS update.
///
/// All values come from the view (read inside its Obx), so the card
/// rebuilds when they change.
class SelectedBusPanel extends StatelessWidget {
  final LiveBusModel bus;

  // Stop alert
  final StopAlert? alert;
  final bool alertStarting;
  final VoidCallback onPickStop;
  final VoidCallback onCancelAlert;

  // Check-in
  final bool submitting;
  final LiveBusModel? checkedInBus;
  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;

  final VoidCallback onDetails;

  const SelectedBusPanel({
    super.key,
    required this.bus,
    required this.alert,
    required this.alertStarting,
    required this.onPickStop,
    required this.onCancelAlert,
    required this.submitting,
    required this.checkedInBus,
    required this.onCheckIn,
    required this.onCheckOut,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    final routeColor = LiveBusStyle.routeColor(bus);
    final seats = bus.seatsAvailable;
    final capacity = bus.capacity;
    final seatPercentage =
        capacity > 0 ? (seats / capacity).clamp(0.0, 1.0) : 0.0;

    Color seatColor;
    if (bus.isFull) {
      seatColor = AppTheme.errorColor;
    } else if (seats < 10) {
      seatColor = AppTheme.warningDarkColor;
    } else {
      seatColor = AppTheme.primaryColor;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(23, 37, 58, 0.07),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // BUS HEADER
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: routeColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: routeColor.withOpacity(0.20),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  bus.plateLabel,
                  style: TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: routeColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: LiveBusStyle.statusColor(bus),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            '${LiveBusStyle.statusLabel(bus)} · '
                            '${bus.busPlateNo ?? '-'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTheme.bodyFont,
                              fontSize: 10.5,
                              color: AppTheme.mutedColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      bus.scheduleName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 12,
                        color: AppTheme.textColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onDetails,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Details',
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          NextStopBanner(bus: bus),

          StopAlertCard(
            bus: bus,
            alert: alert,
            starting: alertStarting,
            onPickStop: onPickStop,
            onCancel: onCancelAlert,
          ),

          // SEAT AVAILABILITY
          const Text(
            'Seat Availability',
            style: TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 11,
              color: AppTheme.mutedColor,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                !bus.hasSeatLimit
                    ? 'No seat limit'
                    : (bus.isFull ? 'Bus is full' : '$seats seats available'),
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textColor,
                ),
              ),
              Text(
                bus.hasSeatLimit
                    ? '$capacity total'
                    : '${bus.passengers} on board',
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 11,
                  color: AppTheme.mutedColor,
                ),
              ),
            ],
          ),
          // No bar for open seating (nothing to fill up).
          if (bus.hasSeatLimit) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: seatPercentage,
                minHeight: 6,
                backgroundColor: AppTheme.backgroundColor,
                valueColor: AlwaysStoppedAnimation<Color>(seatColor),
              ),
            ),
          ],
          const SizedBox(height: 12),
          CheckInSection(
            bus: bus,
            submitting: submitting,
            checkedInBus: checkedInBus,
            onCheckIn: onCheckIn,
            onCheckOut: onCheckOut,
          ),
          const SizedBox(height: 12),
          // LAST GPS UPDATE (no driver name: privacy)
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppTheme.backgroundColor),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.gps_fixed_rounded,
                  size: 15,
                  color: AppTheme.mutedColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Last update · ${bus.updatedLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 11.5,
                      color: AppTheme.textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
