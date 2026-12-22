class BusScheduleModel {
  final int scheduleID;

  /// Auto label from the admin system, e.g. "Monday 07:30-09:00".
  final String scheduleName;
  final String day;
  final String startTime;
  final String endTime;
  final String status;

  /// Planned bus. Null = "No fixed bus" (the driver picks at Start Trip).
  final int? busID;
  final Map<String, dynamic>? bus;
  final List<dynamic> busRoutes;

  /// From the API: schedule runs today (server time).
  final bool isToday;

  /// From the API: number of buses running this schedule right now.
  final int runningCount;

  BusScheduleModel({
    required this.scheduleID,
    required this.scheduleName,
    required this.day,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.busID,
    this.bus,
    this.busRoutes = const [],
    this.isToday = false,
    this.runningCount = 0,
  });

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  factory BusScheduleModel.fromJson(Map<String, dynamic> json) {
    final today = json['IsToday'];

    return BusScheduleModel(
      scheduleID: _toInt(json['ScheduleID']) ?? 0,
      scheduleName: json['ScheduleName']?.toString() ?? '',
      day: json['Day']?.toString() ?? '',
      startTime: json['StartTime']?.toString() ?? '',
      endTime: json['EndTime']?.toString() ?? '',
      status: json['Status']?.toString() ?? '',
      busID: _toInt(json['BusID']),
      bus: json['bus'] is Map<String, dynamic>
          ? json['bus'] as Map<String, dynamic>
          : null,
      busRoutes: json['bus_routes'] is List
          ? json['bus_routes'] as List<dynamic>
          : const [],
      isToday: today == true || today == 1 || today?.toString() == '1',
      runningCount: _toInt(json['RunningCount']) ?? 0,
    );
  }

  bool get hasFixedBus => bus != null;

  String? get busPlateNo => bus?['BusPlateNo']?.toString();

  /// Plate of the planned bus, or "No fixed bus".
  String get busLabel => busPlateNo ?? 'No fixed bus';

  bool get isActive => status.isEmpty || status.toLowerCase() == 'active';

  /// Inactive schedule that was due today: shown as "Cancelled" (step 4).
  bool get isCancelledToday => isToday && !isActive;
}
