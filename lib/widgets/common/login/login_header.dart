import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';
import 'login_style.dart';

/// Dark header: logo, app name and the Student / Driver switch.
class LoginHeader extends StatelessWidget {
  final bool isStudent;
  final ValueChanged<bool> onSwitchRole;

  const LoginHeader({
    super.key,
    required this.isStudent,
    required this.onSwitchRole,
  });

  @override
  Widget build(BuildContext context) {
    final Color primary = LoginStyle.primary(isStudent);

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
          colors: [AppTheme.darkColor, AppTheme.heroColor],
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
                  color: primary.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: primary.withOpacity(0.35),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.directions_bus_rounded,
                  color: primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'StudyRide',
                    style: AppTheme.heading(
                      24,
                      color: Colors.white,
                      height: 1.1,
                    ).copyWith(letterSpacing: -0.3),
                  ),
                  Text(
                    'UMPSA Campus Shuttle',
                    style: AppTheme.body(
                      13,
                      color: Colors.white.withOpacity(0.70),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 22),
          _RoleSwitch(isStudent: isStudent, onSwitchRole: onSwitchRole),
        ],
      ),
    );
  }
}

class _RoleSwitch extends StatelessWidget {
  final bool isStudent;
  final ValueChanged<bool> onSwitchRole;

  const _RoleSwitch({required this.isStudent, required this.onSwitchRole});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        // Stretch so each option (and the white pill) fills the bar's height.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RoleOption(
            label: 'Student',
            icon: Icons.person_outline_rounded,
            selected: isStudent,
            color: LoginStyle.studentPrimary,
            onTap: () => onSwitchRole(true),
          ),
          _RoleOption(
            label: 'Driver',
            icon: Icons.directions_bus_outlined,
            selected: !isStudent,
            color: LoginStyle.driverPrimary,
            onTap: () => onSwitchRole(false),
          ),
        ],
      ),
    );
  }
}

/// One side of the switch.
/// Selected: white pill, icon and label in the role colour
/// (teal for Student, amber for Driver). Not selected: faded white.
class _RoleOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _RoleOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color content =
        selected ? color : Colors.white.withOpacity(0.45);

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 19, color: content),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppTheme.body(
                  15,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: content,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
