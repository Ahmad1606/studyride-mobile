import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/driver/driver_location_controller.dart';
import '../../controllers/driver/driver_schedule_controller.dart';
import '../../controllers/driver/driver_trip_controller.dart';
import '../../widgets/driver/driver_ui.dart';

/// Operation Status overlay (driver design spec, section 7).
/// Real: state, stop progress, current stop, passengers / seats,
/// trip number today, upcoming stops.
/// Placeholder: ETA and on-time status. Speed comes with GPS in Step 4.
class OperationStatusView extends StatelessWidget {
  const OperationStatusView({super.key});

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: DriverColors.background,
      body: RefreshIndicator(
        color: DriverColors.primary,
        onRefresh: _trip.loadOperation,
        child: Obx(() {
          final String state = _trip.operationState;
          final Color color = DriverUi.operationColor(state);
          final schedule = _schedule.selected.value;

          return ListView(
            padding: EdgeInsets.zero,
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              DriverDetailHeader(
                title: 'Operation Status',
                // Plan vs actual: the trip's bus once started.
                subtitle: schedule == null
                    ? null
                    : '${_trip.currentBusLabel} · ${schedule.scheduleName}',
                badge: DriverBadge(
                  text: DriverUi.operationLabel(state),
                  color: color,
                  onDark: true,
                  icon: Icons.circle,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: schedule == null
                    ? const DriverMessageCard(
                        icon: Icons.event_busy_rounded,
                        title: 'No schedule assigned yet',
                        message: 'There is no trip to show.',
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildProgressCard(color),
                          const SizedBox(height: 16),
                          _buildCurrentStop(state, color),
                          const SizedBox(height: 16),
                          _buildMetrics(state),
                          const SizedBox(height: 16),
                          const DriverSectionTitle('Upcoming Stops'),
                          const SizedBox(height: 10),
                          _buildUpcoming(state),
                          const SizedBox(height: 16),
                          _buildBusStatus(state),
                        ],
                      ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // ============================================================
  // PROGRESS CARD
  // ============================================================

  Widget _buildProgressCard(Color color) {
    final int total = _schedule.stops.length;
    final int completed = _trip.completedStops;
    final bool operating = _trip.operationState == 'operating';
    final int current = operating && total > 0 ? 1 : 0;
    final int remaining = (total - completed - current).clamp(0, total).toInt();
    final int percent = (_trip.tripProgress * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: DriverUi.card(),
      child: Column(
        children: [
          DriverProgressRing(
            size: 130,
            value: _trip.tripProgress,
            color: color,
            strokeWidth: 10,
            trackColor: DriverColors.background,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$percent%',
                  style: DriverUi.poppins(26, weight: FontWeight.w800),
                ),
                Text(
                  'complete',
                  style: DriverUi.inter(11, color: DriverColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildCount('$completed', 'Completed', DriverColors.success),
              _buildCount('$current', 'Current', color),
              _buildCount('$remaining', 'Remaining', DriverColors.muted),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCount(String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: DriverUi.poppins(18, weight: FontWeight.w800, color: color),
          ),
          Text(
            '$label stops',
            style: DriverUi.inter(10.5, color: DriverColors.muted),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CURRENT STOP
  // ============================================================

  Widget _buildCurrentStop(
    String state,
    Color color,
  ) {
    String eyebrow;
    String name;

    switch (state) {
      case 'operating':
        eyebrow = 'CURRENT STOP';
        name = _trip.activeOperation.value?.currentStop ??
            _trip.nextStop?.routeName ??
            '-';
        break;
      case 'completed':
        eyebrow = 'FINAL STOP REACHED';
        name =
            _schedule.stops.isNotEmpty ? _schedule.stops.last.routeName : '-';
        break;
      default:
        eyebrow = 'FIRST STOP';
        name = _trip.nextStop?.routeName ?? '-';
    }

    final int total = _schedule.stops.length;
    final int position =
        state == 'completed' ? total : _trip.currentStopIndex + 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.location_on_rounded, color: color, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(eyebrow, style: DriverUi.eyebrow(color: color)),
                const SizedBox(height: 2),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DriverUi.poppins(14.5),
                ),
                Text(
                  total == 0 ? 'No stops' : 'Stop $position of $total',
                  style: DriverUi.inter(11, color: DriverColors.muted),
                ),
                if (state == 'operating')
                  Text(
                    _trip.followingStop != null
                        ? 'Next: ${_trip.followingStop!.routeName}'
                        : 'Final stop',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DriverUi.inter(
                      11,
                      weight: FontWeight.w600,
                      color: color,
                    ),
                  ),
              ],
            ),
          ),
          // Real distance / ETA to the next stop.
          if (state == 'operating')
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _trip.etaValue,
                  style: DriverUi.poppins(
                    26,
                    weight: FontWeight.w800,
                    color: color,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _trip.etaCaption,
                  style: DriverUi.inter(10.5, color: DriverColors.muted),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ============================================================
  // METRICS
  // ============================================================

  Widget _buildMetrics(String state) {
    final op = _trip.displayedOperation;
    final schedule = _schedule.selected.value;

    final int capacity = op?.capacity ?? schedule?.bus?.capacity ?? 0;
    final int seats = op?.seatsAvailable ?? capacity;

    // Trips today: completed ones, plus the one running now.
    final int tripsDone = schedule?.tripsCompletedToday ?? 0;
    final int tripNo = state == 'operating' ? tripsDone + 1 : tripsDone;

    // On time = within 5 min of the schedule start (early or late).
    final int? delay = _trip.startDelayMinutes;
    final Color onTimeColor = delay == null
        ? DriverColors.muted
        : delay.abs() <= DriverTripController.onTimeMarginMinutes
            ? DriverColors.success
            : delay > 0
                ? DriverColors.warning
                : DriverColors.routeBlue;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildMetric(
                label: 'On-Time Status',
                value: _trip.onTimeLabel,
                note: _trip.onTimeNote,
                color: onTimeColor,
                icon: Icons.schedule_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetric(
                label: 'Passengers',
                value: '${_trip.passengers}',
                note: '$seats of $capacity seats free',
                color: DriverColors.routeBlue,
                icon: Icons.groups_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildMetric(
                label: 'Speed',
                value: _location.speedLabel,
                note: _location.locationActive.value
                    ? 'current speed'
                    : 'location sharing off',
                color: DriverColors.primary,
                icon: Icons.speed_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetric(
                label: 'Trip No.',
                value: '$tripNo',
                note: "today's trips",
                color: DriverColors.purple,
                icon: Icons.confirmation_number_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetric({
    required String label,
    required String value,
    required String note,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: DriverUi.card(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DriverUi.inter(11, color: DriverColors.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: DriverUi.poppins(17, weight: FontWeight.w800, color: color),
          ),
          Text(
            note,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DriverUi.inter(10.5, color: DriverColors.muted),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // UPCOMING STOPS
  // ============================================================

  Widget _buildUpcoming(String state) {
    final stops = _schedule.stops;

    // Ready: all stops. Operating: stops after the current one.
    final int from = state == 'operating'
        ? _trip.currentStopIndex + 1
        : state == 'completed'
            ? stops.length
            : 0;

    final upcoming = stops.sublist(from > stops.length ? stops.length : from);

    if (upcoming.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: DriverUi.card(),
        child: Text(
          state == 'completed'
              ? 'All stops completed.'
              : 'No more stops after this one.',
          style: DriverUi.inter(12, color: DriverColors.muted),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: DriverUi.card(),
      child: Column(
        children: List.generate(upcoming.length, (index) {
          final stop = upcoming[index];
          final int number = from + index + 1;

          return Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: index == upcoming.length - 1
                  ? null
                  : const Border(
                      bottom: BorderSide(color: DriverColors.background),
                    ),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: DriverColors.background,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '$number',
                    style: DriverUi.inter(
                      11.5,
                      weight: FontWeight.w700,
                      color: DriverColors.text,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    stop.routeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DriverUi.inter(
                      12.5,
                      weight: FontWeight.w600,
                      color: DriverColors.navy,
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
  // BUS STATUS
  // ============================================================

  Widget _buildBusStatus(String state) {
    final bool live = _location.locationActive.value;

    final String badge = state == 'operating'
        ? 'On route'
        : state == 'completed'
            ? 'Trip ended'
            : 'At depot';

    final Color liveColor = live ? DriverColors.live : DriverColors.muted;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: DriverUi.card(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Bus Status', style: DriverUi.poppins(13)),
                    const SizedBox(width: 8),
                    DriverBadge(text: badge, color: DriverColors.routeBlue),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  // Plan vs actual: the trip's bus once started.
                  '${_trip.currentBusLabel} · ${_trip.currentBusNote}',
                  style: DriverUi.inter(11.5, color: DriverColors.muted),
                ),
              ],
            ),
          ),
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: liveColor,
              shape: BoxShape.circle,
              boxShadow: live
                  ? [
                      BoxShadow(
                        color: liveColor.withOpacity(0.45),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            live ? 'Live' : 'GPS off',
            style: DriverUi.inter(
              11,
              weight: FontWeight.w600,
              color: liveColor,
            ),
          ),
        ],
      ),
    );
  }
}

// Driver controllers used by this file (registered by the /driver-home route).
DriverScheduleController get _schedule => Get.find<DriverScheduleController>();
DriverTripController get _trip => Get.find<DriverTripController>();
DriverLocationController get _location => Get.find<DriverLocationController>();
