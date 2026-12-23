import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/common/auth_controller.dart';
import 'login_style.dart';

/// "Sign in as Driver" (email + password). Students use Google only.
class LoginSignInButton extends StatelessWidget {
  final AuthController auth;
  final VoidCallback onPressed;

  const LoginSignInButton({
    super.key,
    required this.auth,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final bool loading = auth.isLoading.value;
      final bool busy = loading || auth.isGoogleLoading.value;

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
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Sign in as Driver',
                    style: AppTheme.body(
                      15.5,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      );
    });
  }
}
