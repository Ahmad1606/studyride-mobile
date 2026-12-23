import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';
import 'login_style.dart';

/// "──── or sign in with email ────"
class LoginDivider extends StatelessWidget {
  final String text;

  const LoginDivider(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppTheme.borderColor, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            text,
            style: AppTheme.body(13, color: AppTheme.mutedColor),
          ),
        ),
        const Expanded(child: Divider(color: AppTheme.borderColor, thickness: 1)),
      ],
    );
  }
}

/// "New student?" / "No driver account?" note at the bottom.
class LoginFooterNote extends StatelessWidget {
  final bool isStudent;

  const LoginFooterNote({super.key, required this.isStudent});

  @override
  Widget build(BuildContext context) {
    final Color primary = LoginStyle.primary(isStudent);
    final String title = isStudent ? 'New student?' : 'No driver account?';
    final String message = isStudent
        ? 'Just sign in with your UMPSA Google account. Your StudyRide account '
            'is created automatically, no approval needed.'
        : 'Driver accounts are created by the StudyRide admin. Contact the '
            'admin if you can\'t sign in.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: primary.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.withOpacity(0.20)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isStudent
                ? Icons.info_outline_rounded
                : Icons.support_agent_rounded,
            size: 20,
            color: LoginStyle.secondary(isStudent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: '$title ',
                    style: AppTheme.body(
                      13.5,
                      weight: FontWeight.w700,
                      color: AppTheme.darkColor,
                      height: 1.45,
                    ),
                  ),
                  TextSpan(
                    text: message,
                    style: AppTheme.body(13.5, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
