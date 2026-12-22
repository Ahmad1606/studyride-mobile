import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_constants.dart';

/// Driver GPS sharing in an Android foreground service.
///
/// Starts with Start Trip and keeps sending the position every 10 seconds,
/// also with the screen off or the app closed. It stops only when the
/// driver taps Stop Sharing or completes the trip, plus three safety stops:
/// logout, session ended (401) and trip no longer active (404 / 422).
///
/// Stop arrival (22 Nov): when the bus is within [arrivalMeters] of the
/// next stop for [arrivalReadings] updates in a row, the service tells the
/// app ("arrival") and shows an "Arrived at ...?" notification. The driver
/// confirms in the app; the stop never moves by itself.
///
/// Student stop alert (S6): the same service runs in "stop_alert" mode
/// (one background service per app). It watches one running bus and
/// alerts when it is approaching / has arrived at the chosen stop.
/// A phone is signed in as one role, so the two modes never overlap.
class LocationBackgroundService {
  LocationBackgroundService._();

  static const Duration interval = Duration(seconds: 10);

  static const String channelId = 'studyride_location';
  static const String channelName = 'Bus location sharing';
  static const int notificationId = 888;

  // "Arrived at ...?" pop-up (vibrates).
  static const String arrivalChannelId = 'studyride_arrival';
  static const String arrivalChannelName = 'Stop arrival';
  static const int arrivalNotificationId = 889;

  /// Within this distance of the next stop counts as "arrived".
  static const double arrivalMeters = 50;

  /// Updates in a row inside [arrivalMeters] before asking (avoids GPS jumps).
  static const int arrivalReadings = 2;

  /// After "Not yet", ask again only once the bus was this far away.
  static const double rearmMeters = 150;

  // SharedPreferences keys. authTokenKey must match StorageService.
  static const String authTokenKey = 'auth_token';
  static const String operationKey = 'gps_operation_id';
  static const String batteryTipKey = 'gps_battery_tip_seen';

  // Which job the service runs: driver GPS or student stop alert.
  static const String modeKey = 'bg_mode';
  static const String modeDriver = 'driver';
  static const String modeStopAlert = 'stop_alert';

  // Student stop alert
  static const String alertOperationKey = 'alert_operation_id';
  static const String alertStopKey = 'alert_bus_route_id';
  static const String alertStopNameKey = 'alert_stop_name';
  static const String alertBusKey = 'alert_bus_label';
  static const String alertStartedKey = 'alert_started_at';

  static const String alertChannelId = 'studyride_stop_alert';
  static const String alertChannelName = 'Bus arriving at your stop';
  static const int alertNotificationId = 890;

  static const Duration alertInterval = Duration(seconds: 15);
  static const Duration alertMaxDuration = Duration(minutes: 60);

  /// "Approaching" within this distance (or when the stop is next).
  static const double alertApproachMeters = 400;

  /// "Arrived" within this distance (or when the driver reaches the stop).
  static const double alertArrivedMeters = 60;

  static final FlutterBackgroundService _service = FlutterBackgroundService();

  /// Called once in main(). Does not start sharing.
  static Future<void> initialize() async {
    if (!Platform.isAndroid) return;

    final notifications = FlutterLocalNotificationsPlugin();

    await notifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );

    final android = notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        channelId,
        channelName,
        description:
            'Shown while StudyRide shares the bus location during a trip.',
        importance: Importance.low,
      ),
    );

    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        arrivalChannelId,
        arrivalChannelName,
        description: 'Asks the driver to confirm when the bus reaches a stop.',
        importance: Importance.high,
      ),
    );

    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        alertChannelId,
        alertChannelName,
        description: 'Tells you when your bus reaches your stop.',
        importance: Importance.high,
      ),
    );

    await _service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: locationServiceOnStart,
        autoStart: false,
        autoStartOnBoot: false,
        isForegroundMode: true,
        notificationChannelId: channelId,
        initialNotificationTitle: 'StudyRide: sharing bus location',
        initialNotificationContent: 'Trip in progress · starting GPS...',
        foregroundServiceNotificationId: notificationId,
        foregroundServiceTypes: [AndroidForegroundType.location],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: locationServiceOnStart,
      ),
    );
  }

  /// Android 13+: lets the "sharing bus location" notification show.
  static Future<void> requestNotificationPermission() async {
    try {
      await FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (_) {
      // Sharing still works without the notification permission.
    }
  }

  /// Starts sharing for this trip. Does nothing if it is already running for it.
  static Future<void> start(int operationId) async {
    if (await _service.isRunning()) {
      if (await savedOperationId() == operationId) return;

      // Running for an old trip: stop it first.
      _service.invoke('stop');
      await _waitUntilStopped();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(operationKey, operationId);
    await prefs.setString(modeKey, modeDriver);

    final bool started = await _service.startService();

    if (!started) {
      await prefs.remove(operationKey);
      throw StateError('The location service could not start.');
    }
  }

  /// Stop Sharing / Complete Trip / logout.
  /// Clears the saved trip first, so reopening the app does not restart it.
  static Future<void> stop() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(operationKey);

    // Logout also ends a student's stop alert.
    await clearStopAlert();

    if (await _service.isRunning()) {
      _service.invoke('stop');
    }

    await cancelArrivalNotification();
  }

  static Future<bool> isRunning() => _service.isRunning();

  /// The trip sharing was turned on for (null = sharing is off).
  static Future<int?> savedOperationId() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // the background service may have changed it
    return prefs.getInt(operationKey);
  }

  /// "Not yet" on the arrival card: don't ask again for this stop until
  /// the bus has moved away and come back.
  static Future<void> dismissArrival(int busRouteId) async {
    if (await _service.isRunning()) {
      _service.invoke('dismissArrival', {'busRouteId': busRouteId});
    }

    await cancelArrivalNotification();
  }

  static Future<void> cancelArrivalNotification() async {
    try {
      await FlutterLocalNotificationsPlugin().cancel(arrivalNotificationId);
    } catch (_) {
      // Nothing to cancel.
    }
  }

  /// Each successful send, or the latest problem (no GPS / no connection).
  static Stream<Map<String, dynamic>?> get updates => _service.on('update');

  /// The service stopped: reason = manual | session | trip_ended | missing.
  static Stream<Map<String, dynamic>?> get stopped => _service.on('stopped');

  static Future<bool> batteryTipSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(batteryTipKey) ?? false;
  }

  static Future<void> markBatteryTipSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(batteryTipKey, true);
  }

  // ------------------------------------------------------------
  // Student stop alert
  // ------------------------------------------------------------

  /// Starts watching [operationId] for the stop [busRouteId].
  /// Replaces an alert that is already running (one at a time).
  static Future<void> startStopAlert({
    required int operationId,
    required int busRouteId,
    required String stopName,
    required String busLabel,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    if (await _service.isRunning()) {
      if (prefs.getString(modeKey) != modeStopAlert) {
        throw StateError('Bus location sharing is running on this phone.');
      }

      _service.invoke('stop');
      await _waitUntilStopped();
    }

    await prefs.setString(modeKey, modeStopAlert);
    await prefs.setInt(alertOperationKey, operationId);
    await prefs.setInt(alertStopKey, busRouteId);
    await prefs.setString(alertStopNameKey, stopName);
    await prefs.setString(alertBusKey, busLabel);
    await prefs.setString(alertStartedKey, DateTime.now().toIso8601String());

    final bool started = await _service.startService();

    if (!started) {
      await clearStopAlert();
      throw StateError('The stop alert could not start.');
    }
  }

  static Future<void> cancelStopAlert() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final bool alertMode = prefs.getString(modeKey) == modeStopAlert;

    await clearStopAlert();

    if (alertMode && await _service.isRunning()) {
      _service.invoke('stop');
    }
  }

  /// The running alert {operationId, busRouteId, stopName, busLabel},
  /// or null.
  static Future<Map<String, dynamic>?> currentStopAlert() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // the service may have cleared it

    final int? operationId = prefs.getInt(alertOperationKey);
    final int? busRouteId = prefs.getInt(alertStopKey);

    if (prefs.getString(modeKey) != modeStopAlert ||
        operationId == null ||
        busRouteId == null) {
      return null;
    }

    return {
      'operationId': operationId,
      'busRouteId': busRouteId,
      'stopName': prefs.getString(alertStopNameKey) ?? 'your stop',
      'busLabel': prefs.getString(alertBusKey) ?? 'The bus',
    };
  }

  static Future<void> clearStopAlert() async {
    final prefs = await SharedPreferences.getInstance();

    if (prefs.getString(modeKey) == modeStopAlert) {
      await prefs.remove(modeKey);
    }

    for (final key in [
      alertOperationKey,
      alertStopKey,
      alertStopNameKey,
      alertBusKey,
      alertStartedKey,
    ]) {
      await prefs.remove(key);
    }
  }

  static Future<void> _waitUntilStopped() async {
    for (int i = 0; i < 50; i++) {
      if (!await _service.isRunning()) return;
      await Future.delayed(const Duration(milliseconds: 100));
    }
  }
}

// ==============================================================
// BACKGROUND SIDE (runs in the service, also when the app is closed)
// ==============================================================

@pragma('vm:entry-point')
Future<void> locationServiceOnStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();

  // Student stop alert, or driver GPS sharing (default).
  if (prefs.getString(LocationBackgroundService.modeKey) ==
      LocationBackgroundService.modeStopAlert) {
    await _StopAlertWatcher(service).run();
  } else {
    await _GpsSharer(service).run();
  }
}

/// One stop of the trip's schedule, with its coordinates.
class _StopPoint {
  final int busRouteId;
  final String name;
  final double? latitude;
  final double? longitude;

  const _StopPoint({
    required this.busRouteId,
    required this.name,
    this.latitude,
    this.longitude,
  });

  bool get hasCoordinates => latitude != null && longitude != null;
}

class _GpsSharer {
  _GpsSharer(this.service);

  final ServiceInstance service;
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<Position>? _positionSub;
  Timer? _sendTimer;
  Timer? _retryTimer;

  Position? _lastFix;
  DateTime? _lastSentAt;
  int? _operationId;
  String? _token;

  bool _sending = false;
  bool _stopped = false;

  // Stop arrival
  int? _scheduleId;
  List<_StopPoint> _stops = [];
  bool _loadingStops = false;

  int? _targetId; // BusRouteID of the next stop being watched
  int _nearCount = 0; // updates in a row within arrivalMeters
  int? _arrivedId; // next stop the bus has reached (until confirmed)
  int? _dismissedId; // "Not yet" for this stop
  int? _promptedId; // pop-up already shown for this stop

  Future<void> run() async {
    // Stop Sharing / Complete Trip / logout from the app.
    service.on('stop').listen((_) => _stop(reason: 'manual'));

    // "Not yet" on the arrival card.
    service.on('dismissArrival').listen((event) {
      final int? id = int.tryParse('${event?['busRouteId']}');
      if (id == null) return;

      _dismissedId = id;
      _arrivedId = null;
      _promptedId = null;
      _nearCount = 0;
      _cancelArrivalNotification();
    });

    try {
      await _notifications.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
    } catch (_) {
      // The arrival pop-up is optional; sharing still works.
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    _operationId = prefs.getInt(LocationBackgroundService.operationKey);
    _token = prefs.getString(LocationBackgroundService.authTokenKey);

    if (_operationId == null || _token == null || _token!.isEmpty) {
      await _stop(reason: 'missing');
      return;
    }

    _notify('Trip in progress · waiting for GPS signal...');
    _listenToGps();

    _sendTimer = Timer.periodic(
      LocationBackgroundService.interval,
      (_) => _send(),
    );
  }

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      };

  void _listenToGps() {
    _positionSub?.cancel();

    _positionSub = Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
        intervalDuration: LocationBackgroundService.interval,
      ),
    ).listen(
      (position) {
        _lastFix = position;

        // First fix: send straight away instead of waiting 10 seconds.
        if (_lastSentAt == null) {
          _send();
        }
      },
      onError: (_) {
        // GPS turned off or permission removed: keep retrying.
        _positionSub = null;
        _report('Waiting for a GPS signal...');

        _retryTimer?.cancel();
        _retryTimer = Timer(LocationBackgroundService.interval, () {
          if (!_stopped) _listenToGps();
        });
      },
      cancelOnError: true,
    );
  }

  Future<void> _send() async {
    if (_stopped || _sending) return;

    final fix = _lastFix;

    // No fix yet, or the last one is too old to call "live".
    if (fix == null ||
        DateTime.now().difference(fix.timestamp) >
            const Duration(seconds: 30)) {
      _report('Waiting for a GPS signal...');
      return;
    }

    _sending = true;

    try {
      final response = await http
          .post(
            Uri.parse(
              '${ApiConstants.driverOperations}/$_operationId/location',
            ),
            headers: _headers,
            body: jsonEncode({
              'Latitude': fix.latitude,
              'Longitude': fix.longitude,
              'Heading':
                  fix.heading >= 0 && fix.heading <= 360 ? fix.heading : null,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (_stopped) return;

      // Safety stops.
      if (response.statusCode == 401) {
        await _stop(
          reason: 'session',
          message: 'Your session has ended. Please sign in again.',
        );
        return;
      }

      if (response.statusCode == 404 || response.statusCode == 422) {
        await _stop(
          reason: 'trip_ended',
          message: 'This trip is no longer active, so sharing stopped.',
        );
        return;
      }

      if (response.statusCode == 429) {
        _report('Too many requests. Retrying...');
        return;
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        _report('Server error (${response.statusCode}). Retrying...');
        return;
      }

      Map<String, dynamic>? operation;

      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['data'] is Map) {
          operation = Map<String, dynamic>.from(decoded['data']);
        }
      } catch (_) {
        operation = null;
      }

      _lastSentAt = DateTime.now();

      final _StopPoint? arrival = await _checkArrival(fix, operation);
      final String? stop = operation?['CurrentStop']?.toString();

      _notify(
        arrival != null
            ? 'Arrived at ${arrival.name}? · tap to confirm'
            : 'Last sent ${_clock(_lastSentAt!)}${stop != null ? ' · $stop' : ''}',
      );

      service.invoke('update', {
        'operationId': _operationId,
        'sentAt': _lastSentAt!.toIso8601String(),
        'speedKmh': fix.speed >= 0 ? fix.speed * 3.6 : null,
        'error': null,
        'operation': operation,
        'arrival': arrival == null
            ? null
            : {
                'busRouteId': arrival.busRouteId,
                'stopName': arrival.name,
              },
      });
    } on TimeoutException {
      _report('No connection. Retrying...');
    } catch (_) {
      _report('No connection. Retrying...');
    } finally {
      _sending = false;
    }
  }

  // ------------------------------------------------------------
  // Stop arrival
  // ------------------------------------------------------------

  /// The next stop if the bus has reached it and the driver has not
  /// answered yet; otherwise null. Uses the trip state the server just
  /// returned (ScheduleID, CurrentStopIndex, StopCount).
  Future<_StopPoint?> _checkArrival(
    Position fix,
    Map<String, dynamic>? operation,
  ) async {
    if (operation == null) return null;

    final int? scheduleId = int.tryParse('${operation['ScheduleID']}');
    final int index = int.tryParse('${operation['CurrentStopIndex']}') ?? -1;
    final int stopCount = int.tryParse('${operation['StopCount']}') ?? 0;

    if (scheduleId == null) return null;

    // Load the stops once (again if the route changed).
    if (_scheduleId != scheduleId || _stops.length != stopCount) {
      await _loadStops(scheduleId);
    }

    final int nextIndex = index + 1;

    // Current stop unknown, or already at the final stop: nothing to ask.
    if (index < 0 || nextIndex >= _stops.length) {
      if (_targetId != null) _resetTarget(null);
      return null;
    }

    final target = _stops[nextIndex];

    // The driver moved on (Next Stop): start watching the new next stop.
    if (_targetId != target.busRouteId) {
      _resetTarget(target.busRouteId);
    }

    if (!target.hasCoordinates) return null;

    final double meters = Geolocator.distanceBetween(
      fix.latitude,
      fix.longitude,
      target.latitude!,
      target.longitude!,
    );

    _nearCount =
        meters <= LocationBackgroundService.arrivalMeters ? _nearCount + 1 : 0;

    // After "Not yet": ask again only once the bus has moved away.
    if (_dismissedId == target.busRouteId &&
        meters > LocationBackgroundService.rearmMeters) {
      _dismissedId = null;
    }

    if (_nearCount >= LocationBackgroundService.arrivalReadings &&
        _dismissedId != target.busRouteId) {
      _arrivedId = target.busRouteId;
    }

    // Stays "arrived" until the driver answers, even after driving past.
    if (_arrivedId != target.busRouteId) return null;

    if (_promptedId != target.busRouteId) {
      _promptedId = target.busRouteId;
      await _showArrivalNotification(target.name);
    }

    return target;
  }

  void _resetTarget(int? busRouteId) {
    _targetId = busRouteId;
    _nearCount = 0;
    _arrivedId = null;
    _dismissedId = null;
    _promptedId = null;
    _cancelArrivalNotification();
  }

  /// GET /api/driver/schedules/{id}: the ordered stops with coordinates
  /// (same order as the server's CurrentStopIndex).
  Future<void> _loadStops(int scheduleId) async {
    if (_loadingStops) return;
    _loadingStops = true;

    try {
      final response = await http
          .get(
            Uri.parse('${ApiConstants.driverSchedules}/$scheduleId'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode < 200 || response.statusCode >= 300) return;

      final decoded = jsonDecode(response.body);
      final list = decoded is Map && decoded['data'] is Map
          ? decoded['data']['Stops']
          : null;

      if (list is! List) return;

      _stops = list.whereType<Map>().map((stop) {
        return _StopPoint(
          busRouteId: int.tryParse('${stop['BusRouteID']}') ?? 0,
          name: stop['RouteName']?.toString() ?? 'the next stop',
          latitude: double.tryParse('${stop['Latitude']}'),
          longitude: double.tryParse('${stop['Longitude']}'),
        );
      }).toList();

      _scheduleId = scheduleId;
    } catch (_) {
      // Try again on the next update.
    } finally {
      _loadingStops = false;
    }
  }

  Future<void> _showArrivalNotification(String stopName) async {
    try {
      await _notifications.show(
        LocationBackgroundService.arrivalNotificationId,
        'Arrived at $stopName?',
        'Tap to open StudyRide and confirm the next stop.',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            LocationBackgroundService.arrivalChannelId,
            LocationBackgroundService.arrivalChannelName,
            channelDescription:
                'Asks the driver to confirm when the bus reaches a stop.',
            importance: Importance.high,
            priority: Priority.high,
            autoCancel: true,
          ),
        ),
      );
    } catch (_) {
      // Pop-up not available; the card and the GPS notification still ask.
    }
  }

  void _cancelArrivalNotification() {
    _notifications
        .cancel(LocationBackgroundService.arrivalNotificationId)
        .catchError((_) {});
  }

  // ------------------------------------------------------------
  // Helpers
  // ------------------------------------------------------------

  /// Tells the app (if open) and the notification about a problem.
  void _report(String error) {
    if (_stopped) return;

    _notify('Trip in progress · $error');

    service.invoke('update', {
      'operationId': _operationId,
      'sentAt': _lastSentAt?.toIso8601String(),
      'error': error,
    });
  }

  void _notify(String content) {
    final s = service;

    if (s is AndroidServiceInstance) {
      s.setForegroundNotificationInfo(
        title: 'StudyRide: sharing bus location',
        content: content,
      );
    }
  }

  Future<void> _stop({required String reason, String? message}) async {
    if (_stopped) return;
    _stopped = true;

    _sendTimer?.cancel();
    _retryTimer?.cancel();
    await _positionSub?.cancel();
    _cancelArrivalNotification();

    // Sharing is over for this trip: don't restart it when the app opens.
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(LocationBackgroundService.operationKey);

    service.invoke('stopped', {
      'operationId': _operationId,
      'reason': reason,
      'message': message,
    });

    service.stopSelf();
  }

  String _clock(DateTime time) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
  }
}

// ==============================================================
// STUDENT STOP ALERT (same service, "stop_alert" mode)
// ==============================================================

/// Watches one running bus for the student's chosen stop and alerts
/// "approaching" and "arrived". Checks GET /api/live-buses?lite=1 every
/// [LocationBackgroundService.alertInterval]; no GPS from this phone.
class _StopAlertWatcher {
  _StopAlertWatcher(this.service);

  final ServiceInstance service;
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  Timer? _timer;
  bool _stopped = false;
  bool _checking = false;
  bool _approachSent = false;

  String? _token;
  int? _operationId;
  int? _busRouteId;
  String _stopName = 'your stop';
  String _busLabel = 'The bus';
  DateTime _startedAt = DateTime.now();

  Future<void> run() async {
    // Cancel from the app, logout.
    service.on('stop').listen((_) => _finish(reason: 'manual'));

    try {
      await _notifications.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
    } catch (_) {
      // Alerts may not show; the ongoing notification still updates.
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    _token = prefs.getString(LocationBackgroundService.authTokenKey);
    _operationId = prefs.getInt(LocationBackgroundService.alertOperationKey);
    _busRouteId = prefs.getInt(LocationBackgroundService.alertStopKey);
    _stopName = prefs.getString(LocationBackgroundService.alertStopNameKey) ??
        _stopName;
    _busLabel =
        prefs.getString(LocationBackgroundService.alertBusKey) ?? _busLabel;
    _startedAt = DateTime.tryParse(
          prefs.getString(LocationBackgroundService.alertStartedKey) ?? '',
        ) ??
        DateTime.now();

    if (_token == null ||
        _token!.isEmpty ||
        _operationId == null ||
        _busRouteId == null) {
      await _finish(reason: 'missing');
      return;
    }

    _ongoing('Checking the bus...');
    _check();

    _timer = Timer.periodic(
      LocationBackgroundService.alertInterval,
      (_) => _check(),
    );
  }

  Future<void> _check() async {
    if (_stopped || _checking) return;

    // Safety stop after 60 minutes.
    if (DateTime.now().difference(_startedAt) >=
        LocationBackgroundService.alertMaxDuration) {
      await _alert(
        'Stop alert ended',
        '$_busLabel did not reach $_stopName within 60 minutes.',
      );
      await _finish(reason: 'timeout');
      return;
    }

    _checking = true;

    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.liveBuses}?lite=1'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $_token',
        },
      ).timeout(const Duration(seconds: 15));

      if (_stopped) return;

      if (response.statusCode == 401) {
        await _finish(reason: 'session');
        return;
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        _ongoing('Server error · retrying...');
        return;
      }

      final decoded = jsonDecode(response.body);
      final list = decoded is Map && decoded['data'] is List
          ? decoded['data'] as List
          : const [];

      Map? bus;
      for (final item in list) {
        if (item is Map &&
            int.tryParse('${item['OperationID']}') == _operationId) {
          bus = item;
          break;
        }
      }

      // Trip completed or stopped by the driver.
      if (bus == null) {
        await _alert(
          "$_busLabel's trip has ended",
          'Your stop alert for $_stopName was cancelled.',
        );
        await _finish(reason: 'trip_ended');
        return;
      }

      final stops = bus['Stops'] is List
          ? (bus['Stops'] as List).whereType<Map>().toList()
          : <Map>[];

      final int target = stops.indexWhere(
        (s) => int.tryParse('${s['BusRouteID']}') == _busRouteId,
      );

      if (target < 0) {
        await _finish(reason: 'missing');
        return;
      }

      final int current = int.tryParse('${bus['CurrentIndex']}') ?? 0;

      // Distance bus -> stop (when both have coordinates).
      double? meters;
      final double? busLat = double.tryParse('${bus['Latitude']}');
      final double? busLng = double.tryParse('${bus['Longitude']}');
      final double? stopLat = double.tryParse('${stops[target]['Latitude']}');
      final double? stopLng = double.tryParse('${stops[target]['Longitude']}');

      if (busLat != null &&
          busLng != null &&
          stopLat != null &&
          stopLng != null) {
        meters = Geolocator.distanceBetween(busLat, busLng, stopLat, stopLng);
      }

      // Arrived: the driver reached the stop, or the bus is right there.
      if (current >= target ||
          (meters != null &&
              meters <= LocationBackgroundService.alertArrivedMeters)) {
        await _alert(
          '$_busLabel has arrived at $_stopName',
          'Time to board!',
        );
        await _finish(reason: 'arrived');
        return;
      }

      final int stopsAway = target - current;

      // Approaching: your stop is next, or the bus is close.
      if (!_approachSent &&
          (stopsAway == 1 ||
              (meters != null &&
                  meters <= LocationBackgroundService.alertApproachMeters))) {
        _approachSent = true;
        await _alert(
          '$_busLabel is approaching $_stopName',
          meters != null
              ? 'About ${_distance(meters)} away. Get ready!'
              : 'Your stop is next. Get ready!',
        );
      }

      _ongoing(
        '${stopsAway == 1 ? 'Your stop is next' : '$stopsAway stops away'}'
        '${meters != null ? ' · ~${_distance(meters)}' : ''}',
      );
    } on TimeoutException {
      _ongoing('No connection · retrying...');
    } catch (_) {
      _ongoing('No connection · retrying...');
    } finally {
      _checking = false;
    }
  }

  String _distance(double meters) => meters < 1000
      ? '${meters.round()} m'
      : '${(meters / 1000).toStringAsFixed(1)} km';

  /// The quiet ongoing notification of the service.
  void _ongoing(String content) {
    final s = service;

    if (s is AndroidServiceInstance) {
      s.setForegroundNotificationInfo(
        title: 'Watching $_busLabel for $_stopName',
        content: content,
      );
    }
  }

  /// Sound + vibration alert (replaces the previous one).
  Future<void> _alert(String title, String body) async {
    try {
      await _notifications.show(
        LocationBackgroundService.alertNotificationId,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            LocationBackgroundService.alertChannelId,
            LocationBackgroundService.alertChannelName,
            channelDescription: 'Tells you when your bus reaches your stop.',
            importance: Importance.high,
            priority: Priority.high,
            autoCancel: true,
          ),
        ),
      );
    } catch (_) {
      // Notifications not allowed.
    }
  }

  Future<void> _finish({required String reason}) async {
    if (_stopped) return;
    _stopped = true;

    _timer?.cancel();

    await LocationBackgroundService.clearStopAlert();

    service.invoke('stopped', {
      'mode': LocationBackgroundService.modeStopAlert,
      'reason': reason,
      'operationId': _operationId,
    });

    service.stopSelf();
  }
}
