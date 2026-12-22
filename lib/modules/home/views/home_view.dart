import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../core/widgets/bottom_nav.dart';
import '../../../app/themes/app_theme.dart';
import '../../auth/controllers/auth_controller.dart';

// import '../../bus/views/bus_schedule_view.dart';
// import '../../bus/views/bus_route_view.dart';
import '../../bus_route/views/bus_route_view.dart';
import '../../schedule/views/schedule_view.dart';
import '../../bus/views/live_track_view.dart';
import '../../profile/views/profile_view.dart';
import '../../bus/controllers/live_track_controller.dart';
import '../../bus/models/live_bus_model.dart';
import '../../schedule/controllers/schedule_controller.dart';
import '../../schedule/models/timetable.dart';
import '../../announcement/controllers/announcement_controller.dart';
import '../../announcement/views/announcements_view.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final AuthController authController = Get.find<AuthController>();
  late final LiveTrackController liveController;
  late final ScheduleController scheduleController;
  late final AnnouncementController announcementController;

  int currentIndex = 0;

  /// Listens for "Track" taps in Schedule / Routes -> opens the Live tab.
  Worker? _openLiveWorker;

  static const int _scheduleTab = 1;
  static const int _trackTab = 2;
  static const int _routesTab = 3;

  static const Color _liveColor = Color(0xFF059669);
  static const Color _offlineColor = Color(0xFFD97706);

  @override
  void initState() {
    super.initState();

    liveController = Get.isRegistered<LiveTrackController>()
        ? Get.find<LiveTrackController>()
        : Get.put(LiveTrackController());

    scheduleController = Get.isRegistered<ScheduleController>()
        ? Get.find<ScheduleController>()
        : Get.put(ScheduleController());

    // Real announcements (refresh every 2 minutes).
    announcementController = AnnouncementController.to;

    _openLiveWorker = ever<int>(liveController.openRequests, (_) {
      if (mounted) _goToTab(_trackTab);
    });
  }

  @override
  void dispose() {
    _openLiveWorker?.dispose();
    super.dispose();
  }

  void _goToTab(int index) {
    setState(() {
      currentIndex = index;
    });

    // Live tab: refresh every 10 s; other tabs: every 30 s.
    liveController.setLiveTabVisible(index == _trackTab);
  }

  Future<void> _refreshHome() async {
    await Future.wait([
      liveController.fetchLiveBuses(silent: true, force: true),
      scheduleController.fetchSchedules(),
      announcementController.fetch(silent: true),
    ]);
  }

  String _initials(String? name) {
    if (name == null || name.trim().isEmpty) {
      return 'U';
    }
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: IndexedStack(
        index: currentIndex,
        children: [
          _buildHomeContent(),
          // const BusScheduleView(),
          const ScheduleView(),
          const LiveTrackView(),
          // const BusRouteView(),
          const BusRouteView(),
          ProfileView(),
        ],
      ),
      bottomNavigationBar: StudyRideBottomNav(
        currentIndex: currentIndex,
        onTap: _goToTab,
      ),
    );
  }

  Widget _buildHomeContent() {
    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: _refreshHome,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Obx(
              () => _buildHeader(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Obx(
                    () => _buildLiveStatus(),
                  ),
                  const SizedBox(height: 20),
                  _buildSectionHeader(
                    'Quick Actions',
                    null,
                  ),
                  const SizedBox(height: 12),
                  _buildQuickActions(),
                  const SizedBox(height: 20),
                  _buildSectionHeader(
                    'Live Buses',
                    'View all',
                    onTap: () => _goToTab(_trackTab),
                  ),
                  const SizedBox(height: 10),
                  Obx(
                    () => _buildLiveBuses(),
                  ),
                  const SizedBox(height: 20),
                  _buildSectionHeader(
                    'Next Buses',
                    'Timetable',
                    onTap: () => _goToTab(_scheduleTab),
                  ),
                  const SizedBox(height: 10),
                  Obx(
                    () => _buildSchedule(),
                  ),
                  const SizedBox(height: 20),
                  _buildSectionHeader(
                    'Announcements',
                    'View all',
                    onTap: () => Get.to(() => const AnnouncementsView()),
                  ),
                  const SizedBox(height: 10),
                  Obx(
                    () => _buildAnnouncements(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  String get _greeting {
    final hour = DateTime.now().hour;

    if (hour < 12) {
      return 'Good morning,';
    }

    if (hour < 18) {
      return 'Good afternoon,';
    }

    return 'Good evening,';
  }

  Widget _buildHeader() {
    final user = authController.currentUser.value;
    final matricNo = user?.userMatricNo ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.darkColor,
            Color(0xFF1E3A56),
          ],
          transform: GradientRotation(160 * 3.1415926535 / 180),
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting,
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 12,
                    color: Colors.white54,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${user?.userName ?? 'User'} 👋',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                if (matricNo.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    matricNo.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 11.5,
                      color: Colors.white38,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          _buildNotificationButton(),
          const SizedBox(width: 8),
          _buildAvatar(),
        ],
      ),
    );
  }

  Widget _buildNotificationButton() {
    // Dot when there is an unseen announcement; opens the list.
    return const AnnouncementBell();
  }

  Widget _buildAvatar() {
    final initials = _initials(authController.currentUser.value?.userName);

    return Container(
      width: 36,
      height: 36,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primaryColor,
            AppTheme.secondaryColor,
          ],
        ),
        borderRadius: BorderRadius.all(
          Radius.circular(12),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: const TextStyle(
          fontFamily: AppTheme.headingFont,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  // ============================================================
  // LIVE STATUS
  // ============================================================

  Widget _buildLiveStatus() {
    final buses = liveController.buses;
    final myBus = liveController.checkedInBus;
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
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 10.5,
                    color: AppTheme.mutedColor,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _goToTab(_trackTab),
            child: const Text(
              'Track →',
              style: TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECTION HEADER
  // ============================================================

  Widget _buildSectionHeader(
    String title,
    String? action, {
    VoidCallback? onTap,
  }) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: AppTheme.headingFont,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppTheme.darkColor,
          ),
        ),
        const Spacer(),
        if (action != null)
          GestureDetector(
            onTap: onTap ?? () {},
            child: Text(
              action,
              style: const TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
      ],
    );
  }

  // ============================================================
  // QUICK ACTIONS
  // ============================================================

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _buildActionTile(
            title: 'Bus Info',
            icon: _busIcon,
            tileColor: const Color(0xFFEFF9FB),
            accentColor: AppTheme.primaryColor,
            iconBackground: AppTheme.primaryColor.withOpacity(0.18),
            onTap: () {}, // Bus Information screen not built yet
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionTile(
            title: 'Schedule',
            icon: _calendarIcon,
            tileColor: const Color(0xFFEFF6FF),
            accentColor: const Color(0xFF3B82F6),
            iconBackground: const Color(0xFF3B82F6).withOpacity(0.18),
            onTap: () => _goToTab(_scheduleTab),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionTile(
            title: 'Bus Route',
            icon: _routeIcon,
            tileColor: const Color(0xFFF0FDF4),
            accentColor: const Color(0xFF22C55E),
            iconBackground: const Color(0xFF22C55E).withOpacity(0.18),
            onTap: () => _goToTab(_routesTab),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionTile(
            title: 'Live Track',
            icon: _trackIcon,
            tileColor: const Color(0xFFFFF7ED),
            accentColor: const Color(0xFFF59E0B),
            iconBackground: const Color(0xFFF59E0B).withOpacity(0.18),
            onTap: () => _goToTab(_trackTab),
          ),
        ),
      ],
    );
  }

  Widget _buildActionTile({
    required String title,
    required String icon,
    required Color tileColor,
    required Color accentColor,
    required Color iconBackground,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 12,
          horizontal: 4,
        ),
        decoration: BoxDecoration(
          color: tileColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accentColor.withOpacity(0.13),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: SvgPicture.string(
                  icon,
                  width: 21,
                  height: 21,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppTheme.textColor,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // LIVE BUSES
  // ============================================================

  Widget _buildLiveBuses() {
    final buses = liveController.buses.take(3).toList();

    if (liveController.isLoading.value && buses.isEmpty) {
      return _buildLoadingCard();
    }

    if (buses.isEmpty) {
      return _buildEmptyCard('No buses running right now.');
    }

    return Column(
      children: [
        for (var i = 0; i < buses.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildBusCard(buses[i]),
        ],
      ],
    );
  }

  Widget _buildBusCard(LiveBusModel bus) {
    String badge;
    Color badgeBackground;
    Color badgeText;

    if (bus.position == null) {
      badge = 'NO GPS';
      badgeBackground = const Color(0xFFF3F4F6);
      badgeText = const Color(0xFF6B7280);
    } else if (bus.isLive) {
      badge = 'LIVE';
      badgeBackground = const Color(0xFFECFDF5);
      badgeText = _liveColor;
    } else {
      badge = 'NO SIGNAL';
      badgeBackground = const Color(0xFFFEF3C7);
      badgeText = _offlineColor;
    }

    return GestureDetector(
      onTap: () {
        liveController.selectBus(bus);
        _goToTab(_trackTab);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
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
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: SvgPicture.string(
                  _busIcon,
                  width: 20,
                  height: 20,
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
                      Text(
                        bus.plateLabel,
                        style: const TextStyle(
                          fontFamily: AppTheme.headingFont,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBackground,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFont,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            color: badgeText,
                          ),
                        ),
                      ),
                      if (bus.isCheckedIn) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 14,
                          color: _liveColor,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    bus.scheduleName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 11.5,
                      color: AppTheme.mutedColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  !bus.hasSeatLimit
                      ? 'Open'
                      : (bus.isFull ? 'Full' : '${bus.seatsAvailable} seats'),
                  style: TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: bus.isFull
                        ? const Color(0xFFDC2626)
                        : AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  bus.hasSeatLimit
                      ? 'of ${bus.capacity}'
                      : '${bus.passengers} on board',
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 10.5,
                    color: AppTheme.mutedColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppTheme.primaryColor,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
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
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: AppTheme.bodyFont,
          fontSize: 12,
          color: AppTheme.mutedColor,
        ),
      ),
    );
  }

  // ============================================================
  // NEXT BUSES (planned departures today; Live when running)
  // ============================================================

  Widget _buildSchedule() {
    final schedules = scheduleController.schedules;

    if (scheduleController.isLoading.value && schedules.isEmpty) {
      return _buildLoadingCard();
    }

    if (scheduleController.errorMessage.value.isNotEmpty && schedules.isEmpty) {
      return _buildEmptyCard(scheduleController.errorMessage.value);
    }

    final timetable = Timetable.from(schedules);
    final liveIds = liveController.liveScheduleIds;
    final rows = timetable.nextToday(liveIds, count: 3);

    if (rows.isEmpty) {
      final next = timetable.nextDayLabel();
      return _buildEmptyCard(
        next == null
            ? 'No buses planned yet.'
            : 'No more buses today · next: $next',
      );
    }

    final today = DateTime.now().weekday;
    final now = nowMinutes();

    return Container(
      width: double.infinity,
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
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) _buildScheduleDivider(),
            Builder(
              builder: (context) {
                final row = rows[i];
                final schedule = row.scheduleOn(today);
                final int? liveId =
                    (schedule != null && liveIds.contains(schedule.scheduleID))
                        ? schedule.scheduleID
                        : null;

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (liveId != null) {
                      liveController.focusSchedule(liveId);
                    } else {
                      _goToTab(_scheduleTab);
                    }
                  },
                  child: _buildScheduleRow(
                    time: row.time,
                    route: row.route.label,
                    bus: row.route.viaLabel,
                    status:
                        liveId != null ? '● Live' : inLabel(row.minutes - now),
                    statusColor:
                        liveId != null ? _liveColor : const Color(0xFF3B82F6),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScheduleRow({
    required String time,
    required String route,
    required String bus,
    required String status,
    required Color statusColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(
              time,
              style: const TextStyle(
                fontFamily: AppTheme.headingFont,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  route,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.darkColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  bus,
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 10.5,
                    color: AppTheme.mutedColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            status,
            style: TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      color: AppTheme.backgroundColor,
    );
  }

  // ============================================================
  // ANNOUNCEMENTS
  // ============================================================

  Widget _buildAnnouncements() {
    final items = announcementController.top;

    if (announcementController.isLoading.value && items.isEmpty) {
      return _buildLoadingCard();
    }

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

  // ============================================================
  // SVG ICONS
  // ============================================================

  static const String _busIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<rect x="4" y="4" width="16" height="15" rx="3"
fill="#08BBD0" fill-opacity="0.2"/>
<rect x="4" y="4" width="16" height="15" rx="3"
stroke="#08BBD0" stroke-width="1.5"/>
<path d="M4 10H20"
stroke="#08BBD0" stroke-width="1.5"/>
<path d="M7 19V21M17 19V21"
stroke="#08BBD0" stroke-width="1.5"
stroke-linecap="round"/>
<circle cx="8" cy="15" r="1.2" fill="#08BBD0"/>
<circle cx="16" cy="15" r="1.2" fill="#08BBD0"/>
</svg>
''';

  static const String _calendarIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<rect x="4" y="5" width="16" height="15" rx="3"
stroke="#3B82F6" stroke-width="1.5"/>
<path d="M8 3V7M16 3V7M4 10H20"
stroke="#3B82F6" stroke-width="1.5"
stroke-linecap="round"/>
<path d="M8 14H8.01M12 14H12.01M16 14H16.01"
stroke="#3B82F6" stroke-width="2"
stroke-linecap="round"/>
</svg>
''';

  static const String _routeIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<path d="M6 18C4.9 18 4 17.1 4 16C4 14.9 4.9 14 6 14H18"
stroke="#22C55E" stroke-width="1.5"
stroke-linecap="round"/>
<path d="M18 14C19.1 14 20 13.1 20 12C20 10.9 19.1 10 18 10H8"
stroke="#22C55E" stroke-width="1.5"
stroke-linecap="round"/>
<circle cx="6" cy="18" r="2"
stroke="#22C55E" stroke-width="1.5"/>
<circle cx="18" cy="6" r="2"
stroke="#22C55E" stroke-width="1.5"/>
<path d="M18 10V8"
stroke="#22C55E" stroke-width="1.5"
stroke-linecap="round"/>
</svg>
''';

  static const String _trackIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<circle cx="12" cy="12" r="7"
stroke="#F59E0B" stroke-width="1.5"/>
<circle cx="12" cy="12" r="2.5"
stroke="#F59E0B" stroke-width="1.5"/>
<path d="M12 2V5M12 19V22M2 12H5M19 12H22"
stroke="#F59E0B" stroke-width="1.5"
stroke-linecap="round"/>
</svg>
''';
}
