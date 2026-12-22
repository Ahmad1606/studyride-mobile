import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import '../../../core/services/api_service.dart';
import '../../../core/services/storage_servic.dart';
import '../models/live_bus_model.dart';
import '../../report_feedback/widgets/trip_feedback_sheet.dart';

/// Live buses for the student app.
///
/// Polling: every 10 s on the Live tab, every 30 s on other tabs (Home,
/// Schedule and Routes still show Live chips), paused while the app is
/// in the background, and refreshed at once when the student comes back.
class LiveTrackController extends GetxController with WidgetsBindingObserver {
  static const Duration liveTabInterval = Duration(seconds: 10);
  static const Duration otherTabInterval = Duration(seconds: 30);

  final buses = <LiveBusModel>[].obs;

  /// Check-in radius in metres from the server, null = off (demo).
  final checkInRadius = RxnInt();
  final selectedOperationId = RxnInt();
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;

  Timer? _timer;
  bool _isFetching = false;
  bool _liveTabVisible = false;
  bool _inForeground = true;

  LiveBusModel? get selectedBus {
    if (buses.isEmpty) {
      return null;
    }

    final id = selectedOperationId.value;

    for (final bus in buses) {
      if (bus.operationId == id) {
        return bus;
      }
    }

    return buses.first;
  }

  /// The running bus this student is checked in on, if any.
  LiveBusModel? get checkedInBus {
    for (final bus in buses) {
      if (bus.isCheckedIn) {
        return bus;
      }
    }
    return null;
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    fetchLiveBuses();
    _restartTimer();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.onClose();
  }

  // ============================================================
  // POLLING (10 s on Live tab / 30 s elsewhere / paused in background)
  // ============================================================

  /// Called by Home when the tab changes.
  void setLiveTabVisible(bool visible) {
    if (_liveTabVisible == visible) return;
    _liveTabVisible = visible;

    // Fresh positions as soon as the Live tab opens.
    if (visible) fetchLiveBuses(silent: true, force: true);
    _restartTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _inForeground = true;
      fetchLiveBuses(silent: true, force: true);
      _restartTimer();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      // Background: stop polling (saves data, battery and server load).
      _inForeground = false;
      _timer?.cancel();
      _timer = null;
    }
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = null;

    if (!_inForeground) return;

    // Driver app sends GPS every 10 s.
    _timer = Timer.periodic(
      _liveTabVisible ? liveTabInterval : otherTabInterval,
      (_) => fetchLiveBuses(silent: true),
    );
  }

  void selectBus(LiveBusModel bus) {
    selectedOperationId.value = bus.operationId;
  }

  /// Schedules that have a bus running right now.
  Set<int> get liveScheduleIds => buses.map((b) => b.scheduleId).toSet();

  /// Bumped to ask Home to switch to the Live tab.
  final openRequests = 0.obs;

  /// "Track" from Schedule / Routes / Home: select the running bus on this
  /// schedule and open the Live Tracking tab.
  void focusSchedule(int scheduleId) {
    for (final bus in buses) {
      if (bus.scheduleId == scheduleId) {
        selectedOperationId.value = bus.operationId;
        break;
      }
    }
    openRequests.value++;
  }

  Future<void> fetchLiveBuses({bool silent = false, bool force = false}) async {
    if (_isFetching && !force) {
      return;
    }

    _isFetching = true;

    if (!silent) {
      isLoading.value = true;
    }

    try {
      final token = await StorageService.instance.getToken();

      if (token == null || token.isEmpty) {
        errorMessage.value = 'Session expired. Please log in again.';
        return;
      }

      final response = await ApiService.instance.getLiveBuses(token);
      final list = response['data'] as List<dynamic>? ?? [];

      checkInRadius.value = int.tryParse('${response['CheckInRadius']}');

      buses.assignAll(
        list
            .map((item) => LiveBusModel.fromJson(item as Map<String, dynamic>))
            .toList(),
      );

      errorMessage.value = '';
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value = 'Unable to connect to the server.';
    } finally {
      isLoading.value = false;
      _isFetching = false;
    }
  }

  // ============================================================
  // CHECK-IN / CHECK-OUT
  // ============================================================

  Future<void> checkIn(LiveBusModel bus) async {
    if (isSubmitting.value) {
      return;
    }

    isSubmitting.value = true;

    try {
      final token = await StorageService.instance.getToken();

      if (token == null || token.isEmpty) {
        _showMessage('Session Expired', 'Please log in again.');
        return;
      }

      // Radius on (server sent CheckInRadius): send where the student is.
      Position? position;

      if (checkInRadius.value != null) {
        position = await _studentPosition();
        if (position == null) return; // message already shown
      }

      final response = await ApiService.instance.checkIn(
        token,
        bus.operationId,
        latitude: position?.latitude,
        longitude: position?.longitude,
      );

      _showMessage(
        'Checked In',
        response['message'] ?? 'You are checked in on ${bus.plateLabel}.',
      );
    } on ApiException catch (e) {
      _showMessage('Check-In Failed', e.message);
    } catch (_) {
      _showMessage('Error', 'Unable to connect to the server.');
    } finally {
      await fetchLiveBuses(silent: true, force: true);
      isSubmitting.value = false;
    }
  }

  Future<void> checkOut(LiveBusModel bus) async {
    final checkInId = bus.myCheckInId;

    if (isSubmitting.value || checkInId == null) {
      return;
    }

    isSubmitting.value = true;

    try {
      final token = await StorageService.instance.getToken();

      if (token == null || token.isEmpty) {
        _showMessage('Session Expired', 'Please log in again.');
        return;
      }

      final response = await ApiService.instance.checkOut(token, checkInId);
      // Ask for a rating for the trip they just left.
      Future.delayed(const Duration(milliseconds: 500), () {
        TripFeedbackSheet.show(checkInId: checkInId);
      });

      _showMessage(
        'Checked Out',
        response['message'] ?? 'You have checked out.',
      );
    } on ApiException catch (e) {
      _showMessage('Check-Out Failed', e.message);
    } catch (_) {
      _showMessage('Error', 'Unable to connect to the server.');
    } finally {
      await fetchLiveBuses(silent: true, force: true);
      isSubmitting.value = false;
    }
  }

  /// Student's current position for check-in, or null (message shown).
  Future<Position?> _studentPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showMessage('Check In', 'Turn on location (GPS) to check in.');
        await Geolocator.openLocationSettings();
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showMessage(
          'Check In',
          'Location permission is needed to check you are at the bus.',
        );

        if (permission == LocationPermission.deniedForever) {
          await Geolocator.openAppSettings();
        }
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on TimeoutException {
      _showMessage(
        'Check In',
        'No GPS signal yet. Move to an open area and try again.',
      );
      return null;
    } catch (_) {
      _showMessage('Check In', 'Unable to get your location.');
      return null;
    }
  }

  void _showMessage(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
