import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';

/// White rounded card used by every section.
class FeedbackCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const FeedbackCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: AppTheme.card(),
      child: child,
    );
  }
}

/// Section title with an optional note on the right ("Optional", "3").
class FeedbackSectionLabel extends StatelessWidget {
  final String title;
  final String? trailing;

  const FeedbackSectionLabel(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(title, style: AppTheme.heading(14)),
          const Spacer(),
          if (trailing != null)
            Text(
              trailing!,
              style: AppTheme.body(
                11,
                weight: FontWeight.w500,
                color: AppTheme.mutedColor,
              ),
            ),
        ],
      ),
    );
  }
}

/// Red box with the load error and a Retry button.
class FeedbackErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const FeedbackErrorCard({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.errorSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppTheme.errorColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTheme.body(12.5, color: AppTheme.errorColor),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Retry',
              style: AppTheme.body(
                12.5,
                weight: FontWeight.w700,
                color: AppTheme.errorColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
