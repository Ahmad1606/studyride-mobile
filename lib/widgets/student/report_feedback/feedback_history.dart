import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/student/report_feedback_controller.dart';
import '../../../models/report_feedback_model.dart';
import 'feedback_common.dart';
import 'feedback_style.dart';

/// "My Submissions": past reports and feedback, newest first.
class FeedbackHistory extends StatelessWidget {
  final ReportFeedbackController c;

  const FeedbackHistory({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = c.history;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FeedbackSectionLabel(
            'My Submissions',
            trailing: items.isEmpty ? null : '${items.length}',
          ),
          if (items.isEmpty)
            FeedbackCard(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.inbox_outlined,
                      size: 30,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('No submissions yet', style: AppTheme.heading(14)),
                  const SizedBox(height: 4),
                  Text(
                    'Your reports and feedback will appear here.',
                    textAlign: TextAlign.center,
                    style: AppTheme.body(12, color: AppTheme.mutedColor),
                  ),
                ],
              ),
            )
          else
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _HistoryCard(item: item),
              ),
            ),
        ],
      );
    });
  }
}

class _HistoryCard extends StatelessWidget {
  final ReportFeedbackModel item;

  const _HistoryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final isFeedback = item.isFeedback;
    final accent = isFeedback ? AppTheme.warningColor : AppTheme.errorColor;
    final icon = isFeedback
        ? Icons.star_rounded
        : (FeedbackStyle.categoryIcons[item.type] ?? Icons.flag_outlined);

    return FeedbackCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: accent),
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
                        item.type,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.heading(13.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      item.whenLabel,
                      style: AppTheme.body(10.5, color: AppTheme.mutedColor),
                    ),
                  ],
                ),
                if (item.rating != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: List.generate(
                      5,
                      (i) => Icon(
                        i < item.rating!
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 15,
                        color: i < item.rating!
                            ? AppTheme.warningColor
                            : AppTheme.faintColor,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  item.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(12.5, height: 1.4),
                ),
                if (item.hasTrip && item.tripLabel.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.directions_bus_outlined,
                          size: 13, color: AppTheme.mutedColor),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          item.tripLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(11, color: AppTheme.mutedColor),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
