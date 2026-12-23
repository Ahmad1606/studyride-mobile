import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../app/themes/app_theme.dart';
import '../../../models/live_bus_model.dart';
import 'live_bus_style.dart';

/// The map card: road line, stops, the bus, zoom/recenter buttons and
/// the "last update" pill. The map camera is controlled by the view.
class LiveTrackMap extends StatelessWidget {
  /// Used only when no bus or stop has coordinates yet.
  static const LatLng defaultCenter = LatLng(3.5436, 103.4289);

  final LiveBusModel? selected;
  final MapController mapController;
  final VoidCallback onMapReady;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onRecenter;

  /// Tap on a stop: "Notify me" for the stops ahead.
  final ValueChanged<LiveBusModel> onStopTap;

  const LiveTrackMap({
    super.key,
    required this.selected,
    required this.mapController,
    required this.onMapReady,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onRecenter,
    required this.onStopTap,
  });

  @override
  Widget build(BuildContext context) {
    final bus = selected;
    final color =
        bus != null ? LiveBusStyle.routeColor(bus) : AppTheme.primaryColor;

    final stops = bus?.stops ?? <LiveStopModel>[];
    final stopPoints = [
      for (final stop in stops)
        if (stop.position != null) stop.position!,
    ];

    // Road-following line (or straight lines if the server had none).
    final routeLine = bus?.routeLine ?? <LatLng>[];

    final busPosition = bus?.position;
    final initialCenter = busPosition ??
        (stopPoints.isNotEmpty ? stopPoints.first : defaultCenter);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        height: 260,
        decoration: BoxDecoration(
          color: AppTheme.borderColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(23, 37, 58, 0.10),
              blurRadius: 20,
              offset: Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: mapController,
                options: MapOptions(
                  initialCenter: initialCenter,
                  initialZoom: 15,
                  onMapReady: onMapReady,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.studyride',
                  ),
                  if (routeLine.length >= 2)
                    PolylineLayer(
                      polylines: [
                        // White casing under the line so it reads on any tile.
                        Polyline(
                          points: routeLine,
                          color: Colors.white.withOpacity(0.9),
                          strokeWidth: 7,
                        ),
                        Polyline(
                          points: routeLine,
                          color: color.withOpacity(0.85),
                          strokeWidth: 4,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      // Numbered stops (1, 2, 3...) so the order reads on the map.
                      for (var i = 0; i < stops.length; i++)
                        if (stops[i].position != null)
                          Marker(
                            point: stops[i].position!,
                            width: i == (bus?.currentIndex ?? -1) ? 26 : 22,
                            height: i == (bus?.currentIndex ?? -1) ? 26 : 22,
                            child: GestureDetector(
                              onTap: bus == null ? null : () => onStopTap(bus),
                              child: _StopNumber(
                                number: i + 1,
                                color: color,
                                passed: i < (bus?.currentIndex ?? 0),
                                current: i == (bus?.currentIndex ?? -1),
                              ),
                            ),
                          ),
                      if (busPosition != null)
                        Marker(
                          point: busPosition,
                          width: 46,
                          height: 46,
                          child: _BusMarker(color: color),
                        ),
                    ],
                  ),
                  // OSM licence needs this credit; "flutter_map" is not required.
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      color: Colors.white.withOpacity(0.80),
                      child: const Text(
                        '© OpenStreetMap contributors',
                        style: TextStyle(
                          fontFamily: AppTheme.bodyFont,
                          fontSize: 9,
                          color: AppTheme.textColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ZOOM + RECENTER
            Positioned(
              top: 12,
              right: 12,
              child: Column(
                children: [
                  _MapButton(
                    onTap: onZoomIn,
                    child: const Text(
                      '+',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _MapButton(
                    onTap: onZoomOut,
                    child: const Text(
                      '−',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _MapButton(
                    onTap: onRecenter,
                    child: const Icon(
                      Icons.my_location_rounded,
                      size: 15,
                      color: AppTheme.textColor,
                    ),
                  ),
                ],
              ),
            ),

            // STATUS PILL
            if (bus != null)
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.90),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: LiveBusStyle.statusColor(bus),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        bus.updatedLabel,
                        style: const TextStyle(
                          fontFamily: AppTheme.bodyFont,
                          fontSize: 9.5,
                          color: AppTheme.textColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;

  const _MapButton({required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(23, 37, 58, 0.12),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class _StopNumber extends StatelessWidget {
  final int number;
  final Color color;
  final bool passed;
  final bool current;

  const _StopNumber({
    required this.number,
    required this.color,
    required this.passed,
    required this.current,
  });

  @override
  Widget build(BuildContext context) {
    // Ahead: white with a route-colour ring. Current: filled + white ring.
    // Passed: filled but faded.
    final Color fill = current
        ? color
        : passed
            ? color.withOpacity(0.45)
            : Colors.white;
    final Color text = (current || passed) ? Colors.white : color;

    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(
          color: current ? Colors.white : (passed ? Colors.white : color),
          width: current ? 3 : (passed ? 1.5 : 2),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(23, 37, 58, 0.25),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        '$number',
        style: TextStyle(
          fontFamily: AppTheme.bodyFont,
          fontSize: current ? 11 : 10,
          fontWeight: FontWeight.w800,
          color: text,
          height: 1,
        ),
      ),
    );
  }
}

class _BusMarker extends StatelessWidget {
  final Color color;

  const _BusMarker({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.20),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: const Icon(
          Icons.directions_bus_rounded,
          size: 17,
          color: Colors.white,
        ),
      ),
    );
  }
}
