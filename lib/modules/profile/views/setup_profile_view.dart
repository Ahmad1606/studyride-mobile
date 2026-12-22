import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../auth/controllers/auth_controller.dart';

/// First-time setup, shown once after the first sign-in
/// (until IsSetupComplete is true on the server).
///
/// Student (Google sign-in): confirm name, phone number optional.
/// Bus driver: phone number optional + a new password of their own.
class SetupProfileView extends StatefulWidget {
  const SetupProfileView({super.key});

  @override
  State<SetupProfileView> createState() => _SetupProfileViewState();
}

class _SetupProfileViewState extends State<SetupProfileView> {
  final AuthController authController = Get.find<AuthController>();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _contactController;
  late final TextEditingController _emailController;
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _hidePassword = true;
  bool _hideConfirm = true;

  bool get _isDriver => authController.isBusDriver;

  @override
  void initState() {
    super.initState();

    final user = authController.currentUser.value;

    _nameController = TextEditingController(text: user?.userName ?? '');
    _contactController = TextEditingController(text: user?.userContact ?? '');
    _emailController = TextEditingController(text: user?.userEmail ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();

    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    await authController.completeSetup(
      userName: _nameController.text.trim(),
      userContact: _contactController.text.trim(),
      newPassword: _isDriver ? _passwordController.text : null,
      confirmPassword: _isDriver ? _confirmController.text : null,
    );
  }

  // Phone is optional; when filled it must look like a phone number.
  String? _validatePhone(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return null;

    if (!RegExp(r'^[0-9+\-\s]{7,20}$').hasMatch(text)) {
      return 'Enter a valid phone number, for example 012-3456789.';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    // No back button: setup must be finished (or the user signs out).
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      _isDriver
                          ? Icons.directions_bus_rounded
                          : Icons.waving_hand_rounded,
                      color: AppTheme.primaryColor,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Welcome to StudyRide',
                    style: TextStyle(
                      fontFamily: AppTheme.headingFont,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isDriver
                        ? 'Before you start, set your own password. The password from the admin will stop working.'
                        : 'Check your name and add a phone number if you like. You only do this once.',
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 13,
                      height: 1.45,
                      color: AppTheme.textColor,
                    ),
                  ),
                  const SizedBox(height: 26),
                  _label('Name'),
                  const SizedBox(height: 8),
                  _field(
                    controller: _nameController,
                    icon: Icons.person_outline_rounded,
                    hint: 'Your full name',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter your name.'
                        : null,
                  ),
                  const SizedBox(height: 18),
                  _label('Email'),
                  const SizedBox(height: 8),
                  _field(
                    controller: _emailController,
                    icon: Icons.email_outlined,
                    readOnly: true,
                  ),
                  const SizedBox(height: 18),
                  _label('Phone Number (optional)'),
                  const SizedBox(height: 8),
                  _field(
                    controller: _contactController,
                    icon: Icons.phone_outlined,
                    hint: 'e.g. 012-3456789',
                    keyboardType: TextInputType.phone,
                    validator: _validatePhone,
                  ),
                  if (_isDriver) ...[
                    const SizedBox(height: 18),
                    _label('New Password'),
                    const SizedBox(height: 8),
                    _field(
                      controller: _passwordController,
                      icon: Icons.lock_outline_rounded,
                      hint: 'At least 8 characters',
                      obscure: _hidePassword,
                      onToggleObscure: () =>
                          setState(() => _hidePassword = !_hidePassword),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'Please enter a new password.';
                        }
                        if (v.length < 8) {
                          return 'Use at least 8 characters.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    _label('Confirm New Password'),
                    const SizedBox(height: 8),
                    _field(
                      controller: _confirmController,
                      icon: Icons.lock_outline_rounded,
                      hint: 'Type the password again',
                      obscure: _hideConfirm,
                      onToggleObscure: () =>
                          setState(() => _hideConfirm = !_hideConfirm),
                      validator: (v) => v != _passwordController.text
                          ? 'The passwords do not match.'
                          : null,
                    ),
                  ],
                  const SizedBox(height: 30),
                  Obx(
                    () => SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed:
                            authController.isLoading.value ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          disabledBackgroundColor:
                              AppTheme.primaryColor.withOpacity(0.5),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: authController.isLoading.value
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : const Text(
                                'Continue',
                                style: TextStyle(
                                  fontFamily: AppTheme.bodyFont,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: () => authController.logout(),
                      child: const Text(
                        'Sign out',
                        style: TextStyle(
                          fontFamily: AppTheme.bodyFont,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.mutedColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: AppTheme.bodyFont,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppTheme.darkColor,
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required IconData icon,
    String? hint,
    bool readOnly = false,
    bool obscure = false,
    VoidCallback? onToggleObscure,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    OutlineInputBorder border(Color? color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: color == null
            ? BorderSide.none
            : BorderSide(color: color, width: width),
      );
    }

    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(
        fontFamily: AppTheme.bodyFont,
        fontSize: 13,
        color: AppTheme.darkColor,
      ),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, size: 20, color: AppTheme.mutedColor),
        suffixIcon: onToggleObscure == null
            ? null
            : IconButton(
                icon: Icon(
                  obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: AppTheme.mutedColor,
                ),
                onPressed: onToggleObscure,
              ),
        filled: true,
        fillColor: readOnly ? const Color(0xFFEFF2F5) : Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: border(null),
        enabledBorder: border(null),
        focusedBorder: border(AppTheme.primaryColor, 1.2),
        errorBorder: border(Colors.redAccent),
        focusedErrorBorder: border(Colors.redAccent),
      ),
    );
  }
}
