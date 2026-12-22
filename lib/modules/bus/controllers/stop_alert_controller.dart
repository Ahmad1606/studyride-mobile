import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/themes/app_theme.dart';
import '../../../core/services/location_background_service.dart';
import '../../auth/controllers/auth_controller.dart';
import '../models/live_bus_model.dart';

/// The student's stop alert ("notify me when the bus reaches my stop").
class StopAlert {
  final int operationId;
  final int busRouteId;
  final String stopName;
  final String busLabel;

  const StopAlert({
    required this.operationId,
    required this.busRouteId,
    required this.stopName,
    required this.busLabel,
  });

  factory StopAlert.fromMap(Map<String, dynamic> map) {
    return StopAlert(
      operationId: int.tryParse('${map['operationId']}') ?? 0,
      busRouteId: int.tryParse('${map['busRouteId']}') ?? 0,
      stopName: map['stopName']?.toString() ?? 'your stop',
      busLabel: map['busLabel']?.toString() ?? 'The bus',
    );
  }
}

/// App side of the stop alert. The watching itself runs in the
/// background service (LocationBackgroundService, "stop_alert" mode), so
/// it keeps going with the screen off or the app swiped away.
class StopAlertController extends GetxController with WidgetsBindingObserver {
  static StopAlertController get to => Get.isRegistered<StopAlertController>()
      ? Get.find<StopAlertController>()
      : Get.put(StopAlertController());

  static const String _introSeenKey = 'stop_alert_intro_seen';

  final alert = Rxn<StopAlert>();
  final isStarting = false.obs;

  StreamSubscription<Map<String, dynamic>?>? _stoppedSub;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _load();

    // The service ended the alert (arrived, trip ended, 60 min, logout).
    _stoppedSub = LocationBackgroundService.stopped.listen((event) async {
      if (event?['mode'] != LocationBackgroundService.modeStopAlert) return;

      alert.value = null;

      if (event?['reason'] == 'session' && Get.isRegistered<AuthController>()) {
        await Get.find<AuthController>().handleSessionEnded();
      }
    });
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _stoppedSub?.cancel();
    super.onClose();
  }

  /// Back from the background: the alert may have ended meanwhile.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final saved = await LocationBackgroundService.currentStopAlert();
    final bool running = await LocationBackgroundService.isRunning();

    if (saved != null && !running) {
      // Service gone (phone killed it): forget the alert.
      await LocationBackgroundService.clearStopAlert();
      alert.value = null;
      return;
    }

    alert.value = saved == null ? null : StopAlert.fromMap(saved);
  }

  bool isWatching(LiveBusModel bus, LiveStopModel stop) {
    final a = alert.value;
    return a != null &&
        a.operationId == bus.operationId &&
        a.busRouteId == stop.busRouteId;
  }

  /// Notify me: permissions, then start watching in the background.
  Future<void> start(LiveBusModel bus, LiveStopModel stop) async {
    if (isStarting.value) return;
    isStarting.value = true;

    try {
      if (!await _explainOnce()) return;

      // Android 13+: the alert itself is a notification.
      await LocationBackgroundService.requestNotificationPermission();

      // The background service is registered with Android as a location
      // service, so Android needs location permission to start it.
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _message(
          'Stop Alert',
          'Location permission is needed to keep the alert running '
              'with the screen off.',
        );

        if (permission == LocationPermission.deniedForever) {
          await Geolocator.openAppSettings();
        }
        return;
      }

      await LocationBackgroundService.startStopAlert(
        operationId: bus.operationId,
        busRouteId: stop.busRouteId,
        stopName: stop.name,
        busLabel: bus.plateLabel,
      );

      alert.value = StopAlert(
        operationId: bus.operationId,
        busRouteId: stop.busRouteId,
        stopName: stop.name,
        busLabel: bus.plateLabel,
      );

      _message(
        'Alert Set',
        "We'll notify you when ${bus.plateLabel} is approaching ${stop.name}.",
      );
    } on StateError catch (e) {
      _message('Stop Alert', e.message);
    } catch (_) {
      _message('Stop Alert', 'Unable to start the stop alert.');
    } finally {
      isStarting.value = false;
    }
  }

  Future<void> cancel() async {
    await LocationBackgroundService.cancelStopAlert();
    alert.value = null;
    _message('Alert Cancelled', 'You will not be notified for this stop.');
  }

  /// First time only: why we ask for notifications and location.
  Future<bool> _explainOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_introSeenKey) ?? false) return true;

    final bool? ok = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Stop alerts',
          style: TextStyle(
            fontFamily: AppTheme.headingFont,
            fontWeight: FontWeight.w700,
            color: AppTheme.darkColor,
          ),
        ),
        content: const Text(
          'StudyRide will watch the bus and notify you when it is '
          'approaching and when it arrives at your stop, even with the '
          'screen off.\n\nTo do this, allow notifications and location '
          'on the next screens.',
          style: TextStyle(
            fontFamily: AppTheme.bodyFont,
            fontSize: 13.5,
            height: 1.5,
            color: AppTheme.textColor,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (ok == true) await prefs.setBool(_introSeenKey, true);
    return ok == true;
  }

  void _message(String title, String message) {
    Get.snackbar(title, message, snackPosition: SnackPosition.BOTTOM);
  }
}
