import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/student/report_feedback_controller.dart';
import '../../../models/report_feedback_model.dart';
import 'feedback_common.dart';
import 'feedback_style.dart';

/// "What is the issue?" chips (report mode only).
class FeedbackCategorySection extends StatelessWidget {
  final ReportFeedbackController c;

  const FeedbackCategorySection({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FeedbackSectionLabel('What is the issue?'),
        Obx(
          () => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ReportFeedbackTypes.reportCategories.map((type) {
              final selected = c.category.value == type;
              return GestureDetector(
                onTap: () => c.setCategory(type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.primaryColor : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color:
                          selected ? AppTheme.primaryColor : AppTheme.borderColor,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        FeedbackStyle.categoryIcons[type] ??
                            Icons.label_outline,
                        size: 16,
                        color: selected ? Colors.white : AppTheme.textColor,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        type,
                        style: AppTheme.body(
                          12.5,
                          weight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? Colors.white : AppTheme.textColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
