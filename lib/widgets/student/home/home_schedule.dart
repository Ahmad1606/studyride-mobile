import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/student/live_track_controller.dart';
import '../../../controllers/student/schedule_controller.dart';
import '../../../models/timetable.dart';
import 'home_common.dart';

/// "Next Buses": the next 3 planned departures today ("● Live" if running).
class HomeSchedule extends StatelessWidget {
  final ValueChanged<int> onOpenTab;

  const HomeSchedule({super.key, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    final scheduleController = Get.find<ScheduleController>();
    final live = Get.find<LiveTrackController>();

    return Obx(() {
      final schedules = scheduleController.schedules;

      if (scheduleController.isLoading.value && schedules.isEmpty) {
        return const HomeLoadingCard();
      }

      if (scheduleController.errorMessage.value.isNotEmpty &&
          schedules.isEmpty) {
        return HomeEmptyCard(scheduleController.errorMessage.value);
      }

      final timetable = Timetable.from(schedules);
      final liveIds = live.liveScheduleIds;
      final rows = timetable.nextToday(liveIds, count: 3);

      if (rows.isEmpty) {
        final next = timetable.nextDayLabel();
        return HomeEmptyCard(
          next == null
              ? 'No buses planned yet.'
              : 'No more buses today · next: $next',
        );
      }

      final today = DateTime.now().weekday;
      final now = nowMinutes();

      return Container(
        width: double.infinity,
        decoration: AppTheme.card(),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0)
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppTheme.backgroundColor,
                ),
              Builder(
                builder: (context) {
                  final row = rows[i];
                  final schedule = row.scheduleOn(today);
                  final int? liveId = (schedule != null &&
                          liveIds.contains(schedule.scheduleID))
                      ? schedule.scheduleID
                      : null;

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (liveId != null) {
                        live.focusSchedule(liveId);
                      } else {
                        onOpenTab(HomeTabs.schedule);
                      }
                    },
                    child: _ScheduleRow(
                      time: row.time,
                      route: row.route.label,
                      bus: row.route.viaLabel,
                      status: liveId != null
                          ? '● Live'
                          : inLabel(row.minutes - now),
                      statusColor: liveId != null
                          ? AppTheme.successColor
                          : AppTheme.infoColor,
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      );
    });
  }
}

class _ScheduleRow extends StatelessWidget {
  final String time;
  final String route;
  final String bus;
  final String status;
  final Color statusColor;

  const _ScheduleRow({
    required this.time,
    required this.route,
    required this.bus,
    required this.status,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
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
              style: AppTheme.heading(
                12.5,
                weight: FontWeight.w600,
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
                  style: AppTheme.body(
                    12,
                    weight: FontWeight.w500,
                    color: AppTheme.darkColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  bus,
                  style: AppTheme.body(10.5, color: AppTheme.mutedColor),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            status,
            style: AppTheme.body(
              10.5,
              weight: FontWeight.w600,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }
}
