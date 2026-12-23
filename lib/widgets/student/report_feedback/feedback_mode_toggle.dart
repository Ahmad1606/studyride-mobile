import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/student/report_feedback_controller.dart';

/// "Give Feedback" / "Report Issue" switch.
class FeedbackModeToggle extends StatelessWidget {
  final ReportFeedbackController c;

  const FeedbackModeToggle({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.fieldColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Obx(
        () => Row(
          children: [
            _ModeTab(
              label: 'Give Feedback',
              icon: Icons.star_outline_rounded,
              selected: !c.isReport.value,
              onTap: () => c.setMode(false),
            ),
            _ModeTab(
              label: 'Report Issue',
              icon: Icons.flag_outlined,
              selected: c.isReport.value,
              onTap: () => c.setMode(true),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppTheme.darkColor.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? AppTheme.primaryColor : AppTheme.mutedColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTheme.body(
                  13,
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppTheme.darkColor : AppTheme.mutedColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
