import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/student/report_feedback_controller.dart';

/// "Submit Report" / "Send Feedback".
class FeedbackSubmitButton extends StatelessWidget {
  final ReportFeedbackController c;

  const FeedbackSubmitButton({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final submitting = c.isSubmitting.value;
      final label = c.isReport.value ? 'Submit Report' : 'Send Feedback';

      return GestureDetector(
        onTap: submitting
            ? null
            : () {
                FocusScope.of(context).unfocus();
                c.submit();
              },
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withOpacity(0.35),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.send_rounded,
                          color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: AppTheme.body(
                          15,
                          weight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      );
    });
  }
}
