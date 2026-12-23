import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import '../../controllers/driver/driver_schedule_controller.dart';
import '../../controllers/driver/driver_trip_controller.dart';
import '../../models/driver_schedule_model.dart';
import '../../widgets/driver/driver_ui.dart';
import '../../app/themes/app_theme.dart';

/// Assigned Route overlay (driver design spec, section 5).
/// The design's route schematic is a real OpenStreetMap map here,
/// drawn from the stops' Latitude / Longitude.
class AssignedRouteView extends StatelessWidget {
  const AssignedRouteView({super.key});

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: DriverColors.background,
      body: Obx(() {
        final schedule = _schedule.selected.value;
        final stops = _schedule.stops;

        return ListView(
          padding: EdgeInsets.zero,
          children: [
            DriverDetailHeader(
              title: schedule?.scheduleName ?? 'Assigned Route',
              subtitle: schedule == null
                  ? null
                  : '${schedule.scheduleCode} · ${stops.length} stops · '
                      '${schedule.durationLabel} service',
              badge: schedule == null
                  ? null
                  : DriverBadge(
                      text: schedule.scheduleCode,
                      color: DriverColors.routeBlue,
                      onDark: true,
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: schedule == null
                  ? const DriverMessageCard(
                      icon: Icons.alt_route_rounded,
                      title: 'No route assigned',
                      message:
                          'Ask the transport admin to assign you a schedule.',
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildMap(
                          stops,
                          _schedule.isDetailLoading.value,
                        ),
                        const SizedBox(height: 16),
                        _buildSummary(schedule),
                        const SizedBox(height: 16),
                        DriverSectionTitle(
                          'Stop Sequence',
                          trailing: Text(
                            '${stops.length} stops',
                            style: DriverUi.inter(
                              11.5,
                              color: DriverColors.muted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: DriverUi.card(),
                          child: DriverStopTimeline(
                            stops: stops,
                            currentIndex: _trip.currentStopIndex,
                            accent: DriverColors.routeBlue,
                            largeTerminals: true,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        );
      }),
    );
  }

  // ============================================================
  // OPENSTREETMAP
  // ============================================================

  Widget _buildMap(List<DriverStopModel> stops, bool loading) {
    final points = stops
        .where((stop) => stop.hasCoordinates)
        .map((stop) => LatLng(stop.latitude!, stop.longitude!))
        .toList();

    Widget content;

    if (points.isEmpty) {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            loading
                ? 'Loading map...'
                : 'No stop coordinates yet. Add latitude and longitude to the stops in the admin panel.',
            textAlign: TextAlign.center,
            style: DriverUi.inter(
              12,
              color: Colors.white.withOpacity(0.70),
            ),
          ),
        ),
      );
    } else {
      final MapOptions options = points.length == 1
          ? MapOptions(
              initialCenter: points.first,
              initialZoom: 16,
            )
          : MapOptions(
              initialCameraFit: CameraFit.coordinates(
                coordinates: points,
                padding: const EdgeInsets.all(36),
                maxZoom: 17,
              ),
            );

      content = FlutterMap(
        options: options,
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            // Required by the OpenStreetMap tile usage policy.
            userAgentPackageName: 'com.studyride.app',
          ),
          if (points.length > 1)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: points,
                  strokeWidth: 7,
                  color: DriverColors.navy.withOpacity(0.25),
                ),
                Polyline(
                  points: points,
                  strokeWidth: 4,
                  color: DriverColors.routeBlue,
                ),
              ],
            ),
          MarkerLayer(
            markers: List.generate(points.length, (index) {
              final bool terminal = index == 0 || index == points.length - 1;
              final double size = terminal ? 28 : 22;

              return Marker(
                point: points[index],
                width: size,
                height: size,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: terminal ? DriverColors.routeBlue : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: DriverColors.routeBlue,
                      width: 2.5,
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
                    '${index + 1}',
                    style: DriverUi.inter(
                      terminal ? 11 : 10,
                      weight: FontWeight.w800,
                      color: terminal ? Colors.white : DriverColors.routeBlue,
                    ),
                  ),
                ),
              );
            }),
          ),
          // OpenStreetMap requires visible attribution.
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
      );
    }

    return Container(
      height: 230,
      decoration: BoxDecoration(
        color: const Color(0xFF1A2F4A),
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }

  // ============================================================
  // ROUTE SUMMARY
  // ============================================================

  Widget _buildSummary(DriverScheduleModel schedule) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: DriverUi.card(),
      child: Row(
        children: [
          _buildSummaryItem('First Trip', schedule.startLabel),
          _buildSummaryItem('Last Trip', schedule.endLabel),
          _buildSummaryItem('Stops', '${schedule.stops.length}'),
          _buildSummaryItem('Duration', schedule.durationLabel),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DriverUi.poppins(14, weight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: DriverUi.inter(10, color: DriverColors.muted),
          ),
        ],
      ),
    );
  }
}

// Driver controllers used by this file (registered by the /driver-home route).
DriverScheduleController get _schedule => Get.find<DriverScheduleController>();
DriverTripController get _trip => Get.find<DriverTripController>();
