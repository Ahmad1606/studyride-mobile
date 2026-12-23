import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/themes/app_theme.dart';
import 'home_common.dart';
import 'home_icons.dart';

/// Four shortcut tiles: Bus Info, Schedule, Bus Route, Live Track.
class HomeQuickActions extends StatelessWidget {
  final ValueChanged<int> onOpenTab;

  const HomeQuickActions({super.key, required this.onOpenTab});

  // Pastel tile backgrounds (Home only, decorative).
  static const Color _primaryTile = Color(0xFFEFF9FB);
  static const Color _greenTile = Color(0xFFF0FDF4);
  static const Color _orangeTile = Color(0xFFFFF7ED);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionTile(
            title: 'Bus Info',
            icon: HomeIcons.bus,
            tileColor: _primaryTile,
            accentColor: AppTheme.primaryColor,
            onTap: () {}, // Bus Information screen not built yet
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionTile(
            title: 'Schedule',
            icon: HomeIcons.calendar,
            tileColor: AppTheme.infoSoft,
            accentColor: AppTheme.infoColor,
            onTap: () => onOpenTab(HomeTabs.schedule),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionTile(
            title: 'Bus Route',
            icon: HomeIcons.route,
            tileColor: _greenTile,
            accentColor: AppTheme.liveDotColor,
            onTap: () => onOpenTab(HomeTabs.routes),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionTile(
            title: 'Live Track',
            icon: HomeIcons.track,
            tileColor: _orangeTile,
            accentColor: AppTheme.warningColor,
            onTap: () => onOpenTab(HomeTabs.track),
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final String title;
  final String icon;
  final Color tileColor;
  final Color accentColor;
  final VoidCallback onTap;

  const _ActionTile({
    required this.title,
    required this.icon,
    required this.tileColor,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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
                color: accentColor.withOpacity(0.18),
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
              style: AppTheme.body(10, weight: FontWeight.w600, height: 1.2),
            ),
          ],
        ),
      ),
    );
  }
}
