import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../app/themes/app_theme.dart';
import '../../../models/live_bus_model.dart';

/// "Next Stop / Final Stop" with the distance from the bus.
class NextStopBanner extends StatelessWidget {
  final LiveBusModel bus;

  const NextStopBanner({super.key, required this.bus});

  @override
  Widget build(BuildContext context) {
    final next = bus.nextStopModel;
    final current = bus.currentStopModel;

    final title = next != null ? 'Next Stop' : 'Final Stop';
    final stopName = next?.name ?? current?.name ?? bus.currentStop ?? '-';
    final target = next?.position ?? current?.position;

    String distance = bus.position == null ? 'No GPS' : '-';
    final from = bus.position;
    if (from != null && target != null) {
      final meters = const Distance().as(LengthUnit.Meter, from, target);
      distance = meters < 1000
          ? '${meters.round()} m'
          : '${(meters / 1000).toStringAsFixed(1)} km';
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.06),
        border: Border.all(
          color: AppTheme.primaryColor.withOpacity(0.15),
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 10.5,
                    color: AppTheme.mutedColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  stopName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkColor,
                  ),
                ),
                if (current != null && next != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Now at ${current.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 10.5,
                      color: AppTheme.mutedColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'Distance',
                style: TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 10.5,
                  color: AppTheme.mutedColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                distance,
                style: TextStyle(
                  fontFamily: AppTheme.headingFont,
                  fontSize: bus.position == null ? 13 : 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryColor,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
