/// Models for GET /api/driver/trips.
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

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse('$value') ?? 0;
}

DateTime? _toDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse('$value');
}

String _clock(DateTime? value) {
  if (value == null) return '--:--';

  return '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';
}

class DriverTripModel {
  final int operationId;
  final String scheduleCode;
  final String scheduleName;

  /// Same as the plate (the API no longer sends B01 codes).
  final String? busCode;
  final String? plateNo;

  /// True when the driver covered a schedule they were not assigned to.
  final bool isCovering;
  final DateTime? startTime;
  final DateTime? endTime;
  final int passengers;
  final String status;

  /// Schedule start "07:30", minutes started late (+) / early (-),
  /// and whether that is within the on-time margin (5 min).
  final String? plannedStart;
  final int? startDelayMinutes;
  final bool? onTime;

  DriverTripModel({
    required this.operationId,
    required this.scheduleCode,
    required this.scheduleName,
    this.busCode,
    this.plateNo,
    this.isCovering = false,
    this.startTime,
    this.endTime,
    required this.passengers,
    required this.status,
    this.plannedStart,
    this.startDelayMinutes,
    this.onTime,
  });

  bool get isCancelled => status == 'Cancelled';

  /// "30 Oct 2026"
  String get dateLabel {
    final date = startTime ?? endTime;
    if (date == null) return '-';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// "06:58 – 07:40"
  String get timeRange => '${_clock(startTime)} – ${_clock(endTime)}';

  factory DriverTripModel.fromJson(Map<String, dynamic> json) {
    final onTime = json['OnTime'];

    return DriverTripModel(
      operationId: _toInt(json['OperationID']),
      scheduleCode: json['ScheduleCode']?.toString() ?? '-',
      scheduleName: json['ScheduleName']?.toString() ?? '-',
      busCode: json['BusCode']?.toString(),
      plateNo: json['BusPlateNo']?.toString(),
      isCovering: json['IsCovering'] == true,
      startTime: _toDate(json['StartTime']),
      endTime: _toDate(json['EndTime']),
      passengers: _toInt(json['Passengers']),
      status: json['Status']?.toString() ?? '-',
      plannedStart: json['PlannedStart']?.toString(),
      startDelayMinutes: _toIntOrNull(json['StartDelayMinutes']),
      onTime: onTime == null ? null : onTime == true,
    );
  }
}

class DriverTripSummary {
  final int totalTrips;
  final int tripsToday;
  final int totalPassengers;
  final double? averageRating;
  final int ratingCount;
  final String? memberSince;

  /// Trips today that started on time, and the rates in % (null = no trips).
  final int onTimeToday;
  final int? onTimeRateToday;
  final int? onTimeRate;

  /// Total hours on completed trips.
  final double hoursDriven;

  DriverTripSummary({
    required this.totalTrips,
    required this.tripsToday,
    required this.totalPassengers,
    this.averageRating,
    required this.ratingCount,
    this.memberSince,
    this.onTimeToday = 0,
    this.onTimeRateToday,
    this.onTimeRate,
    this.hoursDriven = 0,
  });

  /// "4.8", or "-" when no student has rated a trip yet.
  String get ratingLabel => averageRating?.toStringAsFixed(1) ?? '-';

  /// "75%", or "-" when there is no completed trip to compare.
  String get onTimeTodayLabel =>
      onTimeRateToday == null ? '-' : '$onTimeRateToday%';

  String get onTimeRateLabel => onTimeRate == null ? '-' : '$onTimeRate%';

  /// "3.5h" / "42h".
  String get hoursLabel {
    if (hoursDriven <= 0) return '0h';
    return hoursDriven < 10
        ? '${hoursDriven.toStringAsFixed(1)}h'
        : '${hoursDriven.round()}h';
  }

  factory DriverTripSummary.fromJson(Map<String, dynamic> json) {
    final rating = json['AverageRating'];

    return DriverTripSummary(
      totalTrips: _toInt(json['TotalTrips']),
      tripsToday: _toInt(json['TripsToday']),
      totalPassengers: _toInt(json['TotalPassengers']),
      averageRating: rating == null ? null : double.tryParse('$rating'),
      ratingCount: _toInt(json['RatingCount']),
      memberSince: json['MemberSince']?.toString(),
      onTimeToday: _toInt(json['OnTimeToday']),
      onTimeRateToday: _toIntOrNull(json['OnTimeRateToday']),
      onTimeRate: _toIntOrNull(json['OnTimeRate']),
      hoursDriven: _toDouble(json['HoursDriven']),
    );
  }
}
