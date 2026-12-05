import 'driver_schedule_model.dart';

/// One bus_operations row, as returned by the /api/driver/operations endpoints.
class DriverOperationModel {
  final int operationId;

  /// Null when the driver was covering (not assigned to the schedule).
  final int? driverScheduleId;
  final bool isCovering;
  final int scheduleId;
  final String scheduleCode;
  final String? scheduleName;

  /// The bus actually used on this trip (chosen at Start Trip).
  final int? busId;
  final String? plateNo;

  /// Full details of the trip's bus (null on old responses).
  final DriverBusModel? bus;

  final String status;
  final DateTime? startTime;
  final DateTime? endTime;

  /// Time of the latest GPS update .
  final DateTime? lastLocationTime;
  final double? latitude;
  final double? longitude;
  final double? heading;

  final int currentBusRouteId;
  final String? currentStop;

  /// Position of the current stop in RouteSequence order (0-based), or -1.
  final int currentStopIndex;
  final int stopCount;

  /// Students checked in on this trip (student check-in flow).
  final int passengers;
  final int capacity;
  final int seatsAvailable;

  DriverOperationModel({
    required this.operationId,
    this.driverScheduleId,
    required this.isCovering,
    required this.scheduleId,
    required this.scheduleCode,
    this.scheduleName,
    this.busId,
    this.plateNo,
    this.bus,
    required this.status,
    this.startTime,
    this.endTime,
    this.lastLocationTime,
    this.latitude,
    this.longitude,
    this.heading,
    required this.currentBusRouteId,
    this.currentStop,
    required this.currentStopIndex,
    required this.stopCount,
    required this.passengers,
    required this.capacity,
    required this.seatsAvailable,
  });

  bool get isActive => status == 'Active';

  bool get isCompleted => status == 'Completed';

  String get startLabel => _clock(startTime);

  String get endLabel => _clock(endTime);

  static String _clock(DateTime? value) {
    if (value == null) return '--:--';

    return formatClock(
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}',
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  static int? _toIntOrNull(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value');
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse('$value');
  }

  static DateTime? _toDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse('$value');
  }

  factory DriverOperationModel.fromJson(Map<String, dynamic> json) {
    final driverScheduleId = _toIntOrNull(json['DriverScheduleID']);

    return DriverOperationModel(
      operationId: _toInt(json['OperationID']),
      driverScheduleId: driverScheduleId,
      isCovering: json['IsCovering'] == null
          ? driverScheduleId == null
          : json['IsCovering'] == true,
      scheduleId: _toInt(json['ScheduleID']),
      scheduleCode: json['ScheduleCode']?.toString() ?? '-',
      scheduleName: json['ScheduleName']?.toString(),
      busId: _toIntOrNull(json['BusID']),
      plateNo: json['BusPlateNo']?.toString(),
      bus: json['Bus'] is Map<String, dynamic>
          ? DriverBusModel.fromJson(json['Bus'] as Map<String, dynamic>)
          : null,
      status: json['OperationStatus']?.toString() ?? '-',
      startTime: _toDate(json['StartTime']),
      endTime: _toDate(json['EndTime']),
      lastLocationTime: _toDate(json['Time']),
      latitude: _toDouble(json['Latitude']),
      longitude: _toDouble(json['Longitude']),
      heading: _toDouble(json['Heading']),
      currentBusRouteId: _toInt(json['CurrentBusRouteID']),
      currentStop: json['CurrentStop']?.toString(),
      currentStopIndex: json['CurrentStopIndex'] == null
          ? -1
          : _toInt(json['CurrentStopIndex']),
      stopCount: _toInt(json['StopCount']),
      passengers: _toInt(json['Passengers']),
      capacity: _toInt(json['Capacity']),
      seatsAvailable: _toInt(json['SeatsAvailable']),
    );
  }
}
