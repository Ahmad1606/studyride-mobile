import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import '../../core/services/location_background_service.dart';
import '../../core/utils/app_feedback.dart';
import '../../models/driver_operation_model.dart';
import '../common/auth_controller.dart';
import 'driver_base_controller.dart';

/// GPS sharing for the running trip. The background service sends the
/// position every 10 seconds, also with the screen off or the app closed.
class DriverLocationController extends DriverBaseController {
  /// GPS broadcasting on/off.
  final locationActive = false.obs;
  final isStartingLocation = false.obs;
  final locationSessionStarted = Rxn<DateTime>();
  final lastLocationSent = Rxn<DateTime>();

  /// Speed from the phone's GPS in km/h. Shown only, not stored.
  final currentSpeedKmh = RxnDouble();

  /// Last problem while sending (e.g. no GPS signal). Sharing keeps retrying.
  final locationError = RxnString();

  static const Duration locationInterval = LocationBackgroundService.interval;

  StreamSubscription<Map<String, dynamic>?>? _gpsUpdateSub;
  StreamSubscription<Map<String, dynamic>?>? _gpsStoppedSub;

  /// One-time tip: set Battery to Unrestricted so the phone does not stop sharing.
  final showBatteryTip = false.obs;

  @override
  void onInit() {
    super.onInit();
    _listenToLocationService();
    _loadBatteryTip();
    _restoreSharingState();
  }

  @override
  void onClose() {
    // Only stop listening. Sharing keeps running in the background service
    // until the driver taps Stop Sharing or completes the trip.
    _gpsUpdateSub?.cancel();
    _gpsStoppedSub?.cancel();
    super.onClose();
  }

  String get speedLabel {
    final speed = currentSpeedKmh.value;

    if (!locationActive.value || speed == null) return '-- km/h';

    return '${speed.round()} km/h';
  }

  /// Checks GPS + permission, then starts the background service. It sends
  /// the position every 10 seconds, also with the screen off or the app
  /// closed, until the driver taps Stop Sharing or completes the trip.
  Future<void> startLocationSharing() async {
    if (locationActive.value || isStartingLocation.value) return;

    final operation = tripController.activeOperation.value;

    if (operation == null) {
      AppFeedback.error(
        'Location Sharing',
        'Start a trip before sharing your location.',
      );
      return;
    }

    try {
      isStartingLocation.value = true;
      locationError.value = null;

      final bool serviceOn = await Geolocator.isLocationServiceEnabled();

      if (!serviceOn) {
        AppFeedback.error(
          'Location Sharing',
          'Turn on location (GPS) on your phone first.',
        );
        await Geolocator.openLocationSettings();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        AppFeedback.error(
          'Location Sharing',
          'Location permission is needed to share the bus location.',
        );
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        AppFeedback.error(
          'Location Sharing',
          'Location permission is blocked. Allow it in the app settings.',
        );
        await Geolocator.openAppSettings();
        return;
      }

      // Android 13+: allow the "sharing bus location" notification.
      await LocationBackgroundService.requestNotificationPermission();

      await LocationBackgroundService.start(operation.operationId);

      locationActive.value = true;
      locationSessionStarted.value ??= DateTime.now();
    } catch (e) {
      stopLocationSharing();
      AppFeedback.error('Location Sharing', 'Unable to start location sharing.');
    } finally {
      isStartingLocation.value = false;
    }
  }

  /// Stop Sharing button, Complete Trip, and "no active trip".
  void stopLocationSharing() {
    LocationBackgroundService.stop();
    _resetLocationState();
  }

  void _resetLocationState() {
    tripController.clearArrival();
    locationActive.value = false;
    currentSpeedKmh.value = null;
    locationSessionStarted.value = null;
    lastLocationSent.value = null;
    locationError.value = null;
  }

  /// Called by the trip controller after loadOperation (app opened, refresh):
  /// stops sharing when there is no active trip, restarts it if the app
  /// was force-stopped while sharing.
  Future<void> syncWithTrip() async {
    final operation = tripController.activeOperation.value;
    final bool running = await LocationBackgroundService.isRunning();
    final int? saved = await LocationBackgroundService.savedOperationId();

    // No trip running: nothing to share.
    if (operation == null) {
      if (running || saved != null || locationActive.value) {
        stopLocationSharing();
      }
      return;
    }

    // The driver stopped sharing for this trip, or it belongs to an old trip.
    if (saved != operation.operationId) {
      if (running) await LocationBackgroundService.stop();
      if (locationActive.value) _resetLocationState();
      return;
    }

    // Still sharing in the background: just show it.
    if (running) {
      locationActive.value = true;
      locationSessionStarted.value ??= DateTime.now();
      return;
    }

    // Sharing was on but the service is gone (force stop): restart it.
    locationActive.value = false;
    await startLocationSharing();
  }

  /// Updates from the background service while the app is open.
  void _listenToLocationService() {
    _gpsUpdateSub = LocationBackgroundService.updates.listen((event) {
      if (event == null || !locationActive.value) return;

      final trip = tripController;

      final int? opId = int.tryParse('${event['operationId']}');
      if (opId != null && opId != trip.activeOperation.value?.operationId) {
        return;
      }

      final sentAt = DateTime.tryParse(event['sentAt']?.toString() ?? '');
      if (sentAt != null) lastLocationSent.value = sentAt;

      if (event.containsKey('speedKmh')) {
        final speed = event['speedKmh'];
        currentSpeedKmh.value = speed is num ? speed.toDouble() : null;
      }

      locationError.value = event['error']?.toString();

      // Keeps passengers / seats fresh, unless a trip action is running.
      final operation = event['operation'];
      if (operation is Map && !trip.isOperationBusy.value) {
        final updated = DriverOperationModel.fromJson(
          Map<String, dynamic>.from(operation),
        );
        final current = trip.activeOperation.value;

        // An update sent before Next Stop finished must not move the
        // stop back.
        if (current == null ||
            updated.operationId != current.operationId ||
            updated.currentStopIndex >= current.currentStopIndex) {
          trip.activeOperation.value = updated;
        }
      }

      // "Arrived at ...?" from the background service.
      if (event.containsKey('arrival')) {
        final arrival = event['arrival'];

        if (arrival is Map) {
          trip.arrivalBusRouteId.value =
              int.tryParse('${arrival['busRouteId']}');
          trip.arrivalStopName.value = arrival['stopName']?.toString();
        } else {
          trip.clearArrival();
        }
      }
    });

    _gpsStoppedSub = LocationBackgroundService.stopped.listen((event) async {
      final String reason = event?['reason']?.toString() ?? '';

      // Stop Sharing / Complete Trip: the app already reset the screen.
      if (reason == 'manual' || reason == 'missing') return;

      final int? opId = int.tryParse('${event?['operationId']}');
      if (opId != null &&
          opId != tripController.activeOperation.value?.operationId) {
        return;
      }

      _resetLocationState();

      if (reason == 'session') {
        await Get.find<AuthController>().handleSessionEnded();
        return;
      }

      if (reason == 'trip_ended') {
        AppFeedback.error(
          'Location Sharing',
          event?['message']?.toString() ?? 'This trip is no longer active.',
        );
        await tripController.loadOperation();
      }
    });
  }

  /// App opened offline: show sharing as on if the background service is
  /// still running. loadOperation() corrects it once the server answers.
  Future<void> _restoreSharingState() async {
    if (await LocationBackgroundService.isRunning()) {
      locationActive.value = true;
      locationSessionStarted.value ??= DateTime.now();
    }
  }

  Future<void> _loadBatteryTip() async {
    showBatteryTip.value = !(await LocationBackgroundService.batteryTipSeen());
  }

  Future<void> dismissBatteryTip() async {
    showBatteryTip.value = false;
    await LocationBackgroundService.markBatteryTipSeen();
  }

  /// App info page: Battery -> Unrestricted.
  Future<void> openBatterySettings() async {
    await dismissBatteryTip();
    await Geolocator.openAppSettings();
  }
}
