import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../views/common/announcements_view.dart';
import 'home_announcements.dart';
import 'home_common.dart';
import 'home_header.dart';
import 'home_live_buses.dart';
import 'home_live_status.dart';
import 'home_quick_actions.dart';
import 'home_schedule.dart';

/// The Home tab: header, live status, shortcuts, buses, schedule, news.
class HomeTab extends StatelessWidget {
  final ValueChanged<int> onOpenTab;
  final Future<void> Function() onRefresh;

  const HomeTab({
    super.key,
    required this.onOpenTab,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const HomeHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HomeLiveStatus(onTrack: () => onOpenTab(HomeTabs.track)),
                  const SizedBox(height: 20),
                  const HomeSectionHeader('Quick Actions'),
                  const SizedBox(height: 12),
                  HomeQuickActions(onOpenTab: onOpenTab),
                  const SizedBox(height: 20),
                  HomeSectionHeader(
                    'Live Buses',
                    action: 'View all',
                    onTap: () => onOpenTab(HomeTabs.track),
                  ),
                  const SizedBox(height: 10),
                  HomeLiveBuses(onOpenTab: onOpenTab),
                  const SizedBox(height: 20),
                  HomeSectionHeader(
                    'Next Buses',
                    action: 'Timetable',
                    onTap: () => onOpenTab(HomeTabs.schedule),
                  ),
                  const SizedBox(height: 10),
                  HomeSchedule(onOpenTab: onOpenTab),
                  const SizedBox(height: 20),
                  HomeSectionHeader(
                    'Announcements',
                    action: 'View all',
                    onTap: () => Get.to(() => const AnnouncementsView()),
                  ),
                  const SizedBox(height: 10),
                  const HomeAnnouncements(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
