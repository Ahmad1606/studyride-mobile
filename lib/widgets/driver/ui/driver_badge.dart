import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';

// ==============================================================
// BADGE
// ==============================================================

class DriverBadge extends StatelessWidget {
  final String text;
  final Color color;
  final bool onDark;
  final IconData? icon;

  const DriverBadge({
    super.key,
    required this.text,
    required this.color,
    this.onDark = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(onDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withOpacity(onDark ? 0.45 : 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: AppTheme.body(
              10,
              weight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
