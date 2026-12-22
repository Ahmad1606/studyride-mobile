import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../../app/themes/app_theme.dart';
import '../../bus_route/views/bus_route_detail_view.dart';
import '../controllers/live_track_controller.dart';
import '../controllers/stop_alert_controller.dart';
import '../models/live_bus_model.dart';

class LiveTrackView extends StatefulWidget {
  const LiveTrackView({super.key});

  @override
  State<LiveTrackView> createState() => _LiveTrackViewState();
}

class _LiveTrackViewState extends State<LiveTrackView> {
  static const List<Color> _routeColors = [
    AppTheme.primaryColor,
    Color(0xFF3B82F6),
    Color(0xFF22C55E),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
  ];

  // Used only when no bus or stop has coordinates yet.
  static const LatLng _defaultCenter = LatLng(3.5436, 103.4289);

  static const Color _liveColor = Color(0xFF059669);
  static const Color _offlineColor = Color(0xFFD97706);

  final MapController _mapController = MapController();
  bool _mapReady = false;
  int? _lastCenteredOperationId;

  late final LiveTrackController controller;

  /// "Notify me when the bus reaches my stop".
  late final StopAlertController alerts;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<LiveTrackController>()
        ? Get.find<LiveTrackController>()
        : Get.put(LiveTrackController());
    alerts = StopAlertController.to;
  }

  Color _colorFor(LiveBusModel bus) =>
      _routeColors[(bus.scheduleId - 1).abs() % _routeColors.length];

  // ============================================================
  // MAP CENTERING
  // ============================================================

  void _scheduleCenter(LiveBusModel bus) {
    if (_lastCenteredOperationId == bus.operationId) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _centerOn(bus));
  }

  void _centerOn(LiveBusModel? bus) {
    if (!_mapReady || bus == null) {
      return;
    }

    // Fit the whole road line (it passes every stop) and the bus.
    final points = <LatLng>[
      ...bus.routeLine,
      if (bus.position != null) bus.position!,
    ];

    if (points.isEmpty) {
      return;
    }

    if (points.length == 1) {
      _mapController.move(points.first, 16);
    } else {
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: points,
          // Extra space on the right for the zoom buttons, top for the status pill.
          padding: const EdgeInsets.fromLTRB(36, 48, 56, 36),
          maxZoom: 17,
        ),
      );
    }

    _lastCenteredOperationId = bus.operationId;
  }

  String _statusLabel(LiveBusModel bus) {
    if (bus.position == null) {
      return 'Waiting for GPS';
    }
    return bus.isLive ? 'Live' : 'No signal';
  }

  Color _statusColor(LiveBusModel bus) {
    if (bus.position == null) {
      return AppTheme.mutedColor;
    }
    return bus.isLive ? _liveColor : _offlineColor;
  }

  void _zoom(double delta) {
    if (!_mapReady) {
      return;
    }

    final camera = _mapController.camera;
    final newZoom = (camera.zoom + delta).clamp(3.0, 19.0);
    _mapController.move(camera.center, newZoom);
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        top: false,
        child: Obx(() {
          final buses = controller.buses.toList();
          final selected = controller.selectedBus;

          if (selected != null) {
            _scheduleCenter(selected);
          }

          return Column(
            children: [
              _buildHeader(buses.length),
              _buildMap(selected),
              if (buses.length > 1) _buildBusChips(buses, selected),
              Expanded(
                child: RefreshIndicator(
                  color: AppTheme.primaryColor,
                  onRefresh: controller.fetchLiveBuses,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    children: [_buildBody(buses, selected)],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildBody(List<LiveBusModel> buses, LiveBusModel? selected) {
    if (controller.isLoading.value && buses.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 24),
        child: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
      );
    }

    if (controller.errorMessage.value.isNotEmpty && buses.isEmpty) {
      return _buildMessage(
        title: 'Unable to load live buses',
        subtitle: controller.errorMessage.value,
        showRetry: true,
      );
    }

    if (selected == null) {
      return _buildMessage(
        title: 'No buses running right now',
        subtitle:
            'Buses appear here when a driver starts a trip. Pull down to refresh.',
        showRetry: false,
      );
    }

    // Alert set on a bus that is not the one shown.
    final a = alerts.alert.value;
    final bool alertElsewhere = a != null &&
        a.operationId != selected.operationId &&
        buses.any((b) => b.operationId == a.operationId);

    return Column(
      children: [
        if (alertElsewhere) _buildOtherBusAlertBanner(a),
        _buildSelectedBusPanel(selected),
      ],
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader(int count) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.darkColor,
            Color(0xFF1E3A56),
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Live Tracking',
                  style: TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  count == 0
                      ? 'No buses running now'
                      : count == 1
                          ? '1 bus running now'
                          : '$count buses running now',
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 11.5,
                    color: Colors.white54,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.15),
              border: Border.all(
                color: AppTheme.primaryColor.withOpacity(0.25),
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withOpacity(0.30),
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'LIVE',
                  style: TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // MAP
  // ============================================================

  Widget _buildMap(LiveBusModel? selected) {
    final color =
        selected != null ? _colorFor(selected) : AppTheme.primaryColor;

    final stops = selected?.stops ?? <LiveStopModel>[];
    final stopPoints = [
      for (final stop in stops)
        if (stop.position != null) stop.position!,
    ];

    // Road-following line (or straight lines if the server had none).
    final routeLine = selected?.routeLine ?? <LatLng>[];

    final busPosition = selected?.position;
    final initialCenter = busPosition ??
        (stopPoints.isNotEmpty ? stopPoints.first : _defaultCenter);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        height: 260,
        decoration: BoxDecoration(
          color: const Color(0xFFE8EEF4),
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
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: initialCenter,
                  initialZoom: 15,
                  onMapReady: () {
                    _mapReady = true;
                    _centerOn(controller.selectedBus);
                  },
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
                      for (var i = 0; i < stops.length; i++)
                        if (stops[i].position != null)
                          Marker(
                            point: stops[i].position!,
                            width: 18,
                            height: 18,
                            // Tap a stop: "Notify me" for the stops ahead.
                            child: GestureDetector(
                              onTap: selected == null
                                  ? null
                                  : () => _showStopPicker(selected),
                              child: _buildStopDot(
                                color,
                                passed: i < (selected?.currentIndex ?? 0),
                                current: i == (selected?.currentIndex ?? -1),
                              ),
                            ),
                          ),
                      if (busPosition != null)
                        Marker(
                          point: busPosition,
                          width: 46,
                          height: 46,
                          child: _buildBusMarker(color),
                        ),
                    ],
                  ),
                  const SimpleAttributionWidget(
                    source: Text(
                      'OpenStreetMap contributors',
                      style: TextStyle(fontSize: 9),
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
                  _buildMapButton(
                    child: const Text(
                      '+',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textColor,
                      ),
                    ),
                    onTap: () => _zoom(1),
                  ),
                  const SizedBox(height: 4),
                  _buildMapButton(
                    child: const Text(
                      '−',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textColor,
                      ),
                    ),
                    onTap: () => _zoom(-1),
                  ),
                  const SizedBox(height: 4),
                  _buildMapButton(
                    child: const Icon(
                      Icons.my_location_rounded,
                      size: 15,
                      color: AppTheme.textColor,
                    ),
                    onTap: () {
                      _lastCenteredOperationId = null;
                      _centerOn(controller.selectedBus);
                    },
                  ),
                ],
              ),
            ),

            // STATUS PILL
            if (selected != null)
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
                          color: _statusColor(selected),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        selected.updatedLabel,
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

  Widget _buildMapButton({
    required Widget child,
    required VoidCallback onTap,
  }) {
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

  Widget _buildStopDot(
    Color color, {
    required bool passed,
    required bool current,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: passed || current ? color : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: current ? Colors.white : color,
          width: current ? 3 : 2,
        ),
      ),
    );
  }

  Widget _buildBusMarker(Color color) {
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

  // ============================================================
  // BUS CHIPS
  // ============================================================

  Widget _buildBusChips(List<LiveBusModel> buses, LiveBusModel? selected) {
    return SizedBox(
      height: 76,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        scrollDirection: Axis.horizontal,
        itemCount: buses.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final bus = buses[index];
          final isSelected = bus.operationId == selected?.operationId;
          final routeColor = _colorFor(bus);

          return GestureDetector(
            onTap: () {
              controller.selectBus(bus);
              _lastCenteredOperationId = null;
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.darkColor : Colors.white,
                border: Border.all(
                  color: isSelected ? routeColor : const Color(0xFFE2E8F0),
                  width: isSelected ? 2 : 1.5,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? routeColor.withOpacity(0.20)
                        : const Color.fromRGBO(23, 37, 58, 0.05),
                    blurRadius: isSelected ? 12 : 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _statusColor(bus),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bus.plateLabel,
                        style: TextStyle(
                          fontFamily: AppTheme.headingFont,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isSelected ? Colors.white : AppTheme.darkColor,
                        ),
                      ),
                      SizedBox(
                        width: 80,
                        child: Text(
                          bus.scheduleName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFont,
                            fontSize: 9.5,
                            color: isSelected
                                ? Colors.white54
                                : AppTheme.mutedColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: routeColor.withOpacity(isSelected ? 0.20 : 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      bus.hasSeatLimit
                          ? (bus.isFull
                              ? 'Full'
                              : '${bus.seatsAvailable} seats')
                          : 'Open seating',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: routeColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // SELECTED BUS PANEL
  // ============================================================

  Widget _buildSelectedBusPanel(LiveBusModel bus) {
    final routeColor = _colorFor(bus);
    final seats = bus.seatsAvailable;
    final capacity = bus.capacity;
    final seatPercentage =
        capacity > 0 ? (seats / capacity).clamp(0.0, 1.0) : 0.0;

    Color seatColor;
    if (bus.isFull) {
      seatColor = const Color(0xFFDC2626);
    } else if (seats < 10) {
      seatColor = const Color(0xFFD97706);
    } else {
      seatColor = AppTheme.primaryColor;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(23, 37, 58, 0.07),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // BUS HEADER
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: routeColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: routeColor.withOpacity(0.20),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  bus.plateLabel,
                  style: TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: routeColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: _statusColor(bus),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            '${_statusLabel(bus)} · '
                            '${bus.busPlateNo ?? '-'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTheme.bodyFont,
                              fontSize: 10.5,
                              color: AppTheme.mutedColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      bus.scheduleName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 12,
                        color: AppTheme.textColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _openRouteDetails(bus, routeColor),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Details',
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          _buildNextStopBanner(bus),

          _buildStopAlert(bus),

          // SEAT AVAILABILITY
          const Text(
            'Seat Availability',
            style: TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 11,
              color: AppTheme.mutedColor,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                !bus.hasSeatLimit
                    ? 'No seat limit'
                    : (bus.isFull ? 'Bus is full' : '$seats seats available'),
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textColor,
                ),
              ),
              Text(
                bus.hasSeatLimit
                    ? '$capacity total'
                    : '${bus.passengers} on board',
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 11,
                  color: AppTheme.mutedColor,
                ),
              ),
            ],
          ),
          // No bar for open seating (nothing to fill up).
          if (bus.hasSeatLimit) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: seatPercentage,
                minHeight: 6,
                backgroundColor: const Color(0xFFF0F4F8),
                valueColor: AlwaysStoppedAnimation<Color>(seatColor),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _buildCheckInSection(bus),
          const SizedBox(height: 12),
          // DRIVER
          // LAST GPS UPDATE (no driver name: privacy)
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: Color(0xFFF5F7F9)),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.gps_fixed_rounded,
                  size: 15,
                  color: AppTheme.mutedColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Last update · ${bus.updatedLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 11.5,
                      color: AppTheme.textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STOP ALERT ("notify me when the bus reaches my stop")
  // ============================================================

  /// Alert set on another bus than the one shown: quick way back to it.
  Widget _buildOtherBusAlertBanner(StopAlert a) {
    return GestureDetector(
      onTap: () => controller.selectedOperationId.value = a.operationId,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: _liveColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _liveColor.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.notifications_active_rounded,
              size: 18,
              color: _liveColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Alert set: ${a.stopName} on ${a.busLabel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkColor,
                ),
              ),
            ),
            const Text(
              'View',
              style: TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _liveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// In the bus panel: "Notify me at my stop", or the alert that is set.
  Widget _buildStopAlert(LiveBusModel bus) {
    final a = alerts.alert.value;
    final bool onThisBus = a != null && a.operationId == bus.operationId;

    if (onThisBus) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        decoration: BoxDecoration(
          color: _liveColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _liveColor.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.notifications_active_rounded,
              size: 18,
              color: _liveColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                "We'll notify you at ${a.stopName}",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkColor,
                ),
              ),
            ),
            TextButton(
              onPressed: () => _showStopPicker(bus),
              style: TextButton.styleFrom(
                foregroundColor: _liveColor,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
              ),
              child: const Text('Change'),
            ),
            TextButton(
              onPressed: alerts.cancel,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
              ),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
    }

    // Nothing ahead of the bus: nothing to be notified about.
    if (bus.currentIndex + 1 >= bus.stops.length) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        width: double.infinity,
        height: 42,
        child: OutlinedButton.icon(
          onPressed:
              alerts.isStarting.value ? null : () => _showStopPicker(bus),
          icon: const Icon(Icons.notifications_none_rounded, size: 18),
          label: const Text(
            'Notify me at my stop',
            style: TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primaryColor,
            side: BorderSide(color: AppTheme.primaryColor.withOpacity(0.4)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
    );
  }

  /// Pick the stop to be notified at (only stops ahead of the bus).
  void _showStopPicker(LiveBusModel bus) {
    final color = _colorFor(bus);

    Get.bottomSheet(
      Container(
        constraints: BoxConstraints(maxHeight: Get.height * 0.75),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Notify me on ${bus.plateLabel}',
                style: const TextStyle(
                  fontFamily: AppTheme.headingFont,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkColor,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Pick your stop. You get an alert when the bus is '
                'approaching and when it arrives.',
                style: TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 12,
                  color: AppTheme.mutedColor,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: bus.stops.length,
                  itemBuilder: (context, i) {
                    final stop = bus.stops[i];
                    final bool ahead = i > bus.currentIndex;
                    final bool here = i == bus.currentIndex;
                    final bool watching = alerts.isWatching(bus, stop);
                    final int away = i - bus.currentIndex;

                    final String status = here
                        ? 'Bus is here'
                        : !ahead
                            ? 'Bus has passed this stop'
                            : away == 1
                                ? 'Next stop'
                                : '$away stops away';

                    return ListTile(
                      enabled: ahead,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 13,
                        backgroundColor: ahead
                            ? color.withOpacity(0.12)
                            : AppTheme.backgroundColor,
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFont,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: ahead ? color : AppTheme.mutedColor,
                          ),
                        ),
                      ),
                      title: Text(
                        stop.name,
                        style: TextStyle(
                          fontFamily: AppTheme.bodyFont,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color:
                              ahead ? AppTheme.darkColor : AppTheme.mutedColor,
                        ),
                      ),
                      subtitle: Text(
                        status,
                        style: const TextStyle(
                          fontFamily: AppTheme.bodyFont,
                          fontSize: 11.5,
                          color: AppTheme.mutedColor,
                        ),
                      ),
                      trailing: ahead
                          ? Icon(
                              watching
                                  ? Icons.notifications_active_rounded
                                  : Icons.notifications_none_rounded,
                              color: watching ? _liveColor : color,
                            )
                          : null,
                      onTap: ahead
                          ? () {
                              Navigator.of(context).pop();
                              alerts.start(bus, stop);
                            }
                          : null,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  // ============================================================
  // NEXT STOP BANNER
  // ============================================================

  Widget _buildNextStopBanner(LiveBusModel bus) {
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

  // ============================================================
  // CHECK-IN
  // ============================================================

  Widget _buildCheckInSection(LiveBusModel bus) {
    final submitting = controller.isSubmitting.value;
    final otherBus = controller.checkedInBus;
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
              color: _liveColor.withOpacity(0.08),
              border: Border.all(color: _liveColor.withOpacity(0.20)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: _liveColor,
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
                          color: _liveColor,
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
          _buildCheckInButton(
            label: 'Check Out',
            icon: Icons.logout_rounded,
            color: const Color(0xFFDC2626),
            outlined: true,
            loading: submitting,
            onTap: () => controller.checkOut(bus),
          ),
        ],
      );
    }

    // Checked in on a different running bus
    if (onOtherBus) {
      return _buildCheckInButton(
        label: 'Checked in on ${otherBus.plateLabel}',
        icon: Icons.info_outline_rounded,
        color: AppTheme.mutedColor,
        outlined: true,
        onTap: null,
      );
    }

    // Bus full
    if (bus.isFull) {
      return _buildCheckInButton(
        label: 'Bus is full',
        icon: Icons.block_rounded,
        color: AppTheme.mutedColor,
        outlined: true,
        onTap: null,
      );
    }

    return _buildCheckInButton(
      label: 'Check In to ${bus.plateLabel}',
      icon: Icons.how_to_reg_rounded,
      loading: submitting,
      onTap: () => controller.checkIn(bus),
    );
  }

  Widget _buildCheckInButton({
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    Color color = AppTheme.primaryColor,
    bool outlined = false,
    bool loading = false,
  }) {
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

  // ============================================================
  // HELPERS
  // ============================================================

  void _openRouteDetails(LiveBusModel bus, Color color) {
    // Loads the route this trip runs on and marks it "This trip".
    Get.to(
      () => BusRouteDetailView(
        scheduleId: bus.scheduleId,
        highlightScheduleId: bus.scheduleId,
        color: color,
      ),
    );
  }

  Widget _buildMessage({
    required String title,
    required String subtitle,
    required bool showRetry,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.headingFont,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 12,
              color: AppTheme.mutedColor,
            ),
          ),
          if (showRetry)
            TextButton(
              onPressed: () => controller.fetchLiveBuses(),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
              ),
              child: const Text(
                'Try again',
                style: TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
