import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';

/// Small label above a field ("Email", "Password").
class LoginFieldLabel extends StatelessWidget {
  final String text;

  const LoginFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTheme.body(13.5, weight: FontWeight.w600),
    );
  }
}

/// Shared look of the email and password boxes.
/// [accent] is the focus colour (teal for students, amber for drivers).
InputDecoration loginFieldDecoration({
  required String hint,
  required IconData icon,
  required bool hasError,
  required Color accent,
  Widget? suffix,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: AppTheme.body(14.5, color: AppTheme.mutedColor),
    prefixIcon: Icon(icon, size: 21, color: AppTheme.mutedColor),
    suffixIcon: suffix,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: hasError ? AppTheme.errorColor : AppTheme.borderColor,
        width: hasError ? 1.4 : 1,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: hasError ? AppTheme.errorColor : accent,
        width: 1.6,
      ),
    ),
  );
}

class LoginEmailField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final String? error;
  final Color accent;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  const LoginEmailField({
    super.key,
    required this.controller,
    required this.hint,
    required this.error,
    required this.accent,
    required this.onChanged,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autocorrect: false,
      autofillHints: const [AutofillHints.email],
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: AppTheme.body(15, color: AppTheme.darkColor),
      decoration: loginFieldDecoration(
        hint: hint,
        icon: Icons.mail_outline_rounded,
        hasError: error != null,
        accent: accent,
      ),
    );
  }
}

class LoginPasswordField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool obscure;
  final String? error;
  final Color accent;
  final VoidCallback onToggleObscure;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  const LoginPasswordField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.obscure,
    required this.error,
    required this.accent,
    required this.onToggleObscure,
    required this.onChanged,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscure,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.password],
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: AppTheme.body(15, color: AppTheme.darkColor),
      decoration: loginFieldDecoration(
        hint: 'Enter your password',
        icon: Icons.lock_outline_rounded,
        hasError: error != null,
        accent: accent,
        suffix: IconButton(
          onPressed: onToggleObscure,
          tooltip: obscure ? 'Show password' : 'Hide password',
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 21,
            color: AppTheme.mutedColor,
          ),
        ),
      ),
    );
  }
}

/// Red line under a field ("Enter your password.").
class LoginFieldError extends StatelessWidget {
  final String message;

  const LoginFieldError(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 15,
            color: AppTheme.errorColor,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              message,
              style: AppTheme.body(12.5, color: AppTheme.errorColor),
            ),
          ),
        ],
      ),
    );
  }
}
