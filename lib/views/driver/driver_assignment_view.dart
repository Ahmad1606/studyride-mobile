import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../controllers/driver/driver_schedule_controller.dart';
import '../../controllers/driver/driver_trip_controller.dart';
import '../../models/driver_schedule_model.dart';
import '../../widgets/driver/driver_ui.dart';
import 'assigned_bus_view.dart';
import 'assigned_route_view.dart';
import 'operation_status_view.dart';

/// Driver Assignment tab (driver design spec, section 3),
/// plus "My Schedules": every schedule assigned to this driver.
class DriverAssignmentView extends StatelessWidget {
  /// Switches the bottom-navigation tab (2 = Operation).
  final ValueChanged<int> onNavigate;

  const DriverAssignmentView({
    super.key,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {

    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: _trip.refreshAll,
      child: Obx(() {
        final schedule = _schedule.selected.value;

        return ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _buildHeader(schedule),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: _buildBody(schedule),
            ),
          ],
        );
      }),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader(DriverScheduleModel? schedule) {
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
      child: schedule == null
          ? Text(
              'My Assignment',
              style: AppTheme.heading(20, color: Colors.white),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  !schedule.isAssigned
                      ? 'COVERING · TODAY'
                      : schedule.isToday
                          ? "TODAY'S ASSIGNMENT"
                          : 'ASSIGNMENT · ${schedule.day.toUpperCase()}',
                  style: AppTheme.eyebrow(color: AppTheme.primaryColor),
                ),
                const SizedBox(height: 6),
                Text(
                  _trip.currentBusLabel,
                  style: AppTheme.heading(
                    24,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  schedule.isToday
                      ? DriverUi.fullDate(DateTime.now())
                      : 'Every ${schedule.day}',
                  style: AppTheme.body(
                    11.5,
                    color: Colors.white.withOpacity(0.55),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    DriverBadge(
                      text: schedule.scheduleCode,
                      color: AppTheme.infoColor,
                      onDark: true,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        schedule.scheduleName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          12.5,
                          weight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildShiftBand(schedule),
              ],
            ),
    );
  }

  Widget _buildShiftBand(DriverScheduleModel schedule) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildShiftTime('Shift start', schedule.startLabel),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 2,
                    color: AppTheme.primaryColor.withOpacity(0.6),
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryColor,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 2,
                    color: AppTheme.primaryColor.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _buildShiftTime('Shift end', schedule.endLabel),
          const SizedBox(width: 16),
          Column(
            children: [
              Text(
                '${schedule.tripsCompletedToday}',
                style: AppTheme.heading(
                  18,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                'Trips done',
                style: AppTheme.body(
                  9.5,
                  color: Colors.white.withOpacity(0.50),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShiftTime(String label, String time) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          time,
          style: AppTheme.heading(
            18,
            weight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: AppTheme.body(
            9.5,
            color: Colors.white.withOpacity(0.50),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // BODY
  // ============================================================

  Widget _buildBody(
    DriverScheduleModel? schedule,
  ) {
    if (_schedule.isLoading.value && !_schedule.hasSchedules) {
      return const DriverLoadingCard();
    }

    if (_schedule.errorMessage.value != null && !_schedule.hasSchedules) {
      return DriverMessageCard(
        icon: Icons.wifi_off_rounded,
        title: 'Unable to load your assignment',
        message: _schedule.errorMessage.value!,
        actionLabel: 'Try again',
        onAction: _trip.refreshAll,
        color: AppTheme.errorColor,
      );
    }

    if (schedule == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DriverMessageCard(
            icon: Icons.event_busy_rounded,
            title: 'No schedule assigned',
            message: 'You can still cover one of today\'s trips below.',
          ),
          const SizedBox(height: 16),
          _buildTodayTrips(null),
        ],
      );
    }

    final stops = _schedule.stops;
    final stop = _trip.nextStop;
    final int completed = _trip.completedStops;
    final int remaining = stops.length - completed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stop != null) ...[
          _buildCurrentStop(stop),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            Expanded(
              child: _buildMetric(
                label: 'Completed',
                value: '$completed',
                unit: 'stops',
                color: AppTheme.successColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetric(
                label: 'Remaining',
                value: '$remaining',
                unit: 'stops',
                color: AppTheme.warningColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetric(
                label: 'First Trip',
                value: schedule.startLabel,
                unit: 'departure',
                color: AppTheme.infoColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const DriverSectionTitle('My Assignment'),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildAssignmentLink(
                icon: Icons.directions_bus_rounded,
                title: _trip.currentBusLabel,
                subtitle: _trip.currentBusNote,
                action: 'Details →',
                color: AppTheme.primaryColor,
                onTap: () => Get.to(() => const AssignedBusView()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildAssignmentLink(
                icon: Icons.alt_route_rounded,
                title: schedule.scheduleCode,
                subtitle: schedule.scheduleName,
                action: 'View map →',
                color: AppTheme.infoColor,
                onTap: () => Get.to(() => const AssignedRouteView()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DriverSectionTitle(
          'Stop Sequence',
          trailing: _schedule.isDetailLoading.value
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.primaryColor,
                  ),
                )
              : Text(
                  '${stops.length} stops',
                  style: AppTheme.body(11.5, color: AppTheme.mutedColor),
                ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.card(),
          child: DriverStopTimeline(
            stops: stops,
            currentIndex: _trip.currentStopIndex,
          ),
        ),
        const SizedBox(height: 16),
        DriverSectionTitle(
          'My Schedules',
          trailing: Text(
            '${_schedule.schedules.length} assigned',
            style: AppTheme.body(11.5, color: AppTheme.mutedColor),
          ),
        ),
        const SizedBox(height: 10),
        ..._schedule.schedules.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildScheduleCard(
              item,
              item.scheduleId == schedule.scheduleId,
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildTodayTrips(schedule),
      ],
    );
  }

  // ============================================================
  // CURRENT STOP CALLOUT
  // ============================================================

  Widget _buildCurrentStop(DriverStopModel stop) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // Becomes CURRENT STOP once a trip is running (Step 3).
                  _trip.operationState == 'operating'
                      ? 'CURRENT STOP'
                      : 'NEXT STOP',
                  style: AppTheme.eyebrow(color: AppTheme.primaryColor),
                ),
                const SizedBox(height: 2),
                Text(
                  stop.routeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.heading(14),
                ),
                Text(
                  'Stop ${_trip.currentStopIndex + 1} of ${_schedule.stops.length}',
                  style: AppTheme.body(11, color: AppTheme.mutedColor),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => Get.to(() => const OperationStatusView()),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Status',
                style: AppTheme.body(
                  12,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // METRICS
  // ============================================================

  Widget _buildMetric({
    required String label,
    required String value,
    required String unit,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.card(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(10, color: AppTheme.mutedColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTheme.heading(17, weight: FontWeight.w800, color: color),
          ),
          Text(
            unit,
            style: AppTheme.body(10, color: AppTheme.mutedColor),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // MY ASSIGNMENT LINKS
  // ============================================================

  Widget _buildAssignmentLink({
    required IconData icon,
    required String title,
    required String subtitle,
    required String action,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: AppTheme.card(radius: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.heading(13.5),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(11, color: AppTheme.mutedColor),
            ),
            const SizedBox(height: 8),
            Text(
              action,
              style: AppTheme.body(
                11.5,
                weight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MY SCHEDULES
  // ============================================================

  Widget _buildScheduleCard(
    DriverScheduleModel item,
    bool isSelected,
  ) {
    return GestureDetector(
      onTap: () => _schedule.selectSchedule(item),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.transparent,
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(23, 37, 58, 0.07),
              blurRadius: 12,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.infoColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                item.scheduleCode,
                style: AppTheme.heading(
                  12.5,
                  color: AppTheme.infoColor,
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
                      Flexible(
                        child: Text(
                          item.scheduleName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.heading(13),
                        ),
                      ),
                      if (item.isToday) ...[
                        const SizedBox(width: 6),
                        const DriverBadge(
                          text: 'Today',
                          color: AppTheme.successColor,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.day} · ${item.startLabel} – ${item.endLabel}',
                    style: AppTheme.body(11, color: AppTheme.textColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.plateLabel} · ${item.stopCount} stops',
                    style: AppTheme.body(10.5, color: AppTheme.mutedColor),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.chevron_right_rounded,
              color: isSelected ? AppTheme.primaryColor : AppTheme.mutedColor,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
  // ============================================================
  // TODAY'S TRIPS (start an assigned trip or cover any other)
  // ============================================================

  Widget _buildTodayTrips(
    DriverScheduleModel? current,
  ) {
    final items = _schedule.todaySchedules;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DriverSectionTitle(
          "Today's Trips",
          trailing: Text(
            '${_schedule.freeBuses.value} buses free',
            style: AppTheme.body(11.5, color: AppTheme.mutedColor),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Assigned or not, you can run any of these. You choose the bus at Start Trip.',
          style: AppTheme.body(11.5, color: AppTheme.mutedColor, height: 1.4),
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          const DriverMessageCard(
            icon: Icons.event_available_rounded,
            title: 'No trips today',
            message:
                'There are no active schedules for today. Pull down to refresh.',
          )
        else
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildTodayCard(
                item,
                item.scheduleId == current?.scheduleId,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTodayCard(
    DriverScheduleModel item,
    bool isSelected,
  ) {
    final Color timeColor = switch (item.timeStatus) {
      'Due' => AppTheme.successColor,
      'Upcoming' => AppTheme.infoColor,
      _ => AppTheme.mutedColor,
    };

    final String? note = item.myTripRunning
        ? 'Your trip is running'
        : (!item.canStart ? item.reason : null);

    return GestureDetector(
      onTap: () {
        if (_schedule.selectSchedule(item)) {
          onNavigate(2);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.transparent,
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(23, 37, 58, 0.07),
              blurRadius: 12,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            SizedBox(
              width: 58,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.startLabel,
                    style: AppTheme.heading(15, weight: FontWeight.w800),
                  ),
                  Text(
                    item.endLabel,
                    style: AppTheme.body(11, color: AppTheme.mutedColor),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      DriverBadge(
                        text: item.isAssigned ? 'Assigned' : 'Cover',
                        color: item.isAssigned
                            ? AppTheme.primaryColor
                            : AppTheme.warningColor,
                      ),
                      if (item.timeStatus != null)
                        DriverBadge(text: item.timeStatus!, color: timeColor),
                      if (item.runningCount > 0)
                        DriverBadge(
                          text: '${item.runningCount} running',
                          color: AppTheme.successColor,
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${item.busLabel} · ${item.stopCount} stops',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      11.5,
                      weight: FontWeight.w600,
                      color: AppTheme.darkColor,
                    ),
                  ),
                  if (note != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        10.5,
                        color: item.myTripRunning
                            ? AppTheme.successColor
                            : AppTheme.errorColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.chevron_right_rounded,
              color: isSelected ? AppTheme.primaryColor : AppTheme.mutedColor,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// Driver controllers used by this file (registered by the /driver-home route).
DriverScheduleController get _schedule => Get.find<DriverScheduleController>();
DriverTripController get _trip => Get.find<DriverTripController>();
