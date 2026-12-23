import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../controllers/common/announcement_controller.dart';
import '../../../views/common/announcements_view.dart';
import 'home_common.dart';

/// The latest announcements (same cards as the Announcements page).
class HomeAnnouncements extends StatelessWidget {
  const HomeAnnouncements({super.key});

  @override
  Widget build(BuildContext context) {
    final announcements = AnnouncementController.to;

    return Obx(() {
      final items = announcements.top;

      if (announcements.isLoading.value && items.isEmpty) {
        return const HomeLoadingCard();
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
    });
  }
}
