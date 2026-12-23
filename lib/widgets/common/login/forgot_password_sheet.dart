import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';
import 'login_style.dart';

/// "Forgot your password?": students use Google, drivers ask the admin.
void showForgotPasswordSheet(BuildContext context, {required bool isStudent}) {
  final Color primary = LoginStyle.primary(isStudent);
  final Color secondary = LoginStyle.secondary(isStudent);

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.lock_reset_rounded,
                  color: secondary,
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              Text('Forgot your password?', style: AppTheme.heading(18)),
              const SizedBox(height: 6),
              Text(
                isStudent
                    ? 'Students don\'t need a password: tap "Sign in with '
                        'UMPSA Google" and use your student Google account.'
                    : 'Contact the StudyRide admin to reset your password.',
                style: AppTheme.body(14, height: 1.5),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  // No colour: it follows the button (white).
                  child: const Text(
                    'Got it',
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
