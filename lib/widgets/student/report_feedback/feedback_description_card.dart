import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/student/report_feedback_controller.dart';
import 'feedback_common.dart';

/// Text box for the report or feedback, with a character counter.
class FeedbackDescriptionCard extends StatelessWidget {
  final ReportFeedbackController c;

  const FeedbackDescriptionCard({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return FeedbackCard(
      child: Obx(() {
        final report = c.isReport.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              report ? 'Describe the issue' : 'Your feedback',
              style: AppTheme.heading(14),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: c.descriptionController,
              minLines: 4,
              maxLines: 6,
              maxLength: ReportFeedbackController.maxLength,
              textCapitalization: TextCapitalization.sentences,
              style: AppTheme.body(14, color: AppTheme.darkColor),
              decoration: InputDecoration(
                hintText: report
                    ? 'What happened? Include the stop or time if you can.'
                    : 'Tell us what went well or what we can improve…',
                hintStyle: AppTheme.body(13, color: AppTheme.mutedColor),
                counterText: '',
                filled: true,
                fillColor: AppTheme.backgroundColor,
                contentPadding: const EdgeInsets.all(14),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide:
                      const BorderSide(color: AppTheme.borderColor, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide:
                      const BorderSide(color: AppTheme.primaryColor, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${c.descriptionLength.value}/${ReportFeedbackController.maxLength}',
                style: AppTheme.body(10.5, color: AppTheme.mutedColor),
              ),
            ),
          ],
        );
      }),
    );
  }
}
