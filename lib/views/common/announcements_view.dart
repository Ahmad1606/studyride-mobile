import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../controllers/common/announcement_controller.dart';
import '../../models/announcement_model.dart';

/// Colours per priority (Urgent red, Important amber, Normal teal).
Color announcementColor(AnnouncementModel a) {
  if (a.isUrgent) return const Color(0xFFDC2626);
  if (a.isImportant) return const Color(0xFFD97706);
  return AppTheme.primaryColor;
}

IconData announcementIcon(AnnouncementModel a) {
  if (a.isUrgent) return Icons.warning_amber_rounded;
  if (a.isImportant) return Icons.error_outline_rounded;
  return Icons.campaign_rounded;
}

/// Full message in a bottom sheet.
void showAnnouncementDetail(AnnouncementModel a) {
  final Color color = announcementColor(a);

  Get.bottomSheet(
    Container(
      constraints: BoxConstraints(maxHeight: Get.height * 0.8),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(announcementIcon(a), color: color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _Chip(a.category, AppTheme.textColor),
                        if (a.isUrgent || a.isImportant)
                          _Chip(a.priority.toUpperCase(), color),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                a.title,
                style: const TextStyle(
                  fontFamily: AppTheme.headingFont,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkColor,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                [
                  a.timeAgo,
                  if (a.untilLabel != null) a.untilLabel!,
                ].where((s) => s.isNotEmpty).join(' · '),
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 12.5,
                  color: AppTheme.mutedColor,
                ),
              ),
              if (a.linkLabel != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.directions_bus_rounded,
                        size: 16,
                        color: AppTheme.textColor,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          a.linkLabel!,
                          style: const TextStyle(
                            fontFamily: AppTheme.bodyFont,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                a.message,
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 14.5,
                  color: AppTheme.textColor,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: Builder(
                  builder: (sheetContext) => ElevatedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Close',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    isScrollControlled: true,
  );
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;

  const _Chip(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: AppTheme.bodyFont,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// One announcement card (Home, driver Home and the list).
class AnnouncementCard extends StatelessWidget {
  final AnnouncementModel announcement;

  /// Show the whole message (list) or 2 lines (Home).
  final bool compact;

  const AnnouncementCard({
    super.key,
    required this.announcement,
    this.compact = true,
  });

  @override
  Widget build(BuildContext context) {
    final a = announcement;
    final Color color = announcementColor(a);

    return GestureDetector(
      onTap: () => showAnnouncementDetail(a),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border:
              a.isUrgent ? Border.all(color: color.withOpacity(0.35)) : null,
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(23, 37, 58, 0.07),
              blurRadius: 12,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withOpacity(0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(announcementIcon(a), size: 19, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          a.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTheme.bodyFont,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkColor,
                          ),
                        ),
                      ),
                      if (a.isUrgent || a.isImportant) ...[
                        const SizedBox(width: 6),
                        _Chip(a.priority.toUpperCase(), color),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    a.message,
                    maxLines: compact ? 2 : 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 12.5,
                      color: AppTheme.textColor,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    [a.timeAgo, if (a.linkLabel != null) a.linkLabel!]
                        .where((s) => s.isNotEmpty)
                        .join(' · '),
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
          ],
        ),
      ),
    );
  }
}

/// Small "nothing here" card for Home.
class AnnouncementEmptyCard extends StatelessWidget {
  const AnnouncementEmptyCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 20,
            color: AppTheme.mutedColor,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'No announcements right now.',
              style: TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 13,
                color: AppTheme.mutedColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bell with a dot when there is an unseen announcement.
/// Opens the Announcements screen.
class AnnouncementBell extends StatelessWidget {
  final Color iconColor;

  const AnnouncementBell({
    super.key,
    this.iconColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final controller = AnnouncementController.to;

    return GestureDetector(
      onTap: () => Get.to(() => const AnnouncementsView()),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        // Rebuilds when the list or "last seen" changes.
        child: Obx(() {
          final bool unread = controller.hasUnread;

          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: 20,
                color: iconColor.withOpacity(0.9),
              ),
              if (unread)
                Positioned(
                  top: 7,
                  right: 8,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF17253A),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }
}

/// Announcements screen: every live notice, newest/most urgent first.
class AnnouncementsView extends StatefulWidget {
  const AnnouncementsView({super.key});

  @override
  State<AnnouncementsView> createState() => _AnnouncementsViewState();
}

class _AnnouncementsViewState extends State<AnnouncementsView> {
  final AnnouncementController controller = AnnouncementController.to;

  @override
  void initState() {
    super.initState();
    // Load after the first frame: fetch() changes isLoading, and the Home
    // tab underneath is listening, so it must not change while building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    await controller.fetch(silent: controller.items.isNotEmpty);
    await controller.markAllSeen();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.darkColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Announcements',
          style: TextStyle(
            fontFamily: AppTheme.headingFont,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.items.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.primaryColor),
          );
        }

        final items = controller.items;

        return RefreshIndicator(
          color: AppTheme.primaryColor,
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              if (controller.errorMessage.value.isNotEmpty && items.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 80),
                  child: Text(
                    controller.errorMessage.value,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 13.5,
                      color: AppTheme.mutedColor,
                    ),
                  ),
                )
              else if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Column(
                    children: [
                      Icon(
                        Icons.notifications_off_outlined,
                        size: 44,
                        color: AppTheme.mutedColor,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No announcements right now.',
                        style: TextStyle(
                          fontFamily: AppTheme.bodyFont,
                          fontSize: 14,
                          color: AppTheme.mutedColor,
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final a in items) ...[
                  AnnouncementCard(announcement: a, compact: false),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        );
      }),
    );
  }
}
