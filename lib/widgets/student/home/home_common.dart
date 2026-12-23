import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';

/// Tab numbers of the student shell (HomeView's IndexedStack).
class HomeTabs {
  HomeTabs._();

  static const int home = 0;
  static const int schedule = 1;
  static const int track = 2;
  static const int routes = 3;
  static const int profile = 4;
}

/// "Live Buses ........ View all"
class HomeSectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onTap;

  const HomeSectionHeader(this.title, {super.key, this.action, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: AppTheme.heading(14)),
        const Spacer(),
        if (action != null)
          GestureDetector(
            onTap: onTap ?? () {},
            child: Text(
              action!,
              style: AppTheme.body(
                12,
                weight: FontWeight.w600,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
      ],
    );
  }
}

/// White card with a small spinner.
class HomeLoadingCard extends StatelessWidget {
  const HomeLoadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppTheme.primaryColor,
          ),
        ),
      ),
    );
  }
}

/// White card with one centred line of grey text.
class HomeEmptyCard extends StatelessWidget {
  final String message;

  const HomeEmptyCard(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: AppTheme.card(),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: AppTheme.body(12, color: AppTheme.mutedColor),
      ),
    );
  }
}
