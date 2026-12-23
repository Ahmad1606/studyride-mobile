import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';
import 'driver_style.dart';

// ==============================================================
// PROGRESS RING
// ==============================================================

class DriverProgressRing extends StatelessWidget {
  final double size;
  final double value;
  final Color color;
  final double strokeWidth;
  final Color trackColor;
  final Widget child;

  const DriverProgressRing({
    super.key,
    required this.size,
    required this.value,
    required this.color,
    required this.child,
    this.strokeWidth = 6,
    this.trackColor = Colors.white12,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: value.clamp(0.0, 1.0).toDouble(),
              strokeWidth: strokeWidth,
              color: color,
              backgroundColor: trackColor,
              strokeCap: StrokeCap.round,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

// ==============================================================
// PROGRESS BAR
// ==============================================================

class DriverProgressBar extends StatelessWidget {
  final double value;
  final bool onDark;
  final Gradient gradient;

  const DriverProgressBar({
    super.key,
    required this.value,
    this.onDark = false,
    this.gradient = DriverUi.primaryGradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 6,
      decoration: BoxDecoration(
        color:
            onDark ? Colors.white.withOpacity(0.10) : AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0).toDouble(),
          child: Container(
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
    );
  }
}
