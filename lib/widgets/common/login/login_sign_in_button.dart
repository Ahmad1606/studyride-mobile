import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/common/auth_controller.dart';
import 'login_style.dart';

/// Email + password sign-in. Outlined for students (Google is their
/// main action), an amber gradient button for drivers.
class LoginSignInButton extends StatelessWidget {
  final AuthController auth;
  final bool isStudent;
  final VoidCallback onPressed;

  const LoginSignInButton({
    super.key,
    required this.auth,
    required this.isStudent,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final bool loading = auth.isLoading.value;
      final bool busy = loading || auth.isGoogleLoading.value;

      final Widget child = loading
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: isStudent ? LoginStyle.studentSecondary : Colors.white,
              ),
            )
          : Text(
              isStudent ? 'Sign in with email' : 'Sign in as Driver',
              // No colour: it follows the button (teal outline / white).
              style: const TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            );

      if (isStudent) {
        return SizedBox(
          width: double.infinity,
          height: 54,
          child: OutlinedButton(
            onPressed: busy ? null : onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: LoginStyle.studentSecondary,
              backgroundColor: Colors.white,
              side: const BorderSide(
                color: LoginStyle.studentPrimary,
                width: 1.4,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: child,
          ),
        );
      }

      return SizedBox(
        width: double.infinity,
        height: 56,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: busy
                  ? [
                      LoginStyle.driverPrimary.withOpacity(0.6),
                      LoginStyle.driverSecondary.withOpacity(0.6),
                    ]
                  : const [
                      LoginStyle.driverPrimary,
                      LoginStyle.driverSecondary,
                    ],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: busy
                ? null
                : [
                    BoxShadow(
                      color: LoginStyle.driverPrimary.withOpacity(0.30),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: ElevatedButton(
            onPressed: busy ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: child,
          ),
        ),
      );
    });
  }
}
