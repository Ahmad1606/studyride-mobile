import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../app/themes/app_theme.dart';
import '../../controllers/student/live_track_controller.dart';
import '../../controllers/student/stop_alert_controller.dart';
import '../../models/live_bus_model.dart';
import '../../widgets/student/live_track/bus_chips.dart';
import '../../widgets/student/live_track/live_bus_style.dart';
import '../../widgets/student/live_track/live_track_header.dart';
import '../../widgets/student/live_track/live_track_map.dart';
import '../../widgets/student/live_track/live_track_message.dart';
import '../../widgets/student/live_track/selected_bus_panel.dart';
import '../../widgets/student/live_track/stop_alert_card.dart';
import 'bus_route_detail_view.dart';

/// Live tab: map + running buses. Keeps the state (selected bus,
/// map camera) and puts the pieces from widgets/student/live_track together.
class LiveTrackView extends StatefulWidget {
  const LiveTrackView({super.key});

  @override
  State<LiveTrackView> createState() => _LiveTrackViewState();
}

class _LiveTrackViewState extends State<LiveTrackView> {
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

  // ============================================================
  // MAP CAMERA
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

  void _zoom(double delta) {
    if (!_mapReady) {
      return;
    }

    final camera = _mapController.camera;
    final newZoom = (camera.zoom + delta).clamp(3.0, 19.0);
    _mapController.move(camera.center, newZoom);
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  void _showStopPicker(LiveBusModel bus) {
    showStopPickerSheet(
      bus: bus,
      color: LiveBusStyle.routeColor(bus),
      isWatching: (stop) => alerts.isWatching(bus, stop),
      onPick: (stop) => alerts.start(bus, stop),
    );
  }

  void _openRouteDetails(LiveBusModel bus) {
    // Loads the route this trip runs on and marks it "This trip".
    Get.to(
      () => BusRouteDetailView(
        scheduleId: bus.scheduleId,
        highlightScheduleId: bus.scheduleId,
        color: LiveBusStyle.routeColor(bus),
      ),
    );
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
              LiveTrackHeader(count: buses.length),
              LiveTrackMap(
                selected: selected,
                mapController: _mapController,
                onMapReady: () {
                  _mapReady = true;
                  _centerOn(controller.selectedBus);
                },
                onZoomIn: () => _zoom(1),
                onZoomOut: () => _zoom(-1),
                onRecenter: () {
                  _lastCenteredOperationId = null;
                  _centerOn(controller.selectedBus);
                },
                onStopTap: _showStopPicker,
              ),
              if (buses.length > 1)
                BusChips(
                  buses: buses,
                  selected: selected,
                  onSelect: (bus) {
                    controller.selectBus(bus);
                    _lastCenteredOperationId = null;
                  },
                ),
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

  /// Called inside the Obx above, so every Rx read here is watched.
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
      return LiveTrackMessage(
        title: 'Unable to load live buses',
        subtitle: controller.errorMessage.value,
        onRetry: () => controller.fetchLiveBuses(),
      );
    }

    if (selected == null) {
      return const LiveTrackMessage(
        title: 'No buses running right now',
        subtitle:
            'Buses appear here when a driver starts a trip. Pull down to refresh.',
      );
    }

    // Alert set on a bus that is not the one shown.
    final a = alerts.alert.value;
    final bool alertElsewhere = a != null &&
        a.operationId != selected.operationId &&
        buses.any((b) => b.operationId == a.operationId);

    return Column(
      children: [
        if (alertElsewhere)
          OtherBusAlertBanner(
            alert: a,
            onView: () => controller.selectedOperationId.value = a.operationId,
          ),
        SelectedBusPanel(
          bus: selected,
          alert: a,
          alertStarting: alerts.isStarting.value,
          onPickStop: () => _showStopPicker(selected),
          onCancelAlert: alerts.cancel,
          submitting: controller.isSubmitting.value,
          checkedInBus: controller.checkedInBus,
          onCheckIn: () => controller.checkIn(selected),
          onCheckOut: () => controller.checkOut(selected),
          onDetails: () => _openRouteDetails(selected),
        ),
      ],
    );
  }
}
