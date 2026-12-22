/// Models for the driver schedule endpoints:
/// GET /api/driver/schedules, GET /api/driver/today,
/// GET /api/driver/schedules/{scheduleId}, GET /api/driver/buses/available.
library;

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}

int? _toIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value');
}

double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse('$value');
}

bool _toBool(dynamic value, {bool fallback = false}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  final text = '$value'.toLowerCase();
  return text == '1' || text == 'true';
}

/// "06:30:00" -> "06:30". Also handles "2026-10-29 06:30:00".
String formatClock(String? value) {
  if (value == null || value.trim().isEmpty) return '--:--';

  String time = value.trim();

  if (time.contains('T')) {
    time = time.split('T').last;
  } else if (time.contains(' ')) {
    time = time.split(' ').last;
  }

  final parts = time.split(':');

  if (parts.length < 2) return value;

  return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
}

/// Minutes since midnight, or null if the time can't be read.
int? clockToMinutes(String? value) {
  final clock = formatClock(value);
  final parts = clock.split(':');

  if (parts.length != 2) return null;

  final hours = int.tryParse(parts[0]);
  final minutes = int.tryParse(parts[1]);

  if (hours == null || minutes == null) return null;

  return hours * 60 + minutes;
}

/// The schedule's planned bus.
class DriverBusModel {
  final int busId;

  /// Same as the plate (the API no longer sends B01 codes).
  final String busCode;
  final String plateNo;
  final String? campusLocation;
  final int capacity;
  final String status;
  final String? note;

  DriverBusModel({
    required this.busId,
    required this.busCode,
    required this.plateNo,
    this.campusLocation,
    required this.capacity,
    required this.status,
    this.note,
  });

  bool get inService => status.toLowerCase() == 'active';

  /// "In Service" / "Not in Service", same labels as the admin.
  String get statusLabel => inService ? 'In Service' : 'Not in Service';

  factory DriverBusModel.fromJson(Map<String, dynamic> json) {
    final plate = json['BusPlateNo']?.toString() ?? '-';

    return DriverBusModel(
      busId: _toInt(json['BusID']),
      busCode: json['BusCode']?.toString() ?? plate,
      plateNo: plate,
      campusLocation: json['BusCampusLocation']?.toString(),
      capacity: _toInt(json['Capacity']),
      status: json['BusStatus']?.toString() ?? '-',
      note: json['BusNote']?.toString(),
    );
  }
}

class DriverStopModel {
  final int busRouteId;
  final int routeSequence;
  final int routeId;
  final String routeName;
  final double? latitude;
  final double? longitude;

  DriverStopModel({
    required this.busRouteId,
    required this.routeSequence,
    required this.routeId,
    required this.routeName,
    this.latitude,
    this.longitude,
  });

  bool get hasCoordinates => latitude != null && longitude != null;

  factory DriverStopModel.fromJson(Map<String, dynamic> json) {
    return DriverStopModel(
      busRouteId: _toInt(json['BusRouteID']),
      routeSequence: _toInt(json['RouteSequence']),
      routeId: _toInt(json['RouteID']),
      routeName: json['RouteName']?.toString() ?? '-',
      latitude: _toDouble(json['Latitude']),
      longitude: _toDouble(json['Longitude']),
    );
  }
}

/// A bus running this schedule right now (detail endpoint).
class DriverRunningBus {
  final int operationId;
  final String? plateNo;
  final String? driverName;
  final String? currentStop;
  final String? startedAt;
  final bool isMine;

  DriverRunningBus({
    required this.operationId,
    this.plateNo,
    this.driverName,
    this.currentStop,
    this.startedAt,
    required this.isMine,
  });

  factory DriverRunningBus.fromJson(Map<String, dynamic> json) {
    return DriverRunningBus(
      operationId: _toInt(json['OperationID']),
      plateNo: json['BusPlateNo']?.toString(),
      driverName: json['DriverName']?.toString(),
      currentStop: json['CurrentStop']?.toString(),
      startedAt: json['StartedAt']?.toString(),
      isMine: _toBool(json['IsMine']),
    );
  }
}

class DriverScheduleModel {
  /// Null when the driver is not assigned (covering).
  final int? driverScheduleId;
  final bool isAssigned;
  final int scheduleId;
  final String scheduleCode;

  /// Auto label from the admin system, e.g. "Monday 07:30-09:00".
  final String scheduleName;
  final String day;
  final bool isToday;
  final String? startTime;
  final String? endTime;
  final String status;
  final int stopCount;
  final bool hasEnoughStops;
  final int tripsCompletedToday;

  /// Buses running this schedule now (any driver).
  final int runningCount;

  /// Planned bus. Null = "No fixed bus".
  final DriverBusModel? bus;

  /// Upcoming / Due / Ended (today and detail endpoints only).
  final String? timeStatus;
  final String? timeNote;
  final int minutesToStart;

  /// From GET /api/driver/today.
  final bool canStart;
  final String? reason;
  final bool myTripRunning;

  /// Only filled by the detail endpoint.
  final List<DriverStopModel> stops;
  final List<DriverRunningBus> runningBuses;

  DriverScheduleModel({
    this.driverScheduleId,
    required this.isAssigned,
    required this.scheduleId,
    required this.scheduleCode,
    required this.scheduleName,
    required this.day,
    required this.isToday,
    this.startTime,
    this.endTime,
    required this.status,
    required this.stopCount,
    required this.hasEnoughStops,
    required this.tripsCompletedToday,
    required this.runningCount,
    this.bus,
    this.timeStatus,
    this.timeNote,
    this.minutesToStart = 0,
    this.canStart = true,
    this.reason,
    this.myTripRunning = false,
    this.stops = const [],
    this.runningBuses = const [],
  });

  factory DriverScheduleModel.fromJson(Map<String, dynamic> json) {
    final stopsJson = json['Stops'];
    final runningJson = json['RunningBuses'];
    final stopCount = _toInt(json['StopCount']);

    return DriverScheduleModel(
      driverScheduleId: _toIntOrNull(json['DriverScheduleID']),
      isAssigned: _toBool(
        json['IsAssigned'],
        fallback: json['DriverScheduleID'] != null,
      ),
      scheduleId: _toInt(json['ScheduleID']),
      scheduleCode: json['ScheduleCode']?.toString() ?? '-',
      scheduleName: json['ScheduleName']?.toString() ?? '-',
      day: json['Day']?.toString() ?? '-',
      isToday: _toBool(json['IsToday']),
      startTime: json['StartTime']?.toString(),
      endTime: json['EndTime']?.toString(),
      status: json['Status']?.toString() ?? '-',
      stopCount: stopCount,
      hasEnoughStops: _toBool(json['HasEnoughStops'], fallback: stopCount >= 2),
      tripsCompletedToday: _toInt(json['TripsCompletedToday']),
      runningCount: _toInt(json['RunningCount']),
      bus: json['Bus'] is Map
          ? DriverBusModel.fromJson(Map<String, dynamic>.from(json['Bus']))
          : null,
      timeStatus: json['TimeStatus']?.toString(),
      timeNote: json['TimeNote']?.toString(),
      minutesToStart: _toInt(json['MinutesToStart']),
      canStart: _toBool(json['CanStart'], fallback: true),
      reason: json['Reason']?.toString(),
      myTripRunning: _toBool(json['MyTripRunning']),
      stops: stopsJson is List
          ? stopsJson
              .map((stop) =>
                  DriverStopModel.fromJson(Map<String, dynamic>.from(stop)))
              .toList()
          : const [],
      runningBuses: runningJson is List
          ? runningJson
              .map((item) =>
                  DriverRunningBus.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : const [],
    );
  }

  bool get isActive => status.toLowerCase() == 'active';

  String get startLabel => formatClock(startTime);

  String get endLabel => formatClock(endTime);

  /// Planned bus plate, or "No fixed bus".
  String get busLabel => bus?.plateNo ?? 'No fixed bus';

  String get plateLabel => bus?.plateNo ?? 'No fixed bus';

  /// Service hours, e.g. "8h" or "7h 30m".
  String get durationLabel {
    final start = clockToMinutes(startTime);
    final end = clockToMinutes(endTime);

    if (start == null || end == null) return '-';

    int total = end - start;
    if (total < 0) total += 24 * 60;

    final hours = total ~/ 60;
    final minutes = total % 60;

    if (minutes == 0) return '${hours}h';
    if (hours == 0) return '${minutes}m';

    return '${hours}h ${minutes}m';
  }

  /// How far through the shift we are right now (0.0 - 1.0).
  /// Only meaningful for today's schedule.
  double get shiftProgress {
    if (!isToday) return 0;

    final start = clockToMinutes(startTime);
    final end = clockToMinutes(endTime);

    if (start == null || end == null || end <= start) return 0;

    final now = DateTime.now();
    final current = now.hour * 60 + now.minute;

    return ((current - start) / (end - start)).clamp(0.0, 1.0).toDouble();
  }
}

/// One bus the driver can pick at Start Trip.
class DriverAvailableBus {
  final int busId;
  final String plateNo;
  final String? campusLocation;
  final int capacity;
  final bool isPlanned;

  DriverAvailableBus({
    required this.busId,
    required this.plateNo,
    this.campusLocation,
    required this.capacity,
    required this.isPlanned,
  });

  factory DriverAvailableBus.fromJson(Map<String, dynamic> json) {
    return DriverAvailableBus(
      busId: _toInt(json['BusID']),
      plateNo: json['BusPlateNo']?.toString() ?? '-',
      campusLocation: json['BusCampusLocation']?.toString(),
      capacity: _toInt(json['Capacity']),
      isPlanned: _toBool(json['IsPlanned']),
    );
  }
}

/// The schedule's planned bus and why it can't be used, if so.
class DriverPlannedBus {
  final int busId;
  final String plateNo;
  final bool available;
  final String? reason;

  DriverPlannedBus({
    required this.busId,
    required this.plateNo,
    required this.available,
    this.reason,
  });

  factory DriverPlannedBus.fromJson(Map<String, dynamic> json) {
    return DriverPlannedBus(
      busId: _toInt(json['BusID']),
      plateNo: json['BusPlateNo']?.toString() ?? '-',
      available: _toBool(json['Available']),
      reason: json['Reason']?.toString(),
    );
  }
}

class DriverAvailableBuses {
  final List<DriverAvailableBus> buses;
  final DriverPlannedBus? planned;

  DriverAvailableBuses({
    required this.buses,
    this.planned,
  });

  factory DriverAvailableBuses.fromJson(Map<String, dynamic> json) {
    final list = json['Buses'];

    return DriverAvailableBuses(
      buses: list is List
          ? list
              .map((item) =>
                  DriverAvailableBus.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : <DriverAvailableBus>[],
      planned: json['PlannedBus'] is Map
          ? DriverPlannedBus.fromJson(
              Map<String, dynamic>.from(json['PlannedBus']),
            )
          : null,
    );
  }
}
