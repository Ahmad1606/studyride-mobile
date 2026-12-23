import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/common/auth_controller.dart';
import 'login_style.dart';

/// "Sign in with UMPSA Google" (the student's main action).
class LoginGoogleButton extends StatelessWidget {
  final AuthController auth;
  final VoidCallback onPressed;

  const LoginGoogleButton({
    super.key,
    required this.auth,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final bool loading = auth.isGoogleLoading.value;
      final bool busy = loading || auth.isLoading.value;

      return SizedBox(
        width: double.infinity,
        height: 56,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: busy
                  ? [
                      LoginStyle.studentPrimary.withOpacity(0.6),
                      LoginStyle.studentSecondary.withOpacity(0.6),
                    ]
                  : const [
                      LoginStyle.studentPrimary,
                      LoginStyle.studentSecondary,
                    ],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: busy
                ? null
                : [
                    BoxShadow(
                      color: LoginStyle.studentPrimary.withOpacity(0.30),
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
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          size: 18,
                          color: LoginStyle.studentSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Sign in with UMPSA Google',
                        style: AppTheme.body(
                          15.5,
                          weight: FontWeight.w700,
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
