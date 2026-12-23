import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/student/live_track_controller.dart';
import '../../../models/live_bus_model.dart';
import '../live_track/live_bus_style.dart';
import 'home_common.dart';
import 'home_icons.dart';

/// Up to three running buses; tapping one opens it on the Live tab.
class HomeLiveBuses extends StatelessWidget {
  final ValueChanged<int> onOpenTab;

  const HomeLiveBuses({super.key, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    final live = Get.find<LiveTrackController>();

    return Obx(() {
      final buses = live.buses.take(3).toList();

      if (live.isLoading.value && buses.isEmpty) {
        return const HomeLoadingCard();
      }

      if (buses.isEmpty) {
        return const HomeEmptyCard('No buses running right now.');
      }

      return Column(
        children: [
          for (var i = 0; i < buses.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _BusCard(
              bus: buses[i],
              onTap: () {
                live.selectBus(buses[i]);
                onOpenTab(HomeTabs.track);
              },
            ),
          ],
        ],
      );
    });
  }
}

class _BusCard extends StatelessWidget {
  final LiveBusModel bus;
  final VoidCallback onTap;

  const _BusCard({required this.bus, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // Short badge; its colour comes from the shared live-bus status.
    final String badge;
    final Color badgeBackground;

    if (bus.position == null) {
      badge = 'NO GPS';
      badgeBackground = AppTheme.fieldColor;
    } else if (bus.isLive) {
      badge = 'LIVE';
      badgeBackground = AppTheme.successSoft;
    } else {
      badge = 'NO SIGNAL';
      badgeBackground = AppTheme.warningSoft;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        decoration: AppTheme.card(),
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
                  HomeIcons.bus,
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
                      Text(bus.plateLabel, style: AppTheme.heading(13)),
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
                          style: AppTheme.body(
                            8.5,
                            weight: FontWeight.w700,
                            color: LiveBusStyle.statusColor(bus),
                          ),
                        ),
                      ),
                      if (bus.isCheckedIn) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 14,
                          color: AppTheme.successColor,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    bus.scheduleName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(11.5, color: AppTheme.mutedColor),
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
                  style: AppTheme.heading(
                    13,
                    color:
                        bus.isFull ? AppTheme.errorColor : AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  bus.hasSeatLimit
                      ? 'of ${bus.capacity}'
                      : '${bus.passengers} on board',
                  style: AppTheme.body(10.5, color: AppTheme.mutedColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
