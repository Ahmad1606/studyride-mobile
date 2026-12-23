import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../controllers/common/auth_controller.dart';
import '../../controllers/driver/driver_history_controller.dart';
import '../../controllers/driver/driver_trip_controller.dart';
import '../../widgets/driver/driver_ui.dart';

/// Driver Profile tab (driver design spec, section 10).
/// Real: name, ID, email, total trips, passengers, rating, member since,
/// recent trips, on-time rate, hours driven. Placeholder: department.
class DriverProfileView extends StatelessWidget {
  /// Switches the bottom-navigation tab (1 = Assignment).
  final ValueChanged<int> onNavigate;

  const DriverProfileView({
    super.key,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final AuthController authController = Get.find<AuthController>();

    return RefreshIndicator(
      color: DriverColors.primary,
      onRefresh: _history.loadTrips,
      child: Obx(() {
        final user = authController.currentUser.value;
        final summary = _history.tripSummary.value;
        final String name = user?.userName ?? 'Driver';

        return ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _buildHeader(
              name: name,
              employeeId: user != null ? DriverUi.employeeId(user.userID) : '',
              trips: '${summary?.totalTrips ?? 0}',
              passengers: '${summary?.totalPassengers ?? 0}',
              rating: summary?.ratingLabel ?? '-',
            ),
            Transform.translate(
              offset: const Offset(0, -22),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildPerformance(
                  since: summary?.memberSince,
                  onTime: summary?.onTimeRateLabel ?? '-',
                  hours: summary?.hoursLabel ?? '-',
                  rating: summary?.ratingLabel ?? '-',
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildMenuGroup('Account', [
                    _MenuItem(
                      Icons.person_outline_rounded,
                      'Personal Information',
                      user?.userEmail ?? 'Name and contact number',
                      () => Get.toNamed(AppRoutes.editProfile),
                    ),
                    _MenuItem(
                      Icons.lock_outline_rounded,
                      'Security & Password',
                      'Change your password',
                      () => Get.toNamed(AppRoutes.changePassword),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  _buildMenuGroup('Work', [
                    _MenuItem(
                      Icons.calendar_month_outlined,
                      'Shift History',
                      'Your assigned schedules',
                      () => onNavigate(1),
                    ),
                    _MenuItem(
                      Icons.receipt_long_outlined,
                      'Trip Logs',
                      '${summary?.totalTrips ?? 0} completed trips',
                      () => Get.to(() => const DriverTripLogsView()),
                    ),
                    _MenuItem(
                      Icons.insights_outlined,
                      'Performance Report',
                      'Coming soon',
                      () => _notAvailable('Performance Report'),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  _buildMenuGroup('Support', [
                    _MenuItem(
                      Icons.help_outline_rounded,
                      'Help & Support',
                      'Contact the transport unit',
                      () => _notAvailable('Help & Support'),
                    ),
                    _MenuItem(
                      Icons.menu_book_outlined,
                      'Driver Manual',
                      'Operating guidelines',
                      () => _notAvailable('Driver Manual'),
                    ),
                    _MenuItem(
                      Icons.info_outline_rounded,
                      'About StudyRide',
                      'Version 2.0.1',
                      () => _notAvailable('About StudyRide'),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  const DriverSectionTitle('Recent Trips'),
                  const SizedBox(height: 10),
                  _history.recentTrips.isEmpty
                      ? DriverMessageCard(
                          icon: Icons.history_rounded,
                          title: _history.isTripsLoading.value
                              ? 'Loading trips...'
                              : 'No trips yet',
                          message: 'Completed trips will appear here.',
                        )
                      : DriverTripList(
                          trips: _history.recentTrips.take(3).toList(),
                        ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      // Blocked while a trip is running (see signOut).
                      onPressed: _trip.isSigningOut.value
                          ? null
                          : () async {
                              final goToTrip = await _trip.signOut();
                              if (goToTrip) onNavigate(2); // Operation tab
                            },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: DriverColors.error.withOpacity(0.06),
                        foregroundColor: DriverColors.error,
                        side: BorderSide(
                          color: DriverColors.error.withOpacity(0.35),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: Text(
                        'Sign Out',
                        style: DriverUi.inter(
                          13.5,
                          weight: FontWeight.w700,
                          color: DriverColors.error,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      'StudyRide V2 · Driver Portal · v2.0.1',
                      style: DriverUi.inter(
                        10.5,
                        color: DriverColors.extraLight,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  void _notAvailable(String feature) {
    Get.snackbar(
      feature,
      'Not available in this version.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: DriverColors.navy,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader({
    required String name,
    required String employeeId,
    required String trips,
    required String passengers,
    required String rating,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 44),
      decoration: const BoxDecoration(
        gradient: DriverUi.headerGradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 80,
                height: 80,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: DriverUi.primaryGradient,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: DriverColors.primary.withOpacity(0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Text(
                  DriverUi.initials(name),
                  style: DriverUi.poppins(
                    30,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              Positioned(
                right: -4,
                bottom: -4,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: DriverColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: DriverColors.navy, width: 2),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            name,
            textAlign: TextAlign.center,
            style: DriverUi.poppins(18, color: Colors.white),
          ),
          const SizedBox(height: 6),
          const DriverBadge(
            text: 'DRIVER',
            color: DriverColors.primary,
            onDark: true,
          ),
          const SizedBox(height: 6),
          Text(
            '$employeeId · Bus Driver',
            style: DriverUi.inter(
              11.5,
              color: Colors.white.withOpacity(0.55),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _buildHeaderStat(trips, 'Trips'),
              _buildDivider(),
              _buildHeaderStat(passengers, 'Passengers'),
              _buildDivider(),
              _buildHeaderStat(rating, 'Rating'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderStat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: DriverUi.poppins(
              18,
              weight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          Text(
            label,
            style: DriverUi.inter(
              10.5,
              color: Colors.white.withOpacity(0.50),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 30,
      color: Colors.white.withOpacity(0.15),
    );
  }

  // ============================================================
  // PERFORMANCE
  // ============================================================

  Widget _buildPerformance({
    String? since,
    required String onTime,
    required String hours,
    required String rating,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: DriverUi.card(),
      child: Column(
        children: [
          Row(
            children: [
              Text('PERFORMANCE', style: DriverUi.eyebrow()),
              const Spacer(),
              Text(
                since != null ? 'Since $since' : '',
                style: DriverUi.inter(11, color: DriverColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // All completed trips that started within 5 min of the schedule.
              _buildTile(
                onTime,
                'On-Time',
                DriverColors.success,
              ),
              const SizedBox(width: 10),
              // Total time on completed trips.
              _buildTile(
                hours,
                'Hours',
                DriverColors.primary,
              ),
              const SizedBox(width: 10),
              _buildTile(
                rating == '-' ? '-' : '$rating/5',
                'Rating',
                DriverColors.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTile(String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: DriverColors.background,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              value,
              style:
                  DriverUi.poppins(15, weight: FontWeight.w800, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: DriverUi.inter(10.5, color: DriverColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MENU
  // ============================================================

  Widget _buildMenuGroup(String title, List<_MenuItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DriverSectionTitle(title),
        const SizedBox(height: 10),
        Container(
          decoration: DriverUi.card(),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: List.generate(items.length, (index) {
              final item = items[index];

              return InkWell(
                onTap: item.onTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    border: index == items.length - 1
                        ? null
                        : const Border(
                            bottom: BorderSide(color: DriverColors.background),
                          ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: DriverColors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          item.icon,
                          size: 18,
                          color: DriverColors.text,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.label,
                              style: DriverUi.inter(
                                12.5,
                                weight: FontWeight.w600,
                                color: DriverColors.navy,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              item.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DriverUi.inter(
                                10.5,
                                color: DriverColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: DriverColors.extraLight,
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final String description;
  final VoidCallback onTap;

  const _MenuItem(this.icon, this.label, this.description, this.onTap);
}

// ==============================================================
// TRIP LOGS (opened from Profile > Trip Logs)
// ==============================================================

class DriverTripLogsView extends StatelessWidget {
  const DriverTripLogsView({super.key});

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: DriverColors.background,
      body: RefreshIndicator(
        color: DriverColors.primary,
        onRefresh: _history.loadTrips,
        child: Obx(() {
          final summary = _history.tripSummary.value;

          return ListView(
            padding: EdgeInsets.zero,
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              DriverDetailHeader(
                title: 'Trip Logs',
                subtitle: '${summary?.totalTrips ?? 0} completed · '
                    '${summary?.tripsToday ?? 0} today',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: _history.recentTrips.isEmpty
                    ? const DriverMessageCard(
                        icon: Icons.history_rounded,
                        title: 'No trips yet',
                        message: 'Completed trips will appear here.',
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Showing your last ${_history.recentTrips.length} trips',
                            style: DriverUi.inter(
                              11.5,
                              color: DriverColors.muted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          DriverTripList(trips: _history.recentTrips),
                        ],
                      ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// Driver controllers used by this file (registered by the /driver-home route).
DriverTripController get _trip => Get.find<DriverTripController>();
DriverHistoryController get _history => Get.find<DriverHistoryController>();
