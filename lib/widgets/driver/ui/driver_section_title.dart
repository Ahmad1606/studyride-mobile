import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';

// ==============================================================
// SECTION TITLE
// ==============================================================

class DriverSectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const DriverSectionTitle(
    this.title, {
    super.key,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTheme.heading(14),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}
