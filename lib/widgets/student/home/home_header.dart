import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/common/auth_controller.dart';
import '../../../views/common/announcements_view.dart';

/// Dark header: greeting, name, matric number, bell and avatar.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  static String get _greeting {
    final hour = DateTime.now().hour;

    if (hour < 12) {
      return 'Good morning,';
    }

    if (hour < 18) {
      return 'Good afternoon,';
    }

    return 'Good evening,';
  }

  static String _initials(String? name) {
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
    final auth = Get.find<AuthController>();

    return Obx(() {
      final user = auth.currentUser.value;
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
              AppTheme.heroColor,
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
                    style: AppTheme.body(12, color: Colors.white54),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${user?.userName ?? 'User'} 👋',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.heading(19, color: Colors.white, height: 1.2),
                  ),
                  if (matricNo.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      matricNo.toUpperCase(),
                      style: AppTheme.body(11.5, color: Colors.white38),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Dot when there is an unseen announcement; opens the list.
            const AnnouncementBell(),
            const SizedBox(width: 8),
            _Avatar(initials: _initials(user?.userName)),
          ],
        ),
      );
    });
  }
}

class _Avatar extends StatelessWidget {
  final String initials;

  const _Avatar({required this.initials});

  @override
  Widget build(BuildContext context) {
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
        style: AppTheme.heading(13, color: Colors.white),
      ),
    );
  }
}
