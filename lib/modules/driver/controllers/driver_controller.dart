import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import '../../../core/services/api_service.dart';
import '../../../core/services/location_background_service.dart';
import '../../../core/services/storage_servic.dart';
import '../../auth/controllers/auth_controller.dart';
import '../models/driver_operation_model.dart';
import '../models/driver_schedule_model.dart';
import '../models/driver_trip_model.dart';
import '../widgets/bus_picker_sheet.dart';

/// Shared state for all driver screens.
/// Registered by the /driver-home route binding.
///
/// Plan vs actual: assigned schedules are the plan; any Active schedule
/// today can be started (covering), and the bus is chosen at Start Trip.
class DriverController extends GetxController {
  final ApiService _apiService = ApiService.instance;
  final StorageService _storageService = StorageService.instance;

  // ------------------------------------------------------------
  // Schedules
  // ------------------------------------------------------------

  /// Schedules assigned to this driver (the plan).
  final schedules = <DriverScheduleModel>[].obs;

  /// Every Active schedule running today, assigned or not.
  final todaySchedules = <DriverScheduleModel>[].obs;

  /// In Service buses not on a trip right now.
  final freeBuses = 0.obs;

  /// Start radius from GET /api/driver/today (Enabled false = demo).
  /// Defaults to on until the server says otherwise.
  final startRadiusEnabled = true.obs;
  final startRadiusMeters = 200.obs;
  final isTodayLoading = false.obs;

  /// The schedule shown on Home / Assignment / Bus / Route / Operation.
  /// Includes the ordered stops once the detail has loaded.
  final selected = Rxn<DriverScheduleModel>();

  final isLoading = false.obs;
  final isDetailLoading = false.obs;
  final errorMessage = RxnString();

  /// Starting earlier than this before the schedule asks for confirmation.
  static const int earlyStartMinutes = 30;

  // ------------------------------------------------------------
  // Operation
  // ------------------------------------------------------------

  /// The driver's trip in progress (OperationStatus = Active).
  final activeOperation = Rxn<DriverOperationModel>();

  /// The last trip the driver completed today.
  final lastCompleted = Rxn<DriverOperationModel>();

  /// Set when the driver taps "New Trip", so the completed
  /// state is no longer shown for that trip.
  final dismissedCompletedId = RxnInt();

  final isOperationBusy = false.obs;

  /// True while Sign Out is checking for a running trip.
  final isSigningOut = false.obs;

  /// Next stop the bus has reached (from the background service),
  /// waiting for the driver to confirm. Null = nothing to ask.
  final arrivalBusRouteId = RxnInt();
  final arrivalStopName = RxnString();

  /// 'ready', 'operating' or 'completed' for the selected schedule.
  final operationState = 'ready'.obs;

  // ------------------------------------------------------------
  // Location sharing
  // ------------------------------------------------------------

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

  // ------------------------------------------------------------
  // Trip history
  // ------------------------------------------------------------

  final recentTrips = <DriverTripModel>[].obs;
  final tripSummary = Rxn<DriverTripSummary>();
  final isTripsLoading = false.obs;

  // ------------------------------------------------------------
  // Distance / ETA / on-time (real data, 22 Nov 2026)
  // ------------------------------------------------------------

  /// ETA speed: assumed average campus shuttle speed.
  static const double etaSpeedKmh = 20;

  /// Started within this many minutes of the schedule = on time.
  static const int onTimeMarginMinutes = 5;

  /// GPS older than this is not used (same "Live" rule as students/admin).
  static const int gpsFreshSeconds = 60;

  @override
  void onClose() {
    // Only stop listening. Sharing keeps running in the background service
    // until the driver taps Stop Sharing or completes the trip.
    _gpsUpdateSub?.cancel();
    _gpsStoppedSub?.cancel();
    super.onClose();
  }

  @override
  void onInit() {
    super.onInit();
    _listenToLocationService();
    _loadBatteryTip();
    _restoreSharingState();
    refreshAll();
  }

  // ------------------------------------------------------------
  // Getters used by the views
  // ------------------------------------------------------------

  bool get hasSchedules => schedules.isNotEmpty || todaySchedules.isNotEmpty;

  List<DriverStopModel> get stops => selected.value?.stops ?? const [];

  bool get isTripActive => activeOperation.value != null;

  /// The trip shown for the selected schedule: the active one while
  /// operating, the last completed one while completed, otherwise null.
  DriverOperationModel? get displayedOperation {
    switch (operationState.value) {
      case 'operating':
        return activeOperation.value;
      case 'completed':
        return lastCompleted.value;
      default:
        return null;
    }
  }

  /// Plate shown on Home / Assignment: the bus actually used while a
  /// trip is shown, otherwise the planned bus (or "No fixed bus").
  String get currentBusLabel {
    final plate = displayedOperation?.plateNo;

    if (plate != null && plate.isNotEmpty) return plate;

    return selected.value?.busLabel ?? '-';
  }

  /// Bus shown on Assigned Bus: the trip's bus while a trip is shown,
  /// otherwise the planned bus. Null = no fixed bus.
  DriverBusModel? get currentBus =>
      displayedOperation?.bus ?? selected.value?.bus;

  /// True when [currentBus] is the bus actually used on the trip.
  bool get currentBusIsTripBus => displayedOperation?.bus != null;

  /// Short note under the plate.
  String get currentBusNote {
    if (displayedOperation?.plateNo != null) {
      return operationState.value == 'operating'
          ? 'Driving now'
          : 'Used on this trip';
    }

    if (selected.value?.bus != null) return 'Planned bus';

    return 'Chosen at Start Trip';
  }

  /// Index of the current stop (operating), or the first stop (ready).
  /// When completed it is past the end, so every stop shows as done.
  int get currentStopIndex {
    if (stops.isEmpty) return -1;

    switch (operationState.value) {
      case 'operating':
        final index = activeOperation.value?.currentStopIndex ?? 0;
        if (index < 0) return 0;
        return index > stops.length - 1 ? stops.length - 1 : index;
      case 'completed':
        return stops.length;
      default:
        return 0;
    }
  }

  /// Stops already passed on the current trip.
  int get completedStops {
    switch (operationState.value) {
      case 'operating':
        return currentStopIndex < 0 ? 0 : currentStopIndex;
      case 'completed':
        return stops.length;
      default:
        return 0;
    }
  }

  /// Share of the trip done (0.0 - 1.0).
  double get tripProgress {
    if (stops.isEmpty) return 0;
    if (operationState.value == 'completed') return 1;

    return completedStops / stops.length;
  }

  /// The current stop while operating, or the first stop while ready.
  DriverStopModel? get nextStop {
    final index = currentStopIndex;
    if (index < 0 || index >= stops.length) return null;
    return stops[index];
  }

  /// The stop after the current one, while operating.
  DriverStopModel? get followingStop {
    if (operationState.value != 'operating') return null;

    final index = currentStopIndex + 1;
    if (index <= 0 || index >= stops.length) return null;

    return stops[index];
  }

  bool get isAtFinalStop =>
      operationState.value == 'operating' &&
      stops.isNotEmpty &&
      currentStopIndex >= stops.length - 1;

  /// Passengers on the trip shown (0 when no trip).
  int get passengers => displayedOperation?.passengers ?? 0;

  /// Why Start Trip is not possible right now, or null if it is.
  /// Time outside the schedule is only a warning (asked in startTrip).
  String? get startBlockedReason {
    final schedule = selected.value;

    if (schedule == null) return 'Pick one of today\'s trips first.';
    if (isTripActive) return 'You already have a trip in progress.';
    if (!schedule.isToday) {
      return 'This schedule runs on ${schedule.day}. '
          'You can only start today\'s schedules.';
    }
    if (!schedule.isActive) return 'This schedule is not active.';
    if (isDetailLoading.value && stops.isEmpty) return 'Loading stops...';
    if (stops.length < 2) {
      return 'This schedule needs at least 2 stops. Ask the admin to add them.';
    }

    return null;
  }

  // ------------------------------------------------------------
  // Loading
  // ------------------------------------------------------------

  /// Trip first (so its schedule is selected), then today's list,
  /// then the assigned schedules, then history.
  Future<void> refreshAll() async {
    await loadOperation();
    await loadToday();
    await loadSchedules();
    await loadTrips();
  }

  Future<void> loadOperation() async {
    try {
      final token = await _requireToken();
      if (token == null) return;

      final response = await _apiService.getCurrentOperation(token);
      final data = response['data'];

      if (data is Map) {
        activeOperation.value = data['Active'] is Map
            ? DriverOperationModel.fromJson(
                Map<String, dynamic>.from(data['Active']),
              )
            : null;

        lastCompleted.value = data['LastCompleted'] is Map
            ? DriverOperationModel.fromJson(
                Map<String, dynamic>.from(data['LastCompleted']),
              )
            : null;
      }

      // Match sharing to the trip: stop it when there is no active trip,
      // restart it if the app was force-stopped while sharing.
      await _syncLocationSharing();

      _syncOperationState();
    } on ApiException catch (e) {
      // 401 is handled once by AuthController.handleSessionEnded.
      if (e.statusCode == 401) return;

      _showError('Trip', e.message);
    } catch (e) {
      // The schedule list shows its own connection error.
    }
  }

  /// GET /api/driver/today: every Active schedule today, assigned or not.
  Future<void> loadToday() async {
    try {
      isTodayLoading.value = true;

      final token = await _requireToken();
      if (token == null) return;

      final response = await _apiService.getDriverToday(token);
      final data = response['data'];

      if (data is Map) {
        final value = data['FreeBuses'];
        freeBuses.value = value is int ? value : int.tryParse('$value') ?? 0;

        final radius = data['StartRadius'];
        if (radius is Map) {
          startRadiusEnabled.value = radius['Enabled'] == true;
          startRadiusMeters.value =
              int.tryParse('${radius['Meters']}') ?? startRadiusMeters.value;
        }

        final list = data['Schedules'];

        todaySchedules.assignAll(
          list is List
              ? list
                  .map((item) => DriverScheduleModel.fromJson(
                        Map<String, dynamic>.from(item),
                      ))
                  .toList()
              : <DriverScheduleModel>[],
        );
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401) return;
    } catch (e) {
      // The Assignment tab shows an empty list.
    } finally {
      isTodayLoading.value = false;
    }
  }

  Future<void> loadSchedules() async {
    try {
      isLoading.value = true;
      errorMessage.value = null;

      final token = await _requireToken();
      if (token == null) return;

      final response = await _apiService.getDriverSchedules(token);
      final data = response['data'];

      final list = data is List
          ? data
              .map((item) => DriverScheduleModel.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .toList()
          : <DriverScheduleModel>[];

      schedules.assignAll(list);

      // 1. The schedule with the active trip (may be a covered one).
      // 2. The current selection.
      // 3. The first assigned one (the API lists today's first).
      final int? preferredId =
          activeOperation.value?.scheduleId ?? selected.value?.scheduleId;

      if (preferredId != null && preferredId > 0) {
        await loadDetailById(preferredId, preview: _findSchedule(preferredId));
        return;
      }

      if (list.isEmpty) {
        selected.value = null;
        _syncOperationState();
        return;
      }

      await loadDetailById(list.first.scheduleId, preview: list.first);
    } on ApiException catch (e) {
      if (e.statusCode == 401) return;

      errorMessage.value = e.message;
    } catch (e) {
      errorMessage.value = 'Unable to connect to the server.';
    } finally {
      isLoading.value = false;
    }
  }

  /// Loads one schedule with its stops (by ScheduleID, assigned or not).
  /// [preview] is shown straight away while the stops load.
  Future<void> loadDetailById(
    int scheduleId, {
    DriverScheduleModel? preview,
  }) async {
    if (preview != null) {
      selected.value = preview;
      _syncOperationState();
    }

    try {
      isDetailLoading.value = true;

      final token = await _requireToken();
      if (token == null) return;

      final response = await _apiService.getDriverScheduleDetail(
        token,
        scheduleId,
      );

      selected.value = DriverScheduleModel.fromJson(
        Map<String, dynamic>.from(response['data']),
      );

      _syncOperationState();
    } on ApiException catch (e) {
      if (e.statusCode == 401) return;

      _showError('Schedule', e.message);
    } catch (e) {
      _showError('Schedule', 'Unable to load the schedule details.');
    } finally {
      isDetailLoading.value = false;
    }
  }

  Future<void> loadDetail(DriverScheduleModel schedule) =>
      loadDetailById(schedule.scheduleId, preview: schedule);

  /// Selects a schedule (assigned or one of today's trips).
  /// Returns false when a running trip on another schedule blocks it.
  bool selectSchedule(DriverScheduleModel schedule) {
    final active = activeOperation.value;

    if (active != null && active.scheduleId != schedule.scheduleId) {
      _showError(
        'Trip in progress',
        'Complete your current trip before switching schedules.',
      );
      return false;
    }

    if (selected.value?.scheduleId == schedule.scheduleId && stops.isNotEmpty) {
      return true;
    }

    loadDetail(schedule);
    return true;
  }

  DriverScheduleModel? _findSchedule(int scheduleId) {
    for (final item in schedules) {
      if (item.scheduleId == scheduleId) return item;
    }
    for (final item in todaySchedules) {
      if (item.scheduleId == scheduleId) return item;
    }
    return null;
  }

  // ------------------------------------------------------------
  // Trip actions
  // ------------------------------------------------------------

  /// Start Trip: time warning (if any) -> bus picker -> start.
  Future<void> startTrip() async {
    final schedule = selected.value;
    final blocked = startBlockedReason;

    if (schedule == null || blocked != null) {
      _showError('Start Trip', blocked ?? 'Pick one of today\'s trips first.');
      return;
    }

    if (isOperationBusy.value) return;

    // Outside the schedule time is a warning, not a block.
    final warning = _timeWarning(schedule);

    if (warning != null) {
      final ok = await _confirm(
        title: 'Start this trip?',
        message: warning,
        confirmLabel: 'Start anyway',
      );

      if (!ok) return;
    }

    // Start radius: the driver must be near the first stop (off in demo).
    Position? startPosition;

    if (startRadiusEnabled.value) {
      startPosition = await _checkStartRadius();
      if (startPosition == null) return;
    }

    // Plan vs actual: the driver confirms the bus every time.
    final int? busId = await Get.bottomSheet<int>(
      BusPickerSheet(schedule: schedule),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );

    if (busId == null) return;

    await _runOperationAction(
      title: 'Start Trip',
      action: (token) => _apiService.startOperation(
        token: token,
        scheduleId: schedule.scheduleId,
        busId: busId,
        latitude: startPosition?.latitude,
        longitude: startPosition?.longitude,
      ),
      onSuccess: (operation) {
        activeOperation.value = operation;
        dismissedCompletedId.value = null;
      },
    );

    if (activeOperation.value != null) {
      loadToday();

      // Students need the bus position, so start sharing straight away.
      if (!locationActive.value) {
        await startLocationSharing();
      }
    }
  }

  /// Start radius: returns the phone's position when the driver is within
  /// [startRadiusMeters] of the first stop, otherwise shows why and
  /// returns null. The server checks the same rule again.
  Future<Position?> _checkStartRadius() async {
    final first = stops.isNotEmpty ? stops.first : null;

    try {
      isOperationBusy.value = true;

      if (!await Geolocator.isLocationServiceEnabled()) {
        _showError(
          'Start Trip',
          'Turn on location (GPS) to start the trip.',
        );
        await Geolocator.openLocationSettings();
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showError(
          'Start Trip',
          'Location permission is needed to check you are at the first stop.',
        );

        if (permission == LocationPermission.deniedForever) {
          await Geolocator.openAppSettings();
        }
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      // No coordinates on the first stop: nothing to compare (server agrees).
      if (first == null || !first.hasCoordinates) return position;

      final double meters = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        first.latitude!,
        first.longitude!,
      );

      if (meters > startRadiusMeters.value) {
        final String away = meters < 1000
            ? '${meters.round()} m'
            : '${(meters / 1000).toStringAsFixed(1)} km';

        _showError(
          'Too far from the first stop',
          'You are $away from ${first.routeName}. Move within '
              '${startRadiusMeters.value} m of the first stop to start this trip.',
        );
        return null;
      }

      return position;
    } on TimeoutException {
      _showError(
        'Start Trip',
        'No GPS signal yet. Move to an open area and try again.',
      );
      return null;
    } catch (e) {
      _showError('Start Trip', 'Unable to get your location.');
      return null;
    } finally {
      isOperationBusy.value = false;
    }
  }

  /// Buses for the picker (In Service, not on a trip, planned first).
  Future<DriverAvailableBuses> fetchAvailableBuses(int scheduleId) async {
    final token = await _requireToken();

    if (token == null) {
      throw ApiException(
        message: 'Please sign in again.',
        statusCode: 401,
      );
    }

    final response = await _apiService.getAvailableBuses(token, scheduleId);
    final data = response['data'];

    return DriverAvailableBuses.fromJson(
      data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{},
    );
  }

  String? _timeWarning(DriverScheduleModel schedule) {
    switch (schedule.timeStatus) {
      case 'Ended':
        return '${schedule.timeNote ?? 'This trip has already ended.'} '
            'Start it anyway?';
      case 'Upcoming':
        if (schedule.minutesToStart > earlyStartMinutes) {
          return '${schedule.timeNote ?? 'This trip has not started yet.'} '
              'Start it now anyway?';
        }
        return null;
      default:
        return null;
    }
  }

  Future<void> nextStopAction() async {
    final operation = activeOperation.value;
    if (operation == null) return;

    await _runOperationAction(
      title: 'Next Stop',
      action: (token) => _apiService.nextOperationStop(
        token: token,
        operationId: operation.operationId,
      ),
      onSuccess: (updated) {
        activeOperation.value = updated;
        _clearArrival();
        LocationBackgroundService.cancelArrivalNotification();
      },
    );
  }

  // ------------------------------------------------------------
  // "Arrived at ...?" prompt
  // ------------------------------------------------------------

  /// True when the bus has reached the next stop and the driver has not
  /// answered yet. Checked against the app's own next stop, so an old
  /// update never shows a prompt for a stop already passed.
  bool get showArrivalPrompt {
    if (operationState.value != 'operating') return false;

    final int? id = arrivalBusRouteId.value;
    final next = followingStop;

    return id != null && next != null && next.busRouteId == id;
  }

  String get arrivalLabel =>
      arrivalStopName.value ?? followingStop?.routeName ?? 'the next stop';

  /// "Yes, next stop": same as the Next Stop button.
  Future<void> confirmArrival() => nextStopAction();

  /// "Not yet": hide it for this stop until the bus moves away and back.
  Future<void> dismissArrival() async {
    final int? id = arrivalBusRouteId.value;

    _clearArrival();

    if (id != null) {
      await LocationBackgroundService.dismissArrival(id);
    }
  }

  void _clearArrival() {
    arrivalBusRouteId.value = null;
    arrivalStopName.value = null;
  }

  /// Asks for confirmation, then completes the trip.
  Future<void> confirmCompleteTrip() async {
    final operation = activeOperation.value;
    if (operation == null) return;

    final bool early = !isAtFinalStop;

    final ok = await _confirm(
      title: 'Complete trip?',
      message: early
          ? 'You have not reached the final stop yet. '
              'Students will no longer see this bus as operating.'
          : 'This ends the trip for ${operation.scheduleName ?? 'this route'}.',
      confirmLabel: 'Complete Trip',
    );

    if (ok) {
      await _completeTrip();
    }
  }

  Future<void> _completeTrip() async {
    final operation = activeOperation.value;
    if (operation == null) return;

    await _runOperationAction(
      title: 'Complete Trip',
      action: (token) => _apiService.completeOperation(
        token: token,
        operationId: operation.operationId,
      ),
      onSuccess: (completed) {
        stopLocationSharing();
        activeOperation.value = null;
        lastCompleted.value = completed;
        dismissedCompletedId.value = null;
      },
    );

    // Refresh "trips completed today", today's list and the history.
    if (!isTripActive) {
      await loadToday();
      await loadSchedules();
      await loadTrips();
    }
  }

  /// Sign Out (driver Profile).
  /// Blocked while a trip is running, because only the driver's app can
  /// complete it: signing out would leave the bus "On Trip" for students
  /// and the admin. Returns true when the driver chose "Go to trip".
  Future<bool> signOut() async {
    if (isSigningOut.value) return false;

    try {
      isSigningOut.value = true;

      // Make sure the trip state is current (it may have been completed).
      // Offline: the last known state is used.
      await loadOperation();

      final operation = activeOperation.value;

      if (operation != null) {
        final String bus = operation.plateNo ?? 'the bus';
        final String trip = operation.scheduleName ?? 'your trip';

        return _confirm(
          title: 'Trip in progress',
          message: 'You are driving $bus on $trip. Complete the trip before '
              'signing out, otherwise students and the admin will still see '
              'this bus as running.',
          confirmLabel: 'Go to trip',
        );
      }

      final ok = await _confirm(
        title: 'Sign out?',
        message: 'You will need to sign in again to start a trip.',
        confirmLabel: 'Sign Out',
      );

      if (ok) {
        await Get.find<AuthController>().logout();
      }

      return false;
    } finally {
      isSigningOut.value = false;
    }
  }

  /// "New Trip": back to the Ready state for the next run.
  void newTrip() {
    dismissedCompletedId.value = lastCompleted.value?.operationId;
    _syncOperationState();
  }

  Future<void> _runOperationAction({
    required String title,
    required Future<Map<String, dynamic>> Function(String token) action,
    required void Function(DriverOperationModel operation) onSuccess,
  }) async {
    if (isOperationBusy.value) return;

    try {
      isOperationBusy.value = true;

      final token = await _requireToken();
      if (token == null) return;

      final response = await action(token);

      onSuccess(
        DriverOperationModel.fromJson(
          Map<String, dynamic>.from(response['data']),
        ),
      );

      _syncOperationState();

      _showSuccess(title, response['message'] ?? 'Done.');
    } on ApiException catch (e) {
      if (e.statusCode == 401) return;

      _showError(title, e.message);

      // The server state may have changed (trip ended, bus taken, ...).
      if (e.statusCode == 404 || e.statusCode == 409 || e.statusCode == 422) {
        await loadOperation();
        await loadToday();
      }
    } catch (e) {
      _showError(title, 'Unable to connect to the server.');
    } finally {
      isOperationBusy.value = false;
    }
  }

  /// Works out Ready / Operating / Completed for the selected schedule.
  void _syncOperationState() {
    final schedule = selected.value;
    final active = activeOperation.value;
    final completed = lastCompleted.value;

    if (schedule == null) {
      operationState.value = active != null ? 'operating' : 'ready';
      return;
    }

    if (active != null && active.scheduleId == schedule.scheduleId) {
      operationState.value = 'operating';
      return;
    }

    if (active == null &&
        completed != null &&
        completed.scheduleId == schedule.scheduleId &&
        completed.operationId != dismissedCompletedId.value) {
      operationState.value = 'completed';
      return;
    }

    operationState.value = 'ready';
  }

  // ------------------------------------------------------------
  // Trip history
  // ------------------------------------------------------------

  Future<void> loadTrips() async {
    try {
      isTripsLoading.value = true;

      final token = await _requireToken();
      if (token == null) return;

      final response = await _apiService.getDriverTrips(token);
      final data = response['data'];

      if (data is Map) {
        final trips = data['Trips'];

        recentTrips.assignAll(
          trips is List
              ? trips
                  .map((item) => DriverTripModel.fromJson(
                        Map<String, dynamic>.from(item),
                      ))
                  .toList()
              : <DriverTripModel>[],
        );

        tripSummary.value = data['Summary'] is Map
            ? DriverTripSummary.fromJson(
                Map<String, dynamic>.from(data['Summary']),
              )
            : null;
      }
    } on ApiException catch (_) {
      // 401 is handled globally; Home and Profile show an empty state.
    } catch (e) {
      // Home and Profile show an empty state.
    } finally {
      isTripsLoading.value = false;
    }
  }

  // ------------------------------------------------------------
  // Distance / ETA to the next stop (straight line from the bus's
  // last GPS point, refreshed every 10 s by the background service)
  // ------------------------------------------------------------

  /// The stop the bus is driving to: the one after the current stop,
  /// or the final stop when the bus is already there. Null when no trip.
  DriverStopModel? get targetStop {
    if (operationState.value != 'operating') return null;
    return followingStop ?? nextStop;
  }

  /// True when the bus's last GPS point is recent enough to use.
  bool get gpsFresh {
    if (!locationActive.value) return false;

    final op = activeOperation.value;
    final time = op?.lastLocationTime;

    if (op == null ||
        op.latitude == null ||
        op.longitude == null ||
        time == null) {
      return false;
    }

    return DateTime.now().difference(time).inSeconds <= gpsFreshSeconds;
  }

  /// Metres from the bus to [targetStop], or null.
  double? get distanceToTargetMeters {
    final stop = targetStop;
    final op = activeOperation.value;

    if (stop == null || !stop.hasCoordinates || !gpsFresh || op == null) {
      return null;
    }

    return Geolocator.distanceBetween(
      op.latitude!,
      op.longitude!,
      stop.latitude!,
      stop.longitude!,
    );
  }

  /// "650 m" / "1.2 km", or null.
  String? get distanceLabel {
    final meters = distanceToTargetMeters;
    if (meters == null) return null;

    if (meters < 1000) return '${(meters / 10).round() * 10} m';

    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  /// Big ETA value: "4" (minutes), "Now" (under 100 m) or "--".
  String get etaValue {
    final meters = distanceToTargetMeters;
    if (meters == null) return '--';
    if (meters < 100) return 'Now';

    final minutes = (meters / 1000 / etaSpeedKmh * 60).ceil();
    return '$minutes';
  }

  /// Caption under the ETA value.
  String get etaCaption {
    final stop = targetStop;
    if (stop == null) return '';
    if (!stop.hasCoordinates) return 'no stop location';

    final meters = distanceToTargetMeters;
    if (meters == null) return 'no GPS';
    if (meters < 100) return 'arriving';

    return 'min · ${distanceLabel ?? ''}';
  }

  // ------------------------------------------------------------
  // On-time status (trip start vs schedule start)
  // ------------------------------------------------------------

  /// Minutes the shown trip started after (+) or before (-) the schedule.
  int? get startDelayMinutes {
    final planned = clockToMinutes(selected.value?.startTime);
    final started = displayedOperation?.startTime;

    if (planned == null || started == null) return null;

    return started.hour * 60 + started.minute - planned;
  }

  /// "On time", "12 min late", "8 min early" or "Not started".
  String get onTimeLabel {
    final delay = startDelayMinutes;

    if (delay == null) return 'Not started';
    if (delay.abs() <= onTimeMarginMinutes) return 'On time';

    return delay > 0 ? '$delay min late' : '${-delay} min early';
  }

  /// "Planned 07:30", "Started 07:42 · plan 07:30" or "15 min past end 09:00".
  String get onTimeNote {
    final schedule = selected.value;
    final op = displayedOperation;

    if (schedule == null) return '-';
    if (op?.startTime == null) return 'Planned ${schedule.startLabel}';

    // Still running after the planned finish time.
    if (operationState.value == 'operating') {
      final end = clockToMinutes(schedule.endTime);
      final now = DateTime.now();
      final nowMinutes = now.hour * 60 + now.minute;

      if (end != null && nowMinutes > end) {
        return '${nowMinutes - end} min past end ${schedule.endLabel}';
      }
    }

    return 'Started ${op!.startLabel} · plan ${schedule.startLabel}';
  }

  // ------------------------------------------------------------
  // Location sharing
  // ------------------------------------------------------------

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

    final operation = activeOperation.value;

    if (operation == null) {
      _showError(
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
        _showError(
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
        _showError(
          'Location Sharing',
          'Location permission is needed to share the bus location.',
        );
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        _showError(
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
      _showError('Location Sharing', 'Unable to start location sharing.');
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
    _clearArrival();
    locationActive.value = false;
    currentSpeedKmh.value = null;
    locationSessionStarted.value = null;
    lastLocationSent.value = null;
    locationError.value = null;
  }

  /// Called after loadOperation (app opened, refresh).
  Future<void> _syncLocationSharing() async {
    final operation = activeOperation.value;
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

      final int? opId = int.tryParse('${event['operationId']}');
      if (opId != null && opId != activeOperation.value?.operationId) return;

      final sentAt = DateTime.tryParse(event['sentAt']?.toString() ?? '');
      if (sentAt != null) lastLocationSent.value = sentAt;

      if (event.containsKey('speedKmh')) {
        final speed = event['speedKmh'];
        currentSpeedKmh.value = speed is num ? speed.toDouble() : null;
      }

      locationError.value = event['error']?.toString();

      // Keeps passengers / seats fresh, unless a trip action is running.
      final operation = event['operation'];
      if (operation is Map && !isOperationBusy.value) {
        final updated = DriverOperationModel.fromJson(
          Map<String, dynamic>.from(operation),
        );
        final current = activeOperation.value;

        // An update sent before Next Stop finished must not move the
        // stop back.
        if (current == null ||
            updated.operationId != current.operationId ||
            updated.currentStopIndex >= current.currentStopIndex) {
          activeOperation.value = updated;
        }
      }

      // "Arrived at ...?" from the background service.
      if (event.containsKey('arrival')) {
        final arrival = event['arrival'];

        if (arrival is Map) {
          arrivalBusRouteId.value = int.tryParse('${arrival['busRouteId']}');
          arrivalStopName.value = arrival['stopName']?.toString();
        } else {
          _clearArrival();
        }
      }
    });

    _gpsStoppedSub = LocationBackgroundService.stopped.listen((event) async {
      final String reason = event?['reason']?.toString() ?? '';

      // Stop Sharing / Complete Trip: the app already reset the screen.
      if (reason == 'manual' || reason == 'missing') return;

      final int? opId = int.tryParse('${event?['operationId']}');
      if (opId != null && opId != activeOperation.value?.operationId) return;

      _resetLocationState();

      if (reason == 'session') {
        await Get.find<AuthController>().handleSessionEnded();
        return;
      }

      if (reason == 'trip_ended') {
        _showError(
          'Location Sharing',
          event?['message']?.toString() ?? 'This trip is no longer active.',
        );
        await loadOperation();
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

  // ------------------------------------------------------------
  // Helpers
  // ------------------------------------------------------------

  Future<String?> _requireToken() async {
    final token = await _storageService.getToken();

    if (token == null || token.isEmpty) {
      await Get.find<AuthController>().handleSessionEnded();
      return null;
    }

    return token;
  }

  /// Yes/No dialog. Uses the dialog's own context to close, because
  /// Get.back() closes an open snackbar instead of the dialog.
  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final result = await Get.dialog<bool>(
      Builder(
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        ),
      ),
    );

    return result == true;
  }

  void _showError(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFFDC2626),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
    );
  }

  void _showSuccess(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF059669),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: const Duration(seconds: 2),
    );
  }
}
