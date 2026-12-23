import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../controllers/common/announcement_controller.dart';
import '../../controllers/student/live_track_controller.dart';
import '../../controllers/student/schedule_controller.dart';
import '../../widgets/student/home/home_common.dart';
import '../../widgets/student/home/home_tab.dart';
import '../../widgets/student/student_bottom_nav.dart';
import 'bus_route_view.dart';
import 'live_track_view.dart';
import 'profile_view.dart';
import 'schedule_view.dart';

/// Student shell: the five bottom-navigation tabs.
/// The Home tab itself is in widgets/student/home.
class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final LiveTrackController liveController;
  late final ScheduleController scheduleController;
  late final AnnouncementController announcementController;

  int currentIndex = HomeTabs.home;

  /// Listens for "Track" taps in Schedule / Routes -> opens the Live tab.
  Worker? _openLiveWorker;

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
      if (mounted) _goToTab(HomeTabs.track);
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
    liveController.setLiveTabVisible(index == HomeTabs.track);
  }

  Future<void> _refreshHome() async {
    await Future.wait([
      liveController.fetchLiveBuses(silent: true, force: true),
      scheduleController.fetchSchedules(),
      announcementController.fetch(silent: true),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: IndexedStack(
        index: currentIndex,
        children: [
          HomeTab(onOpenTab: _goToTab, onRefresh: _refreshHome),
          const ScheduleView(),
          const LiveTrackView(),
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
}
