import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';
import '../../../models/live_bus_model.dart';

/// Check In / Check Out for the selected bus.
class CheckInSection extends StatelessWidget {
  final LiveBusModel bus;

  /// A check-in or check-out request is running.
  final bool submitting;

  /// The bus the student is checked in on (any running bus), or null.
  final LiveBusModel? checkedInBus;

  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;

  const CheckInSection({
    super.key,
    required this.bus,
    required this.submitting,
    required this.checkedInBus,
    required this.onCheckIn,
    required this.onCheckOut,
  });

  @override
  Widget build(BuildContext context) {
    final otherBus = checkedInBus;
    final onOtherBus =
        otherBus != null && otherBus.operationId != bus.operationId;

    // Already on this bus -> show status + Check Out
    if (bus.isCheckedIn) {
      return Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.successColor.withOpacity(0.08),
              border: Border.all(
                color: AppTheme.successColor.withOpacity(0.20),
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: AppTheme.successColor,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "You're checked in on this bus",
                        style: TextStyle(
                          fontFamily: AppTheme.bodyFont,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.successColor,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Check out when you get off so your seat is freed.',
                        style: TextStyle(
                          fontFamily: AppTheme.bodyFont,
                          fontSize: 10.5,
                          color: AppTheme.mutedColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _CheckInButton(
            label: 'Check Out',
            icon: Icons.logout_rounded,
            color: AppTheme.errorColor,
            outlined: true,
            loading: submitting,
            onTap: onCheckOut,
          ),
        ],
      );
    }

    // Checked in on a different running bus
    if (onOtherBus) {
      return _CheckInButton(
        label: 'Checked in on ${otherBus.plateLabel}',
        icon: Icons.info_outline_rounded,
        color: AppTheme.mutedColor,
        outlined: true,
        onTap: null,
      );
    }

    // Bus full
    if (bus.isFull) {
      return const _CheckInButton(
        label: 'Bus is full',
        icon: Icons.block_rounded,
        color: AppTheme.mutedColor,
        outlined: true,
        onTap: null,
      );
    }

    return _CheckInButton(
      label: 'Check In to ${bus.plateLabel}',
      icon: Icons.how_to_reg_rounded,
      loading: submitting,
      onTap: onCheckIn,
    );
  }
}

class _CheckInButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final Color color;
  final bool outlined;
  final bool loading;

  const _CheckInButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.color = AppTheme.primaryColor,
    this.outlined = false,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = outlined ? color : Colors.white;

    return GestureDetector(
      onTap: (onTap == null || loading) ? null : onTap,
      child: Opacity(
        opacity: onTap == null ? 0.6 : 1,
        child: Container(
          width: double.infinity,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: outlined
                ? null
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.primaryColor,
                      AppTheme.secondaryColor,
                    ],
                  ),
            color: outlined ? color.withOpacity(0.04) : null,
            border: outlined
                ? Border.all(color: color.withOpacity(0.35), width: 1.5)
                : null,
            borderRadius: BorderRadius.circular(14),
            boxShadow: outlined
                ? null
                : [
                    BoxShadow(
                      color: AppTheme.primaryColor.withOpacity(0.30),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: loading
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 18, color: foreground),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: foreground,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
