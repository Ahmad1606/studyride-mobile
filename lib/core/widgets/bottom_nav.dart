import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/themes/app_theme.dart';

class StudyRideBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const StudyRideBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Color(0xFFF0F4F8),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(23, 37, 58, 0.07),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _buildStandardTab(
              index: 0,
              label: 'Home',
              icon: _homeIcon,
            ),
          ),
          Expanded(
            child: _buildStandardTab(
              index: 1,
              label: 'Schedule',
              icon: _scheduleIcon,
            ),
          ),
          Expanded(
            child: _buildTrackTab(),
          ),
          Expanded(
            child: _buildStandardTab(
              index: 3,
              label: 'Routes',
              icon: _routesIcon,
            ),
          ),
          Expanded(
            child: _buildStandardTab(
              index: 4,
              label: 'Profile',
              icon: _profileIcon,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStandardTab({
    required int index,
    required String label,
    required String icon,
  }) {
    final bool isActive = currentIndex == index;

    return GestureDetector(
      onTap: () => onTap(index),
      child: AnimatedScale(
        scale: isActive ? 0.9 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.string(
                icon,
                width: 22,
                height: 22,
                colorFilter: ColorFilter.mode(
                  isActive ? AppTheme.primaryColor : AppTheme.mutedColor,
                  BlendMode.srcIn,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 9.5,
                  letterSpacing: 0.2,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: isActive ? AppTheme.primaryColor : AppTheme.mutedColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrackTab() {
    final bool isActive = currentIndex == 2;

    return GestureDetector(
      onTap: () => onTap(2),
      child: AnimatedScale(
        scale: isActive ? 0.9 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.primaryColor,
                AppTheme.secondaryColor,
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withOpacity(0.4),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: SvgPicture.string(
              _trackIcon,
              width: 22,
              height: 22,
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // HOME
  // ============================================================

  static const String _homeIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<path d="M3.5 10.5L12 3.5L20.5 10.5V20
C20.5 20.55 20.05 21 19.5 21H4.5
C3.95 21 3.5 20.55 3.5 20V10.5Z"
stroke="currentColor"
stroke-width="1.6"
stroke-linecap="round"
stroke-linejoin="round"/>
<path d="M9.5 21V14.5H14.5V21"
stroke="currentColor"
stroke-width="1.5"
stroke-linejoin="round"/>
</svg>
''';

  // ============================================================
  // SCHEDULE
  // ============================================================

  static const String _scheduleIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<rect x="4" y="5" width="16" height="16" rx="3"
stroke="currentColor"
stroke-width="1.6"/>
<path d="M8 3V7M16 3V7"
stroke="currentColor"
stroke-width="1.6"
stroke-linecap="round"/>
<path d="M4 10H20"
stroke="currentColor"
stroke-width="1.5"/>
<path d="M8 14H8.01M12 14H12.01M16 14H16.01"
stroke="currentColor"
stroke-width="1.6"
stroke-linecap="round"/>
</svg>
''';

  // ============================================================
  // ROUTES
  // ============================================================

  static const String _routesIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<circle cx="6" cy="17" r="2.5"
stroke="currentColor"
stroke-width="1.6"/>
<circle cx="18" cy="7" r="2.5"
stroke="currentColor"
stroke-width="1.6"/>
<path d="M8.5 17C13 17 10.5 7 15.5 7"
stroke="currentColor"
stroke-width="1.6"
stroke-linecap="round"/>
</svg>
''';

  // ============================================================
  // PROFILE
  // ============================================================

  static const String _profileIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<circle cx="12" cy="8" r="3.2"
stroke="currentColor"
stroke-width="1.6"/>
<path d="M5.5 20C6.2 16.2 8.4 14.5 12 14.5
C15.6 14.5 17.8 16.2 18.5 20"
stroke="currentColor"
stroke-width="1.6"
stroke-linecap="round"/>
</svg>
''';

  // ============================================================
  // TRACK
  // ============================================================

  static const String _trackIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">

<circle cx="12" cy="12" r="5.5"
stroke="white"
stroke-width="1.6"
stroke-dasharray="3 2"
stroke-opacity="0.6"/>

<circle cx="12" cy="12" r="2.5"
fill="white"/>

<path d="M12 2V5"
stroke="white"
stroke-width="1.6"
stroke-linecap="round"/>

<path d="M12 19V22"
stroke="white"
stroke-width="1.6"
stroke-linecap="round"/>

<path d="M2 12H5"
stroke="white"
stroke-width="1.6"
stroke-linecap="round"/>

<path d="M19 12H22"
stroke="white"
stroke-width="1.6"
stroke-linecap="round"/>

</svg>
''';
}
