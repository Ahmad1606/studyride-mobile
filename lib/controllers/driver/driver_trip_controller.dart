import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import '../../core/services/api_service.dart';
import '../../core/services/location_background_service.dart';
import '../../core/utils/app_feedback.dart';
import '../../models/driver_operation_model.dart';
import '../../models/driver_schedule_model.dart';
import '../../widgets/driver/bus_picker_sheet.dart';
import '../common/auth_controller.dart';
import 'driver_base_controller.dart';

/// The driver's trip: Start Trip, Next Stop, Complete Trip, and everything
/// the screens show about it (progress, current bus, ETA, on time).
///
/// Plan vs actual: assigned schedules are the plan; any Active schedule
/// today can be started (covering), and the bus is chosen at Start Trip.
class DriverTripController extends DriverBaseController {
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

  /// Starting earlier than this before the schedule asks for confirmation.
  static const int earlyStartMinutes = 30;

  /// ETA speed: assumed average campus shuttle speed.
  static const double etaSpeedKmh = 20;

  /// Started within this many minutes of the schedule = on time.
  static const int onTimeMarginMinutes = 5;

  /// GPS older than this is not used (same "Live" rule as students/admin).
  static const int gpsFreshSeconds = 60;

  @override
  void onInit() {
    super.onInit();
    // Registered last by the route binding, so the others already exist.
    refreshAll();
  }

  // ------------------------------------------------------------
  // State shown by the views
  // ------------------------------------------------------------

  DriverScheduleModel? get _schedule => scheduleController.selected.value;

  List<DriverStopModel> get _stops => scheduleController.stops;

  bool get isTripActive => activeOperation.value != null;

  /// 'ready', 'operating' or 'completed' for the selected schedule.
  /// Worked out each time from the values it reads, so Obx rebuilds
  /// whenever any of them change.
  String get operationState {
    final schedule = _schedule;
    final active = activeOperation.value;
    final completed = lastCompleted.value;

    if (schedule == null) {
      return active != null ? 'operating' : 'ready';
    }

    if (active != null && active.scheduleId == schedule.scheduleId) {
      return 'operating';
    }

    if (active == null &&
        completed != null &&
        completed.scheduleId == schedule.scheduleId &&
        completed.operationId != dismissedCompletedId.value) {
      return 'completed';
    }

    return 'ready';
  }

  /// The trip shown for the selected schedule: the active one while
  /// operating, the last completed one while completed, otherwise null.
  DriverOperationModel? get displayedOperation {
    switch (operationState) {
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

    return _schedule?.busLabel ?? '-';
  }

  /// Bus shown on Assigned Bus: the trip's bus while a trip is shown,
  /// otherwise the planned bus. Null = no fixed bus.
  DriverBusModel? get currentBus => displayedOperation?.bus ?? _schedule?.bus;

  /// True when [currentBus] is the bus actually used on the trip.
  bool get currentBusIsTripBus => displayedOperation?.bus != null;

  /// Short note under the plate.
  String get currentBusNote {
    if (displayedOperation?.plateNo != null) {
      return operationState == 'operating'
          ? 'Driving now'
          : 'Used on this trip';
    }

    if (_schedule?.bus != null) return 'Planned bus';

    return 'Chosen at Start Trip';
  }

  /// Index of the current stop (operating), or the first stop (ready).
  /// When completed it is past the end, so every stop shows as done.
  int get currentStopIndex {
    final stops = _stops;
    if (stops.isEmpty) return -1;

    switch (operationState) {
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
    switch (operationState) {
      case 'operating':
        return currentStopIndex < 0 ? 0 : currentStopIndex;
      case 'completed':
        return _stops.length;
      default:
        return 0;
    }
  }

  /// Share of the trip done (0.0 - 1.0).
  double get tripProgress {
    final stops = _stops;
    if (stops.isEmpty) return 0;
    if (operationState == 'completed') return 1;

    return completedStops / stops.length;
  }

  /// The current stop while operating, or the first stop while ready.
  DriverStopModel? get nextStop {
    final stops = _stops;
    final index = currentStopIndex;
    if (index < 0 || index >= stops.length) return null;
    return stops[index];
  }

  /// The stop after the current one, while operating.
  DriverStopModel? get followingStop {
    if (operationState != 'operating') return null;

    final stops = _stops;
    final index = currentStopIndex + 1;
    if (index <= 0 || index >= stops.length) return null;

    return stops[index];
  }

  bool get isAtFinalStop =>
      operationState == 'operating' &&
      _stops.isNotEmpty &&
      currentStopIndex >= _stops.length - 1;

  /// Passengers on the trip shown (0 when no trip).
  int get passengers => displayedOperation?.passengers ?? 0;

  /// Why Start Trip is not possible right now, or null if it is.
  /// Time outside the schedule is only a warning (asked in startTrip).
  String? get startBlockedReason {
    final schedule = _schedule;
    final stops = _stops;

    if (schedule == null) return 'Pick one of today\'s trips first.';
    if (isTripActive) return 'You already have a trip in progress.';
    if (!schedule.isToday) {
      return 'This schedule runs on ${schedule.day}. '
          'You can only start today\'s schedules.';
    }
    if (!schedule.isActive) return 'This schedule is not active.';
    if (scheduleController.isDetailLoading.value && stops.isEmpty) {
      return 'Loading stops...';
    }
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
    await scheduleController.loadToday();
    await scheduleController.loadSchedules();
    await historyController.loadTrips();
  }

  Future<void> loadOperation() async {
    try {
      final token = await requireToken();
      if (token == null) return;

      final response = await api.getCurrentOperation(token);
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
      await locationController.syncWithTrip();
    } on ApiException catch (e) {
      // 401 is handled once by AuthController.handleSessionEnded.
      if (e.statusCode == 401) return;

      AppFeedback.error('Trip', e.message);
    } catch (e) {
      // The schedule list shows its own connection error.
    }
  }

  // ------------------------------------------------------------
  // Trip actions
  // ------------------------------------------------------------

  /// Start Trip: time warning (if any) -> bus picker -> start.
  Future<void> startTrip() async {
    final schedule = _schedule;
    final blocked = startBlockedReason;

    if (schedule == null || blocked != null) {
      AppFeedback.error(
        'Start Trip',
        blocked ?? 'Pick one of today\'s trips first.',
      );
      return;
    }

    if (isOperationBusy.value) return;

    // Outside the schedule time is a warning, not a block.
    final warning = _timeWarning(schedule);

    if (warning != null) {
      final ok = await AppFeedback.confirm(
        title: 'Start this trip?',
        message: warning,
        confirmLabel: 'Start anyway',
      );

      if (!ok) return;
    }

    // Start radius: the driver must be near the first stop (off in demo).
    Position? startPosition;

    if (scheduleController.startRadiusEnabled.value) {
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
      action: (token) => api.startOperation(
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
      scheduleController.loadToday();

      // Students need the bus position, so start sharing straight away.
      if (!locationController.locationActive.value) {
        await locationController.startLocationSharing();
      }
    }
  }

  /// Start radius: returns the phone's position when the driver is within
  /// the start radius of the first stop, otherwise shows why and
  /// returns null. The server checks the same rule again.
  Future<Position?> _checkStartRadius() async {
    final stops = _stops;
    final first = stops.isNotEmpty ? stops.first : null;
    final int radius = scheduleController.startRadiusMeters.value;

    // Every trip starts at the depot; without a depot, the first stop.
    final schedules = scheduleController;
    final bool useDepot =
        schedules.depotLatitude != null && schedules.depotLongitude != null;
    final String place = useDepot ? 'the depot' : 'the first stop';
    final String placeName = useDepot
        ? (schedules.depotName.value ?? 'the depot')
        : (first?.routeName ?? 'the first stop');
    final double? placeLat =
        useDepot ? schedules.depotLatitude : first?.latitude;
    final double? placeLng =
        useDepot ? schedules.depotLongitude : first?.longitude;

    try {
      isOperationBusy.value = true;

      if (!await Geolocator.isLocationServiceEnabled()) {
        AppFeedback.error(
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
        AppFeedback.error(
          'Start Trip',
          'Location permission is needed to check you are at $place.',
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

      // No coordinates for the start place: nothing to compare (server agrees).
      if (placeLat == null || placeLng == null) return position;

      final double meters = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        placeLat,
        placeLng,
      );

      if (meters > radius) {
        final String away = meters < 1000
            ? '${meters.round()} m'
            : '${(meters / 1000).toStringAsFixed(1)} km';

        AppFeedback.error(
          'Too far from $place',
          'You are $away from $placeName. Move within '
              '$radius m of $place to start this trip.',
        );
        return null;
      }

      return position;
    } on TimeoutException {
      AppFeedback.error(
        'Start Trip',
        'No GPS signal yet. Move to an open area and try again.',
      );
      return null;
    } catch (e) {
      AppFeedback.error('Start Trip', 'Unable to get your location.');
      return null;
    } finally {
      isOperationBusy.value = false;
    }
  }

  /// Buses for the picker (In Service, not on a trip, planned first).
  Future<DriverAvailableBuses> fetchAvailableBuses(int scheduleId) async {
    final token = await requireToken();

    if (token == null) {
      throw ApiException(
        message: 'Please sign in again.',
        statusCode: 401,
      );
    }

    final response = await api.getAvailableBuses(token, scheduleId);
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
      action: (token) => api.nextOperationStop(
        token: token,
        operationId: operation.operationId,
      ),
      onSuccess: (updated) {
        activeOperation.value = updated;
        clearArrival();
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
    if (operationState != 'operating') return false;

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

    clearArrival();

    if (id != null) {
      await LocationBackgroundService.dismissArrival(id);
    }
  }

  /// Also used by the location controller when sharing stops.
  void clearArrival() {
    arrivalBusRouteId.value = null;
    arrivalStopName.value = null;
  }

  /// Asks for confirmation, then completes the trip.
  Future<void> confirmCompleteTrip() async {
    final operation = activeOperation.value;
    if (operation == null) return;

    final bool early = !isAtFinalStop;

    final ok = await AppFeedback.confirm(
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
      action: (token) => api.completeOperation(
        token: token,
        operationId: operation.operationId,
      ),
      onSuccess: (completed) {
        locationController.stopLocationSharing();
        activeOperation.value = null;
        lastCompleted.value = completed;
        dismissedCompletedId.value = null;
      },
    );

    // Refresh "trips completed today", today's list and the history.
    if (!isTripActive) {
      await scheduleController.loadToday();
      await scheduleController.loadSchedules();
      await historyController.loadTrips();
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

        return AppFeedback.confirm(
          title: 'Trip in progress',
          message: 'You are driving $bus on $trip. Complete the trip before '
              'signing out, otherwise students and the admin will still see '
              'this bus as running.',
          confirmLabel: 'Go to trip',
        );
      }

      final ok = await AppFeedback.confirm(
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
  }

  Future<void> _runOperationAction({
    required String title,
    required Future<Map<String, dynamic>> Function(String token) action,
    required void Function(DriverOperationModel operation) onSuccess,
  }) async {
    if (isOperationBusy.value) return;

    try {
      isOperationBusy.value = true;

      final token = await requireToken();
      if (token == null) return;

      final response = await action(token);

      onSuccess(
        DriverOperationModel.fromJson(
          Map<String, dynamic>.from(response['data']),
        ),
      );

      AppFeedback.success(title, response['message'] ?? 'Done.');
    } on ApiException catch (e) {
      if (e.statusCode == 401) return;

      AppFeedback.error(title, e.message);

      // The server state may have changed (trip ended, bus taken, ...).
      if (e.statusCode == 404 || e.statusCode == 409 || e.statusCode == 422) {
        await loadOperation();
        await scheduleController.loadToday();
      }
    } catch (e) {
      AppFeedback.error(title, 'Unable to connect to the server.');
    } finally {
      isOperationBusy.value = false;
    }
  }

  // ------------------------------------------------------------
  // Distance / ETA to the next stop (straight line from the bus's
  // last GPS point, refreshed every 10 s by the background service)
  // ------------------------------------------------------------

  /// The stop the bus is driving to: the one after the current stop,
  /// or the final stop when the bus is already there. Null when no trip.
  DriverStopModel? get targetStop {
    if (operationState != 'operating') return null;
    return followingStop ?? nextStop;
  }

  /// True when the bus's last GPS point is recent enough to use.
  bool get gpsFresh {
    if (!locationController.locationActive.value) return false;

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
    final planned = clockToMinutes(_schedule?.startTime);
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
    final schedule = _schedule;
    final op = displayedOperation;

    if (schedule == null) return '-';
    if (op?.startTime == null) return 'Planned ${schedule.startLabel}';

    // Still running after the planned finish time.
    if (operationState == 'operating') {
      final end = clockToMinutes(schedule.endTime);
      final now = DateTime.now();
      final nowMinutes = now.hour * 60 + now.minute;

      if (end != null && nowMinutes > end) {
        return '${nowMinutes - end} min past end ${schedule.endLabel}';
      }
    }

    return 'Started ${op!.startLabel} · plan ${schedule.startLabel}';
  }
}
