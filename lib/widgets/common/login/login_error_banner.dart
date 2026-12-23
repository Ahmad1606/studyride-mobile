import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/common/auth_controller.dart';

/// Server error (wrong password, wrong domain, deactivated ...).
/// Nothing is shown while there is no error.
class LoginErrorBanner extends StatelessWidget {
  final AuthController auth;

  const LoginErrorBanner({super.key, required this.auth});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final message = auth.loginError.value;
      if (message == null) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.errorColor.withOpacity(0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.errorColor.withOpacity(0.25)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 20,
                color: AppTheme.errorColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: AppTheme.body(
                    13.5,
                    color: AppTheme.errorTextColor,
                    height: 1.45,
                  ),
                ),
              ),
              GestureDetector(
                onTap: auth.clearLoginError,
                child: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppTheme.mutedColor,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
