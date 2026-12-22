import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../controllers/common/auth_controller.dart';

/// Login screen (refined 22 Nov 2026).
///
/// Student tab: "Sign in with UMPSA Google" (main), or email + password.
///   New students get an account automatically on their first Google
///   sign-in (student email domain checked by the server, no approval).
/// Driver tab: email + password (accounts are created by the admin).
/// The chosen tab is sent to the server, which refuses a wrong role
/// before creating a token.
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

  // Only used for the hint text; the server decides what is allowed.
  static const String studentDomain = 'adab.umpsa.edu.my';

  // ==============================================================
  // COLOURS
  // ==============================================================

  static const Color studentPrimary = Color(0xFF08BBD0);
  static const Color studentSecondary = Color(0xFF2C7C96);
  static const Color driverPrimary = Color(0xFFF59E0B);
  static const Color driverSecondary = Color(0xFFD97706);

  static const Color navy = Color(0xFF17253A);
  static const Color navyVariant = Color(0xFF1E3A56);
  static const Color textColor = Color(0xFF4B5A70);
  static const Color mutedColor = Color(0xFF8994A5);
  static const Color borderColor = Color(0xFFE2E8F0);
  static const Color errorColor = Color(0xFFDC2626);

  Color get primaryColor => isStudent ? studentPrimary : driverPrimary;
  Color get secondaryColor => isStudent ? studentSecondary : driverSecondary;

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
      role: isStudent ? 'student' : 'bus_driver',
    );

    if (!success || !mounted) return;

    // Students -> /home, bus drivers -> /driver-home.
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

  void forgotPassword() {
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
                      color: borderColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.lock_reset_rounded,
                    color: secondaryColor,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Forgot your password?',
                  style: TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isStudent
                      ? 'Students don\'t need a password: tap "Sign in with '
                          'UMPSA Google" and use your student Google account.'
                      : 'Contact the StudyRide admin to reset your password.',
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 14,
                    color: textColor,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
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
              _buildHeader(),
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

  // ==============================================================
  // HEADER: logo, app name, Student / Driver switch
  // ==============================================================

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 28,
        20,
        22,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [navy, navyVariant],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: primaryColor.withOpacity(0.35),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.directions_bus_rounded,
                  color: primaryColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'StudyRide',
                    style: TextStyle(
                      fontFamily: AppTheme.headingFont,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.1,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    'UMPSA Campus Shuttle',
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.70),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 22),
          _buildRoleSwitch(),
        ],
      ),
    );
  }

  Widget _buildRoleSwitch() {
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Row(
        children: [
          _buildRoleOption(
            label: 'Student',
            icon: Icons.school_rounded,
            selected: isStudent,
            color: studentPrimary,
            onTap: () => switchRole(true),
          ),
          _buildRoleOption(
            label: 'Driver',
            icon: Icons.badge_rounded,
            selected: !isStudent,
            color: driverPrimary,
            onTap: () => switchRole(false),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleOption({
    required String label,
    required IconData icon,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: color.withOpacity(0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 19,
                color: selected ? Colors.white : Colors.white.withOpacity(0.65),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color:
                      selected ? Colors.white : Colors.white.withOpacity(0.65),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==============================================================
  // FORM
  // ==============================================================

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isStudent ? 'Welcome, student' : 'Welcome, driver',
          style: const TextStyle(
            fontFamily: AppTheme.headingFont,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: navy,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isStudent
              ? 'Sign in with your UMPSA student Google account to track buses and check in.'
              : 'Sign in with the account the StudyRide admin created for you.',
          style: const TextStyle(
            fontFamily: AppTheme.bodyFont,
            fontSize: 14,
            color: mutedColor,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),

        // Server errors (wrong password, wrong domain, deactivated ...).
        Obx(() {
          final message = authController.loginError.value;
          if (message == null) return const SizedBox.shrink();

          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: _buildErrorBanner(message),
          );
        }),

        if (isStudent) ...[
          Obx(() => _buildGoogleButton()),
          const SizedBox(height: 10),
          const Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 15,
                color: mutedColor,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Only @$studentDomain accounts. New students get an account automatically.',
                  style: TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 12.5,
                    color: mutedColor,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _buildDivider('or sign in with email'),
          const SizedBox(height: 20),
        ],

        _buildLabel('Email'),
        const SizedBox(height: 8),
        _buildEmailField(),
        if (emailError != null) _buildFieldError(emailError!),
        const SizedBox(height: 16),

        _buildLabel('Password'),
        const SizedBox(height: 8),
        _buildPasswordField(),
        if (passwordError != null) _buildFieldError(passwordError!),
        const SizedBox(height: 10),

        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: forgotPassword,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Forgot password?',
              style: TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: secondaryColor,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),

        Obx(() => _buildSignInButton()),
        const SizedBox(height: 22),

        _buildFooterNote(),
      ],
    );
  }

  // ==============================================================
  // GOOGLE BUTTON (student main action)
  // ==============================================================

  Widget _buildGoogleButton() {
    final bool loading = authController.isGoogleLoading.value;
    final bool busy = loading || authController.isLoading.value;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: busy
                ? [
                    studentPrimary.withOpacity(0.6),
                    studentSecondary.withOpacity(0.6),
                  ]
                : const [studentPrimary, studentSecondary],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: busy
              ? null
              : [
                  BoxShadow(
                    color: studentPrimary.withOpacity(0.30),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: ElevatedButton(
          onPressed: busy ? null : signInWithGoogle,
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
                        color: studentSecondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Sign in with UMPSA Google',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ==============================================================
  // FIELDS
  // ==============================================================

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: AppTheme.bodyFont,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    required bool hasError,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
          fontFamily: AppTheme.bodyFont, fontSize: 14.5, color: mutedColor),
      prefixIcon: Icon(icon, size: 21, color: mutedColor),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: hasError ? errorColor : borderColor,
          width: hasError ? 1.4 : 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: hasError ? errorColor : primaryColor,
          width: 1.6,
        ),
      ),
    );
  }

  Widget _buildEmailField() {
    return TextField(
      controller: emailController,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autocorrect: false,
      autofillHints: const [AutofillHints.email],
      onChanged: (_) {
        if (emailError != null) setState(() => emailError = null);
      },
      onSubmitted: (_) => passwordFocus.requestFocus(),
      style: const TextStyle(
          fontFamily: AppTheme.bodyFont, fontSize: 15, color: navy),
      decoration: _fieldDecoration(
        hint: isStudent ? 'you@$studentDomain' : 'driver@example.com',
        icon: Icons.mail_outline_rounded,
        hasError: emailError != null,
      ),
    );
  }

  Widget _buildPasswordField() {
    return TextField(
      controller: passwordController,
      focusNode: passwordFocus,
      obscureText: obscurePassword,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.password],
      onChanged: (_) {
        if (passwordError != null) setState(() => passwordError = null);
      },
      onSubmitted: (_) => login(),
      style: const TextStyle(
          fontFamily: AppTheme.bodyFont, fontSize: 15, color: navy),
      decoration: _fieldDecoration(
        hint: 'Enter your password',
        icon: Icons.lock_outline_rounded,
        hasError: passwordError != null,
        suffix: IconButton(
          onPressed: () => setState(() => obscurePassword = !obscurePassword),
          tooltip: obscurePassword ? 'Show password' : 'Hide password',
          icon: Icon(
            obscurePassword
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 21,
            color: mutedColor,
          ),
        ),
      ),
    );
  }

  Widget _buildFieldError(String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 15, color: errorColor),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 12.5,
                  color: errorColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: errorColor.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: errorColor.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, size: 20, color: errorColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 13.5,
                color: Color(0xFF991B1B),
                height: 1.45,
              ),
            ),
          ),
          GestureDetector(
            onTap: authController.clearLoginError,
            child: const Icon(Icons.close_rounded, size: 18, color: mutedColor),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // SIGN IN BUTTON (email + password)
  // ==============================================================

  Widget _buildSignInButton() {
    final bool loading = authController.isLoading.value;
    final bool busy = loading || authController.isGoogleLoading.value;

    final Widget child = loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: isStudent ? studentSecondary : Colors.white,
            ),
          )
        : Text(
            isStudent ? 'Sign in with email' : 'Sign in as Driver',
            style: const TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          );

    // Student: Google is the main action, so email sign-in is outlined.
    if (isStudent) {
      return SizedBox(
        width: double.infinity,
        height: 54,
        child: OutlinedButton(
          onPressed: busy ? null : login,
          style: OutlinedButton.styleFrom(
            foregroundColor: studentSecondary,
            backgroundColor: Colors.white,
            side: const BorderSide(color: studentPrimary, width: 1.4),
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
                    driverPrimary.withOpacity(0.6),
                    driverSecondary.withOpacity(0.6),
                  ]
                : const [driverPrimary, driverSecondary],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: busy
              ? null
              : [
                  BoxShadow(
                    color: driverPrimary.withOpacity(0.30),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: ElevatedButton(
          onPressed: busy ? null : login,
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
  }

  // ==============================================================
  // DIVIDER + FOOTER
  // ==============================================================

  Widget _buildDivider(String text) {
    return Row(
      children: [
        const Expanded(child: Divider(color: borderColor, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            text,
            style: const TextStyle(
                fontFamily: AppTheme.bodyFont, fontSize: 13, color: mutedColor),
          ),
        ),
        const Expanded(child: Divider(color: borderColor, thickness: 1)),
      ],
    );
  }

  Widget _buildFooterNote() {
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
        color: primaryColor.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primaryColor.withOpacity(0.20)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isStudent
                ? Icons.info_outline_rounded
                : Icons.support_agent_rounded,
            size: 20,
            color: secondaryColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: '$title ',
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: navy,
                      height: 1.45,
                    ),
                  ),
                  TextSpan(
                    text: message,
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 13.5,
                      color: textColor,
                      height: 1.45,
                    ),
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
