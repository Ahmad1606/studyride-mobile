import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../controllers/student/report_feedback_controller.dart';
import '../../widgets/student/report_feedback/feedback_category_section.dart';
import '../../widgets/student/report_feedback/feedback_common.dart';
import '../../widgets/student/report_feedback/feedback_description_card.dart';
import '../../widgets/student/report_feedback/feedback_header.dart';
import '../../widgets/student/report_feedback/feedback_history.dart';
import '../../widgets/student/report_feedback/feedback_mode_toggle.dart';
import '../../widgets/student/report_feedback/feedback_rating_card.dart';
import '../../widgets/student/report_feedback/feedback_submit_button.dart';
import '../../widgets/student/report_feedback/feedback_trip_section.dart';

/// Report & Feedback: give feedback on a trip or report an issue.
/// The pieces live in widgets/student/report_feedback and each one
/// redraws on its own (Obx) when its part of the controller changes.
class ReportFeedbackView extends StatefulWidget {
  const ReportFeedbackView({super.key});

  @override
  State<ReportFeedbackView> createState() => _ReportFeedbackViewState();
}

class _ReportFeedbackViewState extends State<ReportFeedbackView> {
  late final ReportFeedbackController c;

  @override
  void initState() {
    super.initState();
    c = Get.put(ReportFeedbackController());
  }

  @override
  void dispose() {
    Get.delete<ReportFeedbackController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Column(
          children: [
            const FeedbackHeader(),
            Expanded(
              child: Obx(() {
                if (c.isLoading.value && c.trips.isEmpty && c.history.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.primaryColor,
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppTheme.primaryColor,
                  onRefresh: () => c.loadAll(silent: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                    children: [
                      if (c.errorMessage.value.isNotEmpty) ...[
                        FeedbackErrorCard(
                          message: c.errorMessage.value,
                          onRetry: () => c.loadAll(),
                        ),
                        const SizedBox(height: 16),
                      ],
                      FeedbackModeToggle(c: c),
                      const SizedBox(height: 20),
                      if (c.isReport.value) ...[
                        FeedbackCategorySection(c: c),
                        const SizedBox(height: 20),
                      ],
                      FeedbackTripSection(c: c),
                      const SizedBox(height: 20),
                      if (c.canRate) ...[
                        FeedbackRatingCard(c: c),
                        const SizedBox(height: 16),
                      ] else if (!c.isReport.value &&
                          c.selectedTrip != null &&
                          c.selectedTrip!.hasRated) ...[
                        const FeedbackRatedNote(),
                        const SizedBox(height: 16),
                      ],
                      FeedbackDescriptionCard(c: c),
                      const SizedBox(height: 20),
                      FeedbackSubmitButton(c: c),
                      const SizedBox(height: 28),
                      FeedbackHistory(c: c),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
