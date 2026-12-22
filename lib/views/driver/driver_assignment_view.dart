import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/driver/driver_controller.dart';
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
    final DriverController controller = Get.find<DriverController>();

    return RefreshIndicator(
      color: DriverColors.primary,
      onRefresh: controller.refreshAll,
      child: Obx(() {
        final schedule = controller.selected.value;

        return ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _buildHeader(schedule),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: _buildBody(controller, schedule),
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
              style: DriverUi.poppins(20, color: Colors.white),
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
                  style: DriverUi.eyebrow(color: DriverColors.primary),
                ),
                const SizedBox(height: 6),
                Text(
                  Get.find<DriverController>().currentBusLabel,
                  style: DriverUi.poppins(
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
                  style: DriverUi.inter(
                    11.5,
                    color: Colors.white.withOpacity(0.55),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    DriverBadge(
                      text: schedule.scheduleCode,
                      color: DriverColors.routeBlue,
                      onDark: true,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        schedule.scheduleName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DriverUi.inter(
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
                    color: DriverColors.primary.withOpacity(0.6),
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: DriverColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 2,
                    color: DriverColors.primary.withOpacity(0.6),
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
                style: DriverUi.poppins(
                  18,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                'Trips done',
                style: DriverUi.inter(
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
          style: DriverUi.poppins(
            18,
            weight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: DriverUi.inter(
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
    DriverController controller,
    DriverScheduleModel? schedule,
  ) {
    if (controller.isLoading.value && !controller.hasSchedules) {
      return const DriverLoadingCard();
    }

    if (controller.errorMessage.value != null && !controller.hasSchedules) {
      return DriverMessageCard(
        icon: Icons.wifi_off_rounded,
        title: 'Unable to load your assignment',
        message: controller.errorMessage.value!,
        actionLabel: 'Try again',
        onAction: controller.refreshAll,
        color: DriverColors.error,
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
          _buildTodayTrips(controller, null),
        ],
      );
    }

    final stops = controller.stops;
    final stop = controller.nextStop;
    final int completed = controller.completedStops;
    final int remaining = stops.length - completed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stop != null) ...[
          _buildCurrentStop(controller, stop),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            Expanded(
              child: _buildMetric(
                label: 'Completed',
                value: '$completed',
                unit: 'stops',
                color: DriverColors.success,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetric(
                label: 'Remaining',
                value: '$remaining',
                unit: 'stops',
                color: DriverColors.warning,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetric(
                label: 'First Trip',
                value: schedule.startLabel,
                unit: 'departure',
                color: DriverColors.routeBlue,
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
                title: controller.currentBusLabel,
                subtitle: controller.currentBusNote,
                action: 'Details →',
                color: DriverColors.primary,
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
                color: DriverColors.routeBlue,
                onTap: () => Get.to(() => const AssignedRouteView()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DriverSectionTitle(
          'Stop Sequence',
          trailing: controller.isDetailLoading.value
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: DriverColors.primary,
                  ),
                )
              : Text(
                  '${stops.length} stops',
                  style: DriverUi.inter(11.5, color: DriverColors.muted),
                ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: DriverUi.card(),
          child: DriverStopTimeline(
            stops: stops,
            currentIndex: controller.currentStopIndex,
          ),
        ),
        const SizedBox(height: 16),
        DriverSectionTitle(
          'My Schedules',
          trailing: Text(
            '${controller.schedules.length} assigned',
            style: DriverUi.inter(11.5, color: DriverColors.muted),
          ),
        ),
        const SizedBox(height: 10),
        ...controller.schedules.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildScheduleCard(
              controller,
              item,
              item.scheduleId == schedule.scheduleId,
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildTodayTrips(controller, schedule),
      ],
    );
  }

  // ============================================================
  // CURRENT STOP CALLOUT
  // ============================================================

  Widget _buildCurrentStop(DriverController controller, DriverStopModel stop) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DriverColors.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: DriverColors.primary.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: DriverColors.primary,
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
                  controller.operationState.value == 'operating'
                      ? 'CURRENT STOP'
                      : 'NEXT STOP',
                  style: DriverUi.eyebrow(color: DriverColors.primary),
                ),
                const SizedBox(height: 2),
                Text(
                  stop.routeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DriverUi.poppins(14),
                ),
                Text(
                  'Stop ${controller.currentStopIndex + 1} of ${controller.stops.length}',
                  style: DriverUi.inter(11, color: DriverColors.muted),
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
                color: DriverColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Status',
                style: DriverUi.inter(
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
      decoration: DriverUi.card(radius: 18),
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
                  style: DriverUi.inter(10, color: DriverColors.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: DriverUi.poppins(17, weight: FontWeight.w800, color: color),
          ),
          Text(
            unit,
            style: DriverUi.inter(10, color: DriverColors.muted),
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
        decoration: DriverUi.card(radius: 20),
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
              style: DriverUi.poppins(13.5),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DriverUi.inter(11, color: DriverColors.muted),
            ),
            const SizedBox(height: 8),
            Text(
              action,
              style: DriverUi.inter(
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
    DriverController controller,
    DriverScheduleModel item,
    bool isSelected,
  ) {
    return GestureDetector(
      onTap: () => controller.selectSchedule(item),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? DriverColors.primary : Colors.transparent,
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
                color: DriverColors.routeBlue.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                item.scheduleCode,
                style: DriverUi.poppins(
                  12.5,
                  color: DriverColors.routeBlue,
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
                          style: DriverUi.poppins(13),
                        ),
                      ),
                      if (item.isToday) ...[
                        const SizedBox(width: 6),
                        const DriverBadge(
                          text: 'Today',
                          color: DriverColors.success,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.day} · ${item.startLabel} – ${item.endLabel}',
                    style: DriverUi.inter(11, color: DriverColors.text),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.plateLabel} · ${item.stopCount} stops',
                    style: DriverUi.inter(10.5, color: DriverColors.muted),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.chevron_right_rounded,
              color: isSelected ? DriverColors.primary : DriverColors.muted,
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
    DriverController controller,
    DriverScheduleModel? current,
  ) {
    final items = controller.todaySchedules;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DriverSectionTitle(
          "Today's Trips",
          trailing: Text(
            '${controller.freeBuses.value} buses free',
            style: DriverUi.inter(11.5, color: DriverColors.muted),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Assigned or not, you can run any of these. You choose the bus at Start Trip.',
          style: DriverUi.inter(11.5, color: DriverColors.muted, height: 1.4),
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
                controller,
                item,
                item.scheduleId == current?.scheduleId,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTodayCard(
    DriverController controller,
    DriverScheduleModel item,
    bool isSelected,
  ) {
    final Color timeColor = switch (item.timeStatus) {
      'Due' => DriverColors.success,
      'Upcoming' => DriverColors.routeBlue,
      _ => DriverColors.muted,
    };

    final String? note = item.myTripRunning
        ? 'Your trip is running'
        : (!item.canStart ? item.reason : null);

    return GestureDetector(
      onTap: () {
        if (controller.selectSchedule(item)) {
          onNavigate(2);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? DriverColors.primary : Colors.transparent,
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
                    style: DriverUi.poppins(15, weight: FontWeight.w800),
                  ),
                  Text(
                    item.endLabel,
                    style: DriverUi.inter(11, color: DriverColors.muted),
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
                            ? DriverColors.primary
                            : DriverColors.warning,
                      ),
                      if (item.timeStatus != null)
                        DriverBadge(text: item.timeStatus!, color: timeColor),
                      if (item.runningCount > 0)
                        DriverBadge(
                          text: '${item.runningCount} running',
                          color: DriverColors.success,
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${item.busLabel} · ${item.stopCount} stops',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DriverUi.inter(
                      11.5,
                      weight: FontWeight.w600,
                      color: DriverColors.navy,
                    ),
                  ),
                  if (note != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: DriverUi.inter(
                        10.5,
                        color: item.myTripRunning
                            ? DriverColors.success
                            : DriverColors.error,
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
              color: isSelected ? DriverColors.primary : DriverColors.muted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
