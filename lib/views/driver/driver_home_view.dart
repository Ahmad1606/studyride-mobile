import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../controllers/common/announcement_controller.dart';
import '../common/announcements_view.dart';
import '../../controllers/common/auth_controller.dart';
import '../../controllers/driver/driver_history_controller.dart';
import '../../controllers/driver/driver_location_controller.dart';
import '../../controllers/driver/driver_schedule_controller.dart';
import '../../controllers/driver/driver_trip_controller.dart';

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

    // Real announcements (refresh every 2 minutes).
    final AnnouncementController announcements = AnnouncementController.to;

    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: () async {
        await Future.wait([
          _trip.refreshAll(),
          announcements.fetch(silent: true),
        ]);
      },
      child: ListView(
        padding: EdgeInsets.zero,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Obx(() => _buildHeader()),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Obx(() => _buildBody()),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader() {
    final AuthController authController = Get.find<AuthController>();
    final user = authController.currentUser.value;

    final String name = user?.userName ?? 'Driver';
    final String employeeId =
        user != null ? DriverUi.employeeId(user.userID) : 'DRV-0000';

    final String opState = _trip.operationState;
    final bool locationOn = _location.locationActive.value;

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
                      color: AppTheme.primaryColor,
                      onDark: true,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      DriverUi.greeting(),
                      style: AppTheme.body(
                        12,
                        color: Colors.white.withOpacity(0.55),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.heading(
                        19,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$employeeId · Bus Driver',
                      style: AppTheme.body(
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
                  style: AppTheme.heading(14, color: Colors.white),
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
                  color: locationOn ? AppTheme.liveDotColor : AppTheme.mutedColor,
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
                    style: AppTheme.body(
                      11.5,
                      weight: FontWeight.w700,
                      color: color == AppTheme.mutedColor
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
              style: AppTheme.body(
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

  Widget _buildBody() {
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

    final schedule = _schedule.selected.value;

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
        if (_trip.showArrivalPrompt) ...[
          DriverArrivalCard(
            stopName: _trip.arrivalLabel,
            busy: _trip.isOperationBusy.value,
            onConfirm: _trip.confirmArrival,
            onDismiss: _trip.dismissArrival,
          ),
          const SizedBox(height: 16),
        ],
        _buildAssignmentCard(schedule),
        const SizedBox(height: 16),
        const DriverSectionTitle('Quick Actions'),
        const SizedBox(height: 10),
        _buildQuickActions(schedule),
        const SizedBox(height: 16),
        DriverSectionTitle(
          'Announcements',
          trailing: GestureDetector(
            onTap: () => Get.to(() => const AnnouncementsView()),
            child: Text(
              'View all',
              style: AppTheme.body(
                12.5,
                weight: FontWeight.w600,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _buildAnnouncements(),
        const SizedBox(height: 16),
        const DriverSectionTitle("Today's Performance"),
        const SizedBox(height: 10),
        _buildPerformance(schedule),
        const SizedBox(height: 16),
        _buildNextStop(schedule),
        const SizedBox(height: 16),
        const DriverSectionTitle('Recent Trips'),
        const SizedBox(height: 10),
        _buildRecentTrips(),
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
          color: AppTheme.darkColor,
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
                    style: AppTheme.eyebrow(color: AppTheme.primaryColor),
                  ),
                ),
                DriverBadge(
                  text: schedule.scheduleCode,
                  color: AppTheme.infoColor,
                  onDark: true,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _trip.currentBusLabel,
              style: AppTheme.heading(
                22,
                weight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              schedule.scheduleName,
              style: AppTheme.body(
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
                  style: AppTheme.body(
                    10.5,
                    color: Colors.white.withOpacity(0.55),
                  ),
                ),
                const Spacer(),
                Text(
                  '${(progress * 100).round()}%',
                  style: AppTheme.body(
                    11,
                    weight: FontWeight.w700,
                    color: AppTheme.primaryColor,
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
            style: AppTheme.body(
              10,
              color: Colors.white.withOpacity(0.50),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.heading(13.5, color: Colors.white),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // QUICK ACTIONS
  // ============================================================

  Widget _buildQuickActions(
    DriverScheduleModel schedule,
  ) {
    final String opState = _trip.operationState;
    final bool locationOn = _location.locationActive.value;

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
                subtitle: _trip.currentBusLabel,
                accent: AppTheme.primaryColor,
                onTap: () => Get.to(() => const AssignedBusView()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                icon: Icons.alt_route_rounded,
                title: 'My Route',
                subtitle: schedule.scheduleName,
                accent: AppTheme.infoColor,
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
                accent: AppTheme.warningColor,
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
                accent: locationOn ? AppTheme.liveDotColor : AppTheme.mutedColor,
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
        decoration: AppTheme.card(radius: 20),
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
            Text(title, style: AppTheme.heading(13)),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(11, color: AppTheme.mutedColor),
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
    DriverScheduleModel schedule,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: AppTheme.card(),
      child: Row(
        children: [
          // All trips this driver completed today (assigned + covering).
          _buildStat(
            '${_history.tripSummary.value?.tripsToday ?? schedule.tripsCompletedToday}',
            'Trips',
          ),
          // Students checked in on the current (or just completed) trip.
          _buildStat('${_trip.passengers}', 'Passengers'),
          // Completed trips today that started within 5 min of the schedule.
          _buildStat(
            _history.tripSummary.value?.onTimeTodayLabel ?? '-',
            'On Time',
          ),
          // Average student rating on this driver's trips.
          _buildStat(
            _history.tripSummary.value?.ratingLabel ?? '-',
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
            style: AppTheme.heading(16, weight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTheme.body(9.5, color: AppTheme.mutedColor),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // NEXT STOP
  // ============================================================

  Widget _buildNextStop(
    DriverScheduleModel schedule,
  ) {
    final String state = _trip.operationState;
    final int total = _schedule.stops.length;
    final int completed = _trip.completedStops;

    // Trip finished: every stop done.
    if (state == 'completed' && total > 0) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: AppTheme.card(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TRIP COMPLETED',
              style: AppTheme.eyebrow(color: AppTheme.successColor),
            ),
            const SizedBox(height: 4),
            Text(
              _schedule.stops.last.routeName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.heading(15),
            ),
            const SizedBox(height: 2),
            Text(
              'Finished at ${_trip.displayedOperation?.endLabel ?? '--:--'}',
              style: AppTheme.body(11.5, color: AppTheme.mutedColor),
            ),
            const SizedBox(height: 14),
            const DriverProgressBar(
              value: 1,
              gradient: LinearGradient(
                colors: [AppTheme.successColor, AppTheme.successDarkColor],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$total of $total stops completed',
              style: AppTheme.body(11, color: AppTheme.mutedColor),
            ),
          ],
        ),
      );
    }

    final stop = _trip.nextStop;

    if (stop == null) {
      return DriverMessageCard(
        icon: Icons.location_off_outlined,
        title: _schedule.isDetailLoading.value
            ? 'Loading stops...'
            : 'No stops set',
        message: _schedule.isDetailLoading.value
            ? 'Fetching the stop sequence for this schedule.'
            : 'This schedule has no stops yet. Ask the admin to add them in Manage Bus Route.',
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.card(),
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
                      style: AppTheme.eyebrow(
                        color: state == 'operating'
                            ? AppTheme.warningColor
                            : AppTheme.mutedColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stop.routeName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.heading(15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state == 'operating'
                          ? 'Stop ${_trip.currentStopIndex + 1} of $total · '
                              'Started ${_trip.displayedOperation?.startLabel ?? '--:--'}'
                          : 'Stop ${_trip.currentStopIndex + 1} of $total · '
                              'First trip ${schedule.startLabel}',
                      style: AppTheme.body(11.5, color: AppTheme.mutedColor),
                    ),
                    if (state == 'operating') ...[
                      const SizedBox(height: 2),
                      Text(
                        _trip.followingStop != null
                            ? 'Next: ${_trip.followingStop!.routeName}'
                            : 'Final stop',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          11.5,
                          weight: FontWeight.w600,
                          color: AppTheme.primaryColor,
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
                      _trip.etaValue,
                      style: AppTheme.heading(
                        28,
                        weight: FontWeight.w800,
                        color: AppTheme.primaryColor,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _trip.etaCaption,
                      style: AppTheme.body(10.5, color: AppTheme.mutedColor),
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
            style: AppTheme.body(11, color: AppTheme.mutedColor),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RECENT TRIPS (real data in Step 5)
  // ============================================================

  Widget _buildRecentTrips() {
    final trips = _history.recentTrips.take(3).toList();

    if (trips.isNotEmpty) {
      return DriverTripList(trips: trips);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.card(),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.history_rounded,
              size: 18,
              color: AppTheme.mutedColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your completed trips will appear here.',
              style: AppTheme.body(12, color: AppTheme.mutedColor),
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
DriverHistoryController get _history => Get.find<DriverHistoryController>();
