class ReportFeedbackTypes {
  static const String feedback = 'Feedback';

  static const List<String> reportCategories = [
    'Bus Delay',
    'Driver Behaviour',
    'Bus Condition',
    'Overcrowding',
    'App Issue',
    'Other',
  ];
}

int _toInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse('${value ?? ''}') ?? 0;
}

int? _toIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  return int.tryParse('$value');
}

String _toStr(dynamic value) => value == null ? '' : value.toString();

bool _toBool(dynamic value) =>
    value == true || value == 1 || value == '1' || value == 'true';

/// "Mon 07:30" from a schedule name like "Monday 07:30-09:00".
String shortScheduleLabel(String scheduleName) {
  final parts = scheduleName.trim().split(' ');
  if (parts.length < 2) return scheduleName;

  final day = parts[0].length >= 3 ? parts[0].substring(0, 3) : parts[0];
  return '$day ${parts[1].split('-').first}';
}

/// "Today", "Yesterday", "28 Oct" or "28 Oct 2025" from a "Y-m-d" string.
String friendlyDate(String? ymd) {
  if (ymd == null || ymd.isEmpty) return '';
  final date = DateTime.tryParse(ymd);
  if (date == null) return ymd;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  final diff = today.difference(day).inDays;

  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';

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
  final label = '${date.day} ${months[date.month - 1]}';
  return date.year == now.year ? label : '$label ${date.year}';
}

bool isTodayDate(String? ymd) {
  if (ymd == null || ymd.isEmpty) return false;
  final date = DateTime.tryParse(ymd);
  if (date == null) return false;
  final now = DateTime.now();
  return date.year == now.year &&
      date.month == now.month &&
      date.day == now.day;
}

/// A trip the student checked in to (from GET /api/report-feedback/trips).
class FeedbackTripModel {
  final int checkInID;
  final int operationID;
  final String operationStatus;
  final String tripDate;
  final String tripTime;
  final bool hasRated;
  final String scheduleName;
  final String busPlateNo;

  FeedbackTripModel({
    required this.checkInID,
    required this.operationID,
    required this.operationStatus,
    required this.tripDate,
    required this.tripTime,
    required this.hasRated,
    required this.scheduleName,
    required this.busPlateNo,
  });

  factory FeedbackTripModel.fromJson(Map<String, dynamic> json) {
    return FeedbackTripModel(
      checkInID: _toInt(json['CheckInID']),
      operationID: _toInt(json['OperationID']),
      operationStatus: _toStr(json['OperationStatus']),
      tripDate: _toStr(json['TripDate']),
      tripTime: _toStr(json['TripTime']),
      hasRated: _toBool(json['HasRated']),
      scheduleName: _toStr(json['ScheduleName']),
      busPlateNo: _toStr(json['BusPlateNo']),
    );
  }

  /// The trip's bus plate (shown once).
  String get busLabel => busPlateNo;

  /// "Mon 07:30" badge (replaces the old R05 code).
  String get shortLabel => shortScheduleLabel(scheduleName);

  String get whenLabel {
    final date = friendlyDate(tripDate);
    if (tripTime.isEmpty) return date;
    return date.isEmpty ? tripTime : '$date, $tripTime';
  }
}

/// One of the student's submissions (from GET /api/report-feedback).
class ReportFeedbackModel {
  final int reportFeedbackID;
  final String type;
  final String description;
  final int? rating;
  final String createdDate;
  final String createdTime;
  final int? checkInID;
  final int? busOperationID;
  final String scheduleName;
  final String busPlateNo;

  ReportFeedbackModel({
    required this.reportFeedbackID,
    required this.type,
    required this.description,
    required this.rating,
    required this.createdDate,
    required this.createdTime,
    required this.checkInID,
    required this.busOperationID,
    required this.scheduleName,
    required this.busPlateNo,
  });

  factory ReportFeedbackModel.fromJson(Map<String, dynamic> json) {
    final trip = json['Trip'] is Map<String, dynamic>
        ? json['Trip'] as Map<String, dynamic>
        : <String, dynamic>{};

    return ReportFeedbackModel(
      reportFeedbackID: _toInt(json['ReportFeedbackID']),
      type: _toStr(json['ReportFeedbackType']),
      description: _toStr(json['Description']),
      rating: _toIntOrNull(json['Rating']),
      createdDate: _toStr(json['CreatedDate']),
      createdTime: _toStr(json['CreatedTime']),
      checkInID: _toIntOrNull(json['CheckInID']),
      busOperationID: _toIntOrNull(json['BusOperationID']),
      scheduleName: _toStr(trip['ScheduleName']),
      busPlateNo: _toStr(trip['BusPlateNo']),
    );
  }

  bool get isFeedback => type == ReportFeedbackTypes.feedback;

  bool get hasTrip => busOperationID != null;

  /// "PLATE · Monday 07:30-09:00"
  String get tripLabel =>
      [busPlateNo, scheduleName].where((s) => s.isNotEmpty).join(' · ');

  String get whenLabel {
    final date = friendlyDate(createdDate);
    if (createdTime.isEmpty) return date;
    return date.isEmpty ? createdTime : '$date, $createdTime';
  }
}
