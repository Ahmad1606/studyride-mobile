import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../../app/routes/app_routes.dart';
import '../../report_feedback/views/report_feedback_view.dart';

class ProfileView extends StatelessWidget {
  ProfileView({super.key});

  final AuthController authController = Get.find<AuthController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          children: [
            Obx(() => _buildProfileHeader()),
            const SizedBox(height: 20),
            Obx(() => _buildAccountSection()),
            _buildSignOutButton(),
            const SizedBox(height: 14),
            const Text(
              'StudyRide v1.0.0',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
                color: Color(0xFFC4CBD6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================

  /// "Ahmad Ali bin Hamid" -> "AA", "Ahmad" -> "AH"
  String _initials(String? name) {
    if (name == null || name.trim().isEmpty) {
      return 'U';
    }

    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.length >= 2) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }

    final single = parts[0];
    return single.substring(0, single.length >= 2 ? 2 : 1).toUpperCase();
  }

  /// IsVerify may arrive as true/false or 1/0 from Laravel.
  bool get _isVerified {
    final dynamic value = authController.currentUser.value?.isVerify;
    return value == true || value == 1 || value == '1';
  }

  // ============================================================
  // PROFILE HEADER
  // ============================================================

  Widget _buildProfileHeader() {
    final user = authController.currentUser.value;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.darkColor,
            Color(0xFF1E3A56),
          ],
          transform: GradientRotation(
            160 * 3.1415926535 / 180,
          ),
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        children: [
          _buildAvatar(_initials(user?.userName)),
          const SizedBox(height: 14),
          Text(
            user?.userName ?? 'User',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            user?.userEmail ?? '-',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            user?.userMatricNo ?? '-',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              color: Colors.white38,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String initials) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.primaryColor,
                AppTheme.secondaryColor,
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withOpacity(0.35),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            initials,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        Positioned(
          right: -4,
          bottom: -4,
          child: GestureDetector(
            onTap: () => Get.toNamed(AppRoutes.editProfile),
            child: Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, 0.15),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: SvgPicture.string(
                  _editIcon,
                  width: 14,
                  height: 14,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // ACCOUNT SECTION
  // ============================================================

  Widget _buildAccountSection() {
    final user = authController.currentUser.value;
    final contact = user?.userContact;
    final verified = _isVerified;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildGroupLabel('ACCOUNT'),
          const SizedBox(height: 8),
          Container(
            decoration: _cardDecoration(),
            child: Column(
              children: [
                _buildMenuRow(
                  icon: _personIcon,
                  title: 'Personal Information',
                  subtitle: (contact == null || contact.isEmpty)
                      ? 'Name and contact number'
                      : 'Contact: $contact',
                  onTap: () => Get.toNamed(AppRoutes.editProfile),
                ),
                _buildMenuDivider(),
                _buildMenuRow(
                  icon: _idIcon,
                  // No matric card / admin approval any more: the UMPSA
                  // student email is the proof (Google sign-in).
                  title: 'Student Account',
                  subtitle: verified
                      ? 'Verified with your UMPSA student email'
                      : 'Not verified yet',
                  trailing: _buildStatusChip(verified),
                ),
                _buildMenuDivider(),
                _buildMenuRow(
                  icon: _lockIcon,
                  title: 'Change Password',
                  subtitle: 'Update your account password',
                  onTap: () => Get.toNamed(AppRoutes.changePassword),
                ),
                _buildMenuDivider(),
                _buildMenuRow(
                  icon: _feedbackIcon,
                  title: 'Report & Feedback',
                  subtitle: 'Rate a trip or report an issue',
                  onTap: () => Get.to(() => const ReportFeedbackView()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(bool verified) {
    final Color background =
        verified ? const Color(0xFFDCFDF5) : const Color(0xFFFEF3C7);
    final Color text =
        verified ? const Color(0xFF059669) : const Color(0xFFD97706);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        verified ? 'Verified' : 'Pending',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: text,
        ),
      ),
    );
  }

  Widget _buildGroupLabel(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
        color: AppTheme.mutedColor,
      ),
    );
  }

  // ============================================================
  // MENU ROW
  // ============================================================

  Widget _buildMenuRow({
    required String icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 13,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: SvgPicture.string(
                  icon,
                  width: 18,
                  height: 18,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.darkColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      color: AppTheme.mutedColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                SvgPicture.string(
                  _chevronIcon,
                  width: 16,
                  height: 16,
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 64,
      color: AppTheme.backgroundColor,
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color.fromRGBO(23, 37, 58, 0.07),
          blurRadius: 12,
          offset: Offset(0, 2),
        ),
      ],
    );
  }

  // ============================================================
  // SIGN OUT
  // ============================================================

  /// "Sign out?" confirm, same as the driver app.
  Future<void> _confirmSignOut() async {
    final bool? ok = await Get.dialog<bool>(
      Builder(
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Sign out?',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkColor,
            ),
          ),
          content: const Text(
            "You'll need to sign in again to see live buses.",
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              height: 1.45,
              color: AppTheme.textColor,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                  color: AppTheme.mutedColor,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(
                'Sign Out',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFDC2626),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      await authController.logout();
    }
  }

  Widget _buildSignOutButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: GestureDetector(
        onTap: _confirmSignOut,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color.fromRGBO(220, 38, 38, 0.04),
            border: Border.all(
              color: const Color.fromRGBO(220, 38, 38, 0.20),
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgPicture.string(
                _logoutIcon,
                width: 18,
                height: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'Sign Out',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFDC2626),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SVG ICONS
  // ============================================================

  static const String _editIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<path d="M4 20H8L19 9C20.1 7.9 20.1 6.1 19 5C17.9 3.9 16.1 3.9 15 5L4 16V20Z"
stroke="#08BBD0"
stroke-width="1.6"
stroke-linecap="round"
stroke-linejoin="round"/>
<path d="M13.5 6.5L17.5 10.5"
stroke="#08BBD0"
stroke-width="1.6"
stroke-linecap="round"/>
</svg>
''';

  static const String _personIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<circle cx="12" cy="8" r="3"
stroke="#8994A5"
stroke-width="1.5"/>
<path d="M5 20C5.8 16.4 8.1 14.5 12 14.5C15.9 14.5 18.2 16.4 19 20"
stroke="#8994A5"
stroke-width="1.5"
stroke-linecap="round"/>
</svg>
''';

  static const String _idIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<rect x="3" y="5" width="18" height="14" rx="2.5"
stroke="#8994A5"
stroke-width="1.5"/>
<circle cx="8" cy="11" r="2"
stroke="#8994A5"
stroke-width="1.5"/>
<path d="M13 10H18M13 14H17"
stroke="#8994A5"
stroke-width="1.5"
stroke-linecap="round"/>
</svg>
''';

  static const String _lockIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<rect x="5" y="10" width="14" height="10" rx="2"
stroke="#8994A5"
stroke-width="1.5"/>
<path d="M8 10V7C8 4.8 9.8 3 12 3C14.2 3 16 4.8 16 7V10"
stroke="#8994A5"
stroke-width="1.5"
stroke-linecap="round"/>
<circle cx="12" cy="15" r="1"
fill="#8994A5"/>
</svg>
''';

  static const String _chevronIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<path d="M9 6L15 12L9 18"
stroke="#C4CBD6"
stroke-width="1.6"
stroke-linecap="round"
stroke-linejoin="round"/>
</svg>
''';

  static const String _logoutIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<path d="M10 5H6C5.45 5 5 5.45 5 6V18C5 18.55 5.45 19 6 19H10"
stroke="#DC2626"
stroke-width="1.5"
stroke-linecap="round"/>
<path d="M13 8L17 12L13 16"
stroke="#DC2626"
stroke-width="1.5"
stroke-linecap="round"
stroke-linejoin="round"/>
<path d="M9 12H17"
stroke="#DC2626"
stroke-width="1.5"
stroke-linecap="round"/>
</svg>
''';

  static const String _feedbackIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<path d="M4 6.5C4 5.1 5.1 4 6.5 4H17.5C18.9 4 20 5.1 20 6.5V14.5C20 15.9 18.9 17 17.5 17H10L6 20V17H6.5C5.1 17 4 15.9 4 14.5V6.5Z"
stroke="#8994A5"
stroke-width="1.5"
stroke-linejoin="round"/>
<path d="M12 7.6L12.9 9.5L15 9.8L13.5 11.2L13.9 13.3L12 12.3L10.1 13.3L10.5 11.2L9 9.8L11.1 9.5L12 7.6Z"
stroke="#8994A5"
stroke-width="1.2"
stroke-linejoin="round"/>
</svg>
''';
}
