import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../controllers/common/auth_controller.dart';
import '../../widgets/common/login/forgot_password_sheet.dart';
import '../../widgets/common/login/login_error_banner.dart';
import '../../widgets/common/login/login_fields.dart';
import '../../widgets/common/login/login_footer.dart';
import '../../widgets/common/login/login_google_button.dart';
import '../../widgets/common/login/login_header.dart';
import '../../widgets/common/login/login_sign_in_button.dart';
import '../../widgets/common/login/login_style.dart';

/// Sign in: students with UMPSA Google only, drivers with the
/// email and password the admin created. Pieces are in widgets/common/login.
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final FocusNode passwordFocus = FocusNode();

  final AuthController authController = Get.find<AuthController>();

  bool isStudent = true;
  bool obscurePassword = true;

  // Shown under the fields (client-side checks).
  String? emailError;
  String? passwordError;

  Color get primaryColor => LoginStyle.primary(isStudent);
  Color get secondaryColor => LoginStyle.secondary(isStudent);

  @override
  void initState() {
    super.initState();
    authController.clearLoginError();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    passwordFocus.dispose();
    super.dispose();
  }

  // ==============================================================
  // ACTIONS
  // ==============================================================

  void switchRole(bool student) {
    if (student == isStudent) return;

    setState(() {
      isStudent = student;
      emailError = null;
      passwordError = null;
    });

    authController.clearLoginError();
  }

  Future<void> login() async {
    FocusScope.of(context).unfocus();
    authController.clearLoginError();

    final email = emailController.text.trim();
    final password = passwordController.text;

    setState(() {
      emailError = email.isEmpty
          ? 'Enter your email address.'
          : (!email.contains('@') ? 'Enter a valid email address.' : null);
      passwordError = password.isEmpty ? 'Enter your password.' : null;
    });

    if (emailError != null || passwordError != null) return;

    final success = await authController.login(
      email: email,
      password: password,
      role: 'bus_driver', // only drivers use the email form
    );

    if (!success || !mounted) return;

    // Bus drivers -> /driver-home.
    Get.offAllNamed(authController.homeRoute);
  }

  Future<void> signInWithGoogle() async {
    FocusScope.of(context).unfocus();

    setState(() {
      emailError = null;
      passwordError = null;
    });

    final success = await authController.signInWithGoogle();

    if (!success || !mounted) return;

    Get.offAllNamed(authController.homeRoute);
  }

  // ==============================================================
  // BUILD
  // ==============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      resizeToAvoidBottomInset: true,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LoginHeader(isStudent: isStudent, onSwitchRole: switchRole),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                child: _buildForm(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isStudent ? 'Welcome, student' : 'Welcome, driver',
          style: AppTheme.heading(22, height: 1.2),
        ),
        const SizedBox(height: 6),
        Text(
          isStudent
              ? 'Sign in with your UMPSA student Google account to track buses and check in.'
              : 'Sign in with the account the StudyRide admin created for you.',
          style: AppTheme.body(14, color: AppTheme.mutedColor, height: 1.45),
        ),
        const SizedBox(height: 20),

        // Server errors (wrong password, wrong domain, deactivated ...).
        LoginErrorBanner(auth: authController),

        // Students sign in with UMPSA Google only.
        if (isStudent) ...[
          LoginGoogleButton(auth: authController, onPressed: signInWithGoogle),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 15,
                color: AppTheme.mutedColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Only @${LoginStyle.studentDomain} accounts. New students get an account automatically.',
                  style: AppTheme.body(
                    12.5,
                    color: AppTheme.mutedColor,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
        ],

        // Drivers sign in with the email and password from the admin.
        if (!isStudent) ...[
          const LoginFieldLabel('Email'),
          const SizedBox(height: 8),
          LoginEmailField(
            controller: emailController,
            hint: 'driver@example.com',
            error: emailError,
            accent: primaryColor,
            onChanged: (_) {
              if (emailError != null) setState(() => emailError = null);
            },
            onSubmitted: (_) => passwordFocus.requestFocus(),
          ),
          if (emailError != null) LoginFieldError(emailError!),
          const SizedBox(height: 16),

          const LoginFieldLabel('Password'),
          const SizedBox(height: 8),
          LoginPasswordField(
            controller: passwordController,
            focusNode: passwordFocus,
            obscure: obscurePassword,
            error: passwordError,
            accent: primaryColor,
            onToggleObscure: () =>
                setState(() => obscurePassword = !obscurePassword),
            onChanged: (_) {
              if (passwordError != null) setState(() => passwordError = null);
            },
            onSubmitted: (_) => login(),
          ),
          if (passwordError != null) LoginFieldError(passwordError!),
          const SizedBox(height: 10),

          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => showForgotPasswordSheet(context),
              style: TextButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Forgot password?',
                style: AppTheme.body(
                  13.5,
                  weight: FontWeight.w600,
                  color: secondaryColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          LoginSignInButton(auth: authController, onPressed: login),
          const SizedBox(height: 22),
        ],

        LoginFooterNote(isStudent: isStudent),
      ],
    );
  }
}
