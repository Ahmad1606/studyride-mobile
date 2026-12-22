import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';

/// Empty / error message under the map, with an optional "Try again".
class LiveTrackMessage extends StatelessWidget {
  final String title;
  final String subtitle;

  /// Shown as "Try again" when set.
  final VoidCallback? onRetry;

  const LiveTrackMessage({
    super.key,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.headingFont,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 12,
              color: AppTheme.mutedColor,
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
              ),
              child: const Text(
                'Try again',
                style: TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
