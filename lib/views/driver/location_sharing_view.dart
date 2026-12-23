import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../controllers/driver/driver_location_controller.dart';
import '../../controllers/driver/driver_schedule_controller.dart';
import '../../controllers/driver/driver_trip_controller.dart';
import '../../widgets/driver/driver_ui.dart';

/// Location Sharing overlay (driver design spec, section 8).
/// Sends the phone's GPS position to the active trip every 10 seconds.
class LocationSharingView extends StatelessWidget {
  const LocationSharingView({super.key});

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Obx(() {
        final bool active = _location.locationActive.value;
        final bool hasTrip = _trip.isTripActive;

        return ListView(
          padding: EdgeInsets.zero,
          children: [
            DriverDetailHeader(
              title: 'Location Sharing',
              subtitle: 'GPS broadcast to student app',
              badge: DriverBadge(
                text: active ? 'Broadcasting' : 'Inactive',
                color: active ? AppTheme.liveDotColor : AppTheme.mutedColor,
                onDark: true,
                icon: Icons.circle,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatusCard(active, hasTrip),
                  const SizedBox(height: 16),
                  if (active && _location.showBatteryTip.value) ...[
                    _buildBatteryTip(),
                    const SizedBox(height: 16),
                  ],
                  if (!active) ...[
                    _buildWarning(),
                    const SizedBox(height: 16),
                  ],
                  if (active) ...[
                    const DriverSectionTitle('Broadcast Info'),
                    const SizedBox(height: 10),
                    _buildBroadcastInfo(),
                    const SizedBox(height: 16),
                  ],
                  _buildPrivacyNotice(),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  // ============================================================
  // STATUS CARD
  // ============================================================

  Widget _buildStatusCard(
    bool active,
    bool hasTrip,
  ) {
    final Color color = active ? AppTheme.liveDotColor : AppTheme.mutedColor;

    String message;

    if (active) {
      message = _location.locationError.value ??
          'Students can see this bus on the map in real time.';
    } else if (!hasTrip) {
      message = 'Start a trip on the Operation tab first. '
          'Sharing starts automatically when the trip starts.';
    } else {
      message = 'Your trip is running but students cannot see the bus. '
          'Turn on sharing below.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: AppTheme.card(),
      child: Column(
        children: [
          SizedBox(
            width: 140,
            height: 140,
            child: active
                ? const _PulseRings(color: AppTheme.liveDotColor)
                : Center(
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.faintColor,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.location_off_rounded,
                        size: 46,
                        color: AppTheme.mutedColor,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          Text(
            active ? 'Location Active' : 'Location Inactive',
            style:
                AppTheme.heading(17, color: active ? color : AppTheme.darkColor),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTheme.body(
              12,
              color: _location.locationError.value != null && active
                  ? AppTheme.warningColor
                  : AppTheme.mutedColor,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          if (active)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _location.stopLocationSharing,
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppTheme.errorColor.withOpacity(0.06),
                  foregroundColor: AppTheme.errorColor,
                  side: BorderSide(
                    color: AppTheme.errorColor.withOpacity(0.35),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.location_disabled_rounded, size: 18),
                label: Text(
                  'Stop Sharing Location',
                  style: AppTheme.body(
                    13.5,
                    weight: FontWeight.w700,
                    color: AppTheme.errorColor,
                  ),
                ),
              ),
            )
          else
            DriverActionButton(
              label: 'Start Sharing Location',
              icon: Icons.my_location_rounded,
              loading: _location.isStartingLocation.value,
              gradient: const LinearGradient(
                colors: [AppTheme.liveDotColor, AppTheme.successColor],
              ),
              onTap: hasTrip ? _location.startLocationSharing : null,
            ),
        ],
      ),
    );
  }

  // ============================================================
  // BATTERY TIP (one time, while sharing)
  // ============================================================

  Widget _buildBatteryTip() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.battery_alert_rounded,
                color: AppTheme.primaryColor,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Some phones stop apps in the background to save battery. '
                  'Open App info → Battery and choose Unrestricted for '
                  'StudyRide, so students keep seeing your bus. Do not '
                  'force stop StudyRide during a trip.',
                  style: AppTheme.body(
                    12,
                    color: AppTheme.textColor,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _location.dismissBatteryTip,
                child: Text(
                  'Got it',
                  style: AppTheme.body(12.5, color: AppTheme.mutedColor),
                ),
              ),
              TextButton(
                onPressed: _location.openBatterySettings,
                child: Text(
                  'Open settings',
                  style: AppTheme.body(
                    12.5,
                    weight: FontWeight.w700,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // WARNING (inactive)
  // ============================================================

  Widget _buildWarning() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.warningColor.withOpacity(0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.warningColor.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppTheme.warningColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Students cannot see your bus while location sharing is off.',
              style: AppTheme.body(
                12,
                weight: FontWeight.w600,
                color: AppTheme.warningTextColor,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BROADCAST INFO (active)
  // ============================================================

  Widget _buildBroadcastInfo() {
    final schedule = _schedule.selected.value;
    final last = _location.lastLocationSent.value;

    final String lastUpdate = last == null
        ? 'Waiting...'
        : '${DriverUi.clock(last)}:${last.second.toString().padLeft(2, '0')}';

    final rows = <(String, String)>[
      ('Status', 'Broadcasting'),
      ('Update interval', 'Every 10 seconds'),
      ('Last update', lastUpdate),
      ('Visible to', 'All UMPSA students'),
      ('Data shared', 'Location and heading'),
      (
        'Session started',
        DriverUi.clock(_location.locationSessionStarted.value)
      ),
      (
        'Bus shared',
        schedule == null
            ? '-'
            : '${_trip.currentBusLabel} · ${schedule.scheduleName}'
      ),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: AppTheme.card(),
      child: Column(
        children: List.generate(rows.length, (index) {
          final (label, value) = rows[index];
          final bool isStatus = index == 0;

          return Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              border: index == rows.length - 1
                  ? null
                  : const Border(
                      bottom: BorderSide(color: AppTheme.backgroundColor),
                    ),
            ),
            child: Row(
              children: [
                Text(
                  label,
                  style: AppTheme.body(12, color: AppTheme.mutedColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      12.5,
                      weight: FontWeight.w600,
                      color: isStatus ? AppTheme.liveDotColor : AppTheme.darkColor,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ============================================================
  // PRIVACY NOTICE
  // ============================================================

  Widget _buildPrivacyNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.shield_outlined,
            color: AppTheme.primaryColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Only the bus ID, route, heading and approximate location are '
              'shared, and only during an active trip. Your personal data is '
              'not shared with students.',
              style: AppTheme.body(
                11.5,
                color: AppTheme.textColor,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==============================================================
// PULSE ANIMATION (active state)
// ==============================================================

class _PulseRings extends StatefulWidget {
  final Color color;

  const _PulseRings({required this.color});

  @override
  State<_PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<_PulseRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _ring(double t) {
    final double size = 70 + 70 * t;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: widget.color.withOpacity((1 - t) * 0.6),
          width: 2,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final double t = _controller.value;

        return Stack(
          alignment: Alignment.center,
          children: [
            _ring(t),
            _ring((t + 0.5) % 1),
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [widget.color, AppTheme.successColor],
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withOpacity(0.40),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.my_location_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
          ],
        );
      },
    );
  }
}

// Driver controllers used by this file (registered by the /driver-home route).
DriverScheduleController get _schedule => Get.find<DriverScheduleController>();
DriverTripController get _trip => Get.find<DriverTripController>();
DriverLocationController get _location => Get.find<DriverLocationController>();
