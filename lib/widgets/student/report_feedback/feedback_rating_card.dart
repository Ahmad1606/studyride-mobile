import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/student/report_feedback_controller.dart';
import 'feedback_common.dart';
import 'feedback_style.dart';

/// "Rate this trip": five stars for the selected trip.
class FeedbackRatingCard extends StatelessWidget {
  final ReportFeedbackController c;

  const FeedbackRatingCard({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final trip = c.selectedTrip!;
      final value = c.rating.value;

      return FeedbackCard(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(
          children: [
            Text('Rate this trip', style: AppTheme.heading(14)),
            const SizedBox(height: 2),
            Text(
              trip.busPlateNo.isEmpty
                  ? 'How was your ride?'
                  : 'How was your ride on ${trip.busPlateNo} · ${trip.shortLabel}?',
              textAlign: TextAlign.center,
              style: AppTheme.body(12, color: AppTheme.mutedColor),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                final filled = i < value;
                return GestureDetector(
                  onTap: () => c.setRating(i + 1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      filled ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 38,
                      color:
                          filled ? AppTheme.warningColor : AppTheme.faintColor,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            Text(
              FeedbackStyle.ratingLabel(value),
              style: AppTheme.body(
                12,
                weight: FontWeight.w600,
                color: value > 0
                    ? AppTheme.warningDarkColor
                    : AppTheme.mutedColor,
              ),
            ),
          ],
        ),
      );
    });
  }
}

/// Shown instead of the stars when the selected trip is already rated.
class FeedbackRatedNote extends StatelessWidget {
  const FeedbackRatedNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.successSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            color: AppTheme.successColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "You've already rated this trip. You can still send a comment.",
              style: AppTheme.body(12.5, color: AppTheme.successColor),
            ),
          ),
        ],
      ),
    );
  }
}
