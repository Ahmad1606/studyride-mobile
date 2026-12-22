import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/common/announcement_controller.dart';
import '../common/announcements_view.dart';
import '../../controllers/common/auth_controller.dart';
import '../../controllers/driver/driver_controller.dart';
import '../../widgets/driver/driver_placeholders.dart';
import '../../models/driver_schedule_model.dart';
import '../../widgets/driver/driver_ui.dart';
import 'assigned_bus_view.dart';
import 'assigned_route_view.dart';
import 'location_sharing_view.dart';

/// Driver Home tab (driver design spec, section 2).
class DriverHomeView extends StatelessWidget {
  /// Switches the bottom-navigation tab (1 Assignment, 2 Operation).
  final ValueChanged<int> onNavigate;

  const DriverHomeView({
    super.key,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final DriverController controller = Get.find<DriverController>();

    // Real announcements (refresh every 2 minutes).
    final AnnouncementController announcements = AnnouncementController.to;

    return RefreshIndicator(
      color: DriverColors.primary,
      onRefresh: () async {
        await Future.wait([
          controller.refreshAll(),
          announcements.fetch(silent: true),
        ]);
      },
      child: ListView(
        padding: EdgeInsets.zero,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Obx(() => _buildHeader(controller)),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Obx(() => _buildBody(controller)),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader(DriverController controller) {
    final AuthController authController = Get.find<AuthController>();
    final user = authController.currentUser.value;

    final String name = user?.userName ?? 'Driver';
    final String employeeId =
        user != null ? DriverUi.employeeId(user.userID) : 'DRV-0000';

    final String opState = controller.operationState.value;
    final bool locationOn = controller.locationActive.value;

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
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DriverBadge(
                      text: 'DRIVER',
                      color: DriverColors.primary,
                      onDark: true,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      DriverUi.greeting(),
                      style: DriverUi.inter(
                        12,
                        color: Colors.white.withOpacity(0.55),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DriverUi.poppins(
                        19,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$employeeId · ${DriverPlaceholders.department}',
                      style: DriverUi.inter(
                        11.5,
                        color: Colors.white.withOpacity(0.40),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Dot when there is an unseen announcement; opens the list.
              const AnnouncementBell(),
              const SizedBox(width: 8),
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: DriverUi.primaryGradient,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  DriverUi.initials(name),
                  style: DriverUi.poppins(14, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _buildStatusPill(
                  label: 'Operation',
                  value: DriverUi.operationLabel(opState),
                  color: DriverUi.operationColor(opState),
                  onTap: () => onNavigate(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatusPill(
                  label: 'Location',
                  value: locationOn ? 'Sharing' : 'Inactive',
                  color: locationOn ? DriverColors.live : DriverColors.muted,
                  onTap: () => Get.to(() => const LocationSharingView()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill({
    required String label,
    required String value,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: color.withOpacity(0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DriverUi.inter(
                      11.5,
                      weight: FontWeight.w700,
                      color: color == DriverColors.muted
                          ? Colors.white.withOpacity(0.75)
                          : color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: DriverUi.inter(
                9.5,
                color: Colors.white.withOpacity(0.50),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BODY
  // ============================================================

  Widget _buildBody(DriverController controller) {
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

    final schedule = controller.selected.value;

    if (schedule == null) {
      return DriverMessageCard(
        icon: Icons.event_busy_rounded,
        title: 'No schedule assigned',
        message:
            'You can still cover one of today\'s trips. Pull down to refresh.',
        actionLabel: 'See today\'s trips',
        onAction: () async => onNavigate(1),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // "Arrived at ...?" (bus within 50 m of the next stop).
        if (controller.showArrivalPrompt) ...[
          DriverArrivalCard(
            stopName: controller.arrivalLabel,
            busy: controller.isOperationBusy.value,
            onConfirm: controller.confirmArrival,
            onDismiss: controller.dismissArrival,
          ),
          const SizedBox(height: 16),
        ],
        _buildAssignmentCard(schedule),
        const SizedBox(height: 16),
        const DriverSectionTitle('Quick Actions'),
        const SizedBox(height: 10),
        _buildQuickActions(controller, schedule),
        const SizedBox(height: 16),
        DriverSectionTitle(
          'Announcements',
          trailing: GestureDetector(
            onTap: () => Get.to(() => const AnnouncementsView()),
            child: Text(
              'View all',
              style: DriverUi.inter(
                12.5,
                weight: FontWeight.w600,
                color: DriverColors.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _buildAnnouncements(),
        const SizedBox(height: 16),
        const DriverSectionTitle("Today's Performance"),
        const SizedBox(height: 10),
        _buildPerformance(controller, schedule),
        const SizedBox(height: 16),
        _buildNextStop(controller, schedule),
        const SizedBox(height: 16),
        const DriverSectionTitle('Recent Trips'),
        const SizedBox(height: 10),
        _buildRecentTrips(controller),
      ],
    );
  }

  // ============================================================
  // TODAY'S ASSIGNMENT
  // ============================================================

  /// Top 3 live announcements (Everyone, Bus Drivers, or this driver only).
  Widget _buildAnnouncements() {
    final items = AnnouncementController.to.top;

    if (items.isEmpty) {
      return const AnnouncementEmptyCard();
    }

    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          AnnouncementCard(announcement: items[i]),
        ],
      ],
    );
  }

  Widget _buildAssignmentCard(DriverScheduleModel schedule) {
    final double progress = schedule.shiftProgress;

    return GestureDetector(
      onTap: () => onNavigate(1),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: DriverColors.navy,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(23, 37, 58, 0.18),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    !schedule.isAssigned
                        ? 'COVERING · TODAY'
                        : schedule.isToday
                            ? "TODAY'S ASSIGNMENT"
                            : 'NEXT ASSIGNMENT · ${schedule.day.toUpperCase()}',
                    style: DriverUi.eyebrow(color: DriverColors.primary),
                  ),
                ),
                DriverBadge(
                  text: schedule.scheduleCode,
                  color: DriverColors.routeBlue,
                  onDark: true,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              Get.find<DriverController>().currentBusLabel,
              style: DriverUi.poppins(
                22,
                weight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              schedule.scheduleName,
              style: DriverUi.inter(
                12.5,
                color: Colors.white.withOpacity(0.60),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _buildDarkPanel(
                    'Shift',
                    '${schedule.startLabel} – ${schedule.endLabel}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildDarkPanel(
                    'Trips today',
                    '${schedule.tripsCompletedToday} completed',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'Shift progress',
                  style: DriverUi.inter(
                    10.5,
                    color: Colors.white.withOpacity(0.55),
                  ),
                ),
                const Spacer(),
                Text(
                  '${(progress * 100).round()}%',
                  style: DriverUi.inter(
                    11,
                    weight: FontWeight.w700,
                    color: DriverColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            DriverProgressBar(value: progress, onDark: true),
          ],
        ),
      ),
    );
  }

  Widget _buildDarkPanel(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: DriverUi.inter(
              10,
              color: Colors.white.withOpacity(0.50),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DriverUi.poppins(13.5, color: Colors.white),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // QUICK ACTIONS
  // ============================================================

  Widget _buildQuickActions(
    DriverController controller,
    DriverScheduleModel schedule,
  ) {
    final String opState = controller.operationState.value;
    final bool locationOn = controller.locationActive.value;

    final String opText = opState == 'operating'
        ? 'In progress'
        : opState == 'completed'
            ? 'Completed'
            : 'Ready to go';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                icon: Icons.directions_bus_rounded,
                title: 'Bus Details',
                subtitle: controller.currentBusLabel,
                accent: DriverColors.primary,
                onTap: () => Get.to(() => const AssignedBusView()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                icon: Icons.alt_route_rounded,
                title: 'My Route',
                subtitle: schedule.scheduleName,
                accent: DriverColors.routeBlue,
                onTap: () => Get.to(() => const AssignedRouteView()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                icon: Icons.play_circle_outline_rounded,
                title: 'Operation',
                subtitle: opText,
                accent: DriverColors.warning,
                onTap: () => onNavigate(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                icon: locationOn
                    ? Icons.my_location_rounded
                    : Icons.location_off_rounded,
                title: 'Location',
                subtitle: locationOn ? 'Sharing' : 'Not sharing',
                accent: locationOn ? DriverColors.live : DriverColors.muted,
                onTap: () => Get.to(() => const LocationSharingView()),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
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
                color: accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: accent),
            ),
            const SizedBox(height: 10),
            Text(title, style: DriverUi.poppins(13)),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DriverUi.inter(11, color: DriverColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // TODAY'S PERFORMANCE
  // ============================================================

  Widget _buildPerformance(
    DriverController controller,
    DriverScheduleModel schedule,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: DriverUi.card(),
      child: Row(
        children: [
          // All trips this driver completed today (assigned + covering).
          _buildStat(
            '${controller.tripSummary.value?.tripsToday ?? schedule.tripsCompletedToday}',
            'Trips',
          ),
          // Students checked in on the current (or just completed) trip.
          _buildStat('${controller.passengers}', 'Passengers'),
          // Completed trips today that started within 5 min of the schedule.
          _buildStat(
            controller.tripSummary.value?.onTimeTodayLabel ?? '-',
            'On Time',
          ),
          // Average student rating on this driver's trips.
          _buildStat(
            controller.tripSummary.value?.ratingLabel ?? '-',
            'Rating',
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: DriverUi.poppins(16, weight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: DriverUi.inter(9.5, color: DriverColors.muted),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // NEXT STOP
  // ============================================================

  Widget _buildNextStop(
    DriverController controller,
    DriverScheduleModel schedule,
  ) {
    final String state = controller.operationState.value;
    final int total = controller.stops.length;
    final int completed = controller.completedStops;

    // Trip finished: every stop done.
    if (state == 'completed' && total > 0) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: DriverUi.card(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TRIP COMPLETED',
              style: DriverUi.eyebrow(color: DriverColors.success),
            ),
            const SizedBox(height: 4),
            Text(
              controller.stops.last.routeName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DriverUi.poppins(15),
            ),
            const SizedBox(height: 2),
            Text(
              'Finished at ${controller.displayedOperation?.endLabel ?? '--:--'}',
              style: DriverUi.inter(11.5, color: DriverColors.muted),
            ),
            const SizedBox(height: 14),
            const DriverProgressBar(
              value: 1,
              gradient: LinearGradient(
                colors: [DriverColors.success, Color(0xFF047857)],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$total of $total stops completed',
              style: DriverUi.inter(11, color: DriverColors.muted),
            ),
          ],
        ),
      );
    }

    final stop = controller.nextStop;

    if (stop == null) {
      return DriverMessageCard(
        icon: Icons.location_off_outlined,
        title: controller.isDetailLoading.value
            ? 'Loading stops...'
            : 'No stops set',
        message: controller.isDetailLoading.value
            ? 'Fetching the stop sequence for this schedule.'
            : 'This schedule has no stops yet. Ask the admin to add them in Manage Bus Route.',
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: DriverUi.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state == 'operating' ? 'CURRENT STOP' : 'NEXT STOP',
                      style: DriverUi.eyebrow(
                        color: state == 'operating'
                            ? DriverColors.warning
                            : DriverColors.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stop.routeName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: DriverUi.poppins(15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state == 'operating'
                          ? 'Stop ${controller.currentStopIndex + 1} of $total · '
                              'Started ${controller.displayedOperation?.startLabel ?? '--:--'}'
                          : 'Stop ${controller.currentStopIndex + 1} of $total · '
                              'First trip ${schedule.startLabel}',
                      style: DriverUi.inter(11.5, color: DriverColors.muted),
                    ),
                    if (state == 'operating') ...[
                      const SizedBox(height: 2),
                      Text(
                        controller.followingStop != null
                            ? 'Next: ${controller.followingStop!.routeName}'
                            : 'Final stop',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DriverUi.inter(
                          11.5,
                          weight: FontWeight.w600,
                          color: DriverColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Real distance / ETA to the next stop (only during a trip).
              if (state == 'operating') ...[
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      controller.etaValue,
                      style: DriverUi.poppins(
                        28,
                        weight: FontWeight.w800,
                        color: DriverColors.primary,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      controller.etaCaption,
                      style: DriverUi.inter(10.5, color: DriverColors.muted),
                    ),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          DriverProgressBar(value: total == 0 ? 0 : completed / total),
          const SizedBox(height: 6),
          Text(
            '$completed of $total stops completed',
            style: DriverUi.inter(11, color: DriverColors.muted),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RECENT TRIPS (real data in Step 5)
  // ============================================================

  Widget _buildRecentTrips(DriverController controller) {
    final trips = controller.recentTrips.take(3).toList();

    if (trips.isNotEmpty) {
      return DriverTripList(trips: trips);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: DriverUi.card(),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: DriverColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.history_rounded,
              size: 18,
              color: DriverColors.muted,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your completed trips will appear here.',
              style: DriverUi.inter(12, color: DriverColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
