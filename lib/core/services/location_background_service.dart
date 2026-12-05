import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../constans/api_constants.dart';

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

  await _GpsSharer(service).run();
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
