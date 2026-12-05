import 'dart:async';

import 'package:get/get.dart';

import '../../../core/services/api_service.dart';
import '../../../core/services/storage_servic.dart';
import '../models/live_bus_model.dart';
import '../../report_feedback/widgets/trip_feedback_sheet.dart';

class LiveTrackController extends GetxController {
  final buses = <LiveBusModel>[].obs;
  final selectedOperationId = RxnInt();
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;

  Timer? _timer;
  bool _isFetching = false;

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
    fetchLiveBuses();

    // Driver app sends GPS every 10 s, so refresh every 10 s.
    _timer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => fetchLiveBuses(silent: true),
    );
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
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

      final response =
          await ApiService.instance.checkIn(token, bus.operationId);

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

  void _showMessage(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
