import '../../schedule/models/timetable.dart';

/// One stop on a route, in order.
class BusStopModel {
  final int busRouteId;
  final int sequence;
  final int routeId;
  final String name;
  final double? latitude;
  final double? longitude;

  BusStopModel({
    required this.busRouteId,
    required this.sequence,
    required this.routeId,
    required this.name,
    this.latitude,
    this.longitude,
  });

  factory BusStopModel.fromJson(Map<String, dynamic> json) {
    return BusStopModel(
      busRouteId: int.tryParse('${json['BusRouteID']}') ?? 0,
      sequence: int.tryParse('${json['RouteSequence']}') ?? 0,
      routeId: int.tryParse('${json['RouteID']}') ?? 0,
      name: json['RouteName']?.toString() ?? 'Unnamed Stop',
      latitude: double.tryParse('${json['Latitude']}'),
      longitude: double.tryParse('${json['Longitude']}'),
    );
  }
}

/// One schedule (planned departure) that runs on a route.
class LineTripModel {
  final int scheduleId;
  final String scheduleName;
  final String day;

  /// "7:30 AM"
  final String startTime;
  final String endTime;

  /// "07:30", for sorting and "next".
  final String start24;
  final String? busPlateNo;

  LineTripModel({
    required this.scheduleId,
    required this.scheduleName,
    required this.day,
    required this.startTime,
    required this.endTime,
    required this.start24,
    this.busPlateNo,
  });

  factory LineTripModel.fromJson(Map<String, dynamic> json) {
    String? text(dynamic value) {
      final s = value?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    return LineTripModel(
      scheduleId: int.tryParse('${json['ScheduleID']}') ?? 0,
      scheduleName: text(json['ScheduleName']) ?? '-',
      day: text(json['Day']) ?? '-',
      startTime: text(json['StartTime']) ?? '-',
      endTime: text(json['EndTime']) ?? '-',
      start24: text(json['Start24']) ?? '00:00',
      busPlateNo: text(json['BusPlateNo']),
    );
  }

  /// 1 = Monday ... 7 = Sunday, 0 = unknown.
  int get dayIndex => weekdayOf(day);

  /// Minutes after midnight.
  int get startMinutes => minutesOf(start24) ?? 0;

  /// "7:15", "13:15" (PPPH style).
  String get time => clockOf(startMinutes);
}

/// The next planned departure of a route.
class NextTrip {
  final LineTripModel trip;

  /// 0 = today, 1 = tomorrow, ...
  final int daysAhead;

  NextTrip(this.trip, this.daysAhead);

  /// "Today 15:15", "Tomorrow 7:15", "Mon 7:15".
  String get label {
    final String when;
    if (daysAhead == 0) {
      when = 'Today';
    } else if (daysAhead == 1) {
      when = 'Tomorrow';
    } else {
      final d = trip.dayIndex;
      when = d >= 1 && d <= 7 ? kShortDays[d - 1] : '-';
    }
    return '$when ${trip.time}';
  }
}

/// One planned time inside a pattern, with each day's schedule.
class LineSlot {
  final int minutes;
  final Map<int, LineTripModel> byDay;

  LineSlot(this.minutes, this.byDay);

  String get time => clockOf(minutes);

  bool hasSchedule(int scheduleId) =>
      byDay.values.any((t) => t.scheduleId == scheduleId);
}

/// Days of this route with the same planned times (e.g. Mon–Thu).
class LinePattern {
  final List<int> days;
  final List<LineSlot> slots;

  LinePattern(this.days, this.slots);

  String get label => daysLabel(days);

  bool get includesToday => days.contains(DateTime.now().weekday);

  /// "7:15 · 9:15 · 13:15"
  String get timesLabel => slots.map((s) => s.time).join(' · ');
}

/// A route = one ordered list of stops, shared by its planned departures
/// (GET /api/bus-routes groups the schedules on the server).
class BusLineModel {
  final String key;

  /// "First stop → Last stop"
  final String name;
  final String fromStop;
  final String toStop;
  final int stopCount;
  final String duration;
  final List<BusStopModel> stops;
  final List<LineTripModel> trips;

  BusLineModel({
    required this.key,
    required this.name,
    required this.fromStop,
    required this.toStop,
    required this.stopCount,
    required this.duration,
    required this.stops,
    required this.trips,
  });

  factory BusLineModel.fromJson(Map<String, dynamic> json) {
    final stopList = json['Stops'] is List ? json['Stops'] as List : [];
    final tripList = json['Schedules'] is List ? json['Schedules'] as List : [];

    return BusLineModel(
      key: json['RouteKey']?.toString() ?? '',
      name: json['Name']?.toString() ?? 'Unnamed Route',
      fromStop: json['FromStop']?.toString() ?? '-',
      toStop: json['ToStop']?.toString() ?? '-',
      stopCount: int.tryParse('${json['StopCount']}') ?? stopList.length,
      duration: json['Duration']?.toString() ?? '-',
      stops: stopList
          .whereType<Map>()
          .map((s) => BusStopModel.fromJson(Map<String, dynamic>.from(s)))
          .toList(),
      trips: tripList
          .whereType<Map>()
          .map((t) => LineTripModel.fromJson(Map<String, dynamic>.from(t)))
          .toList(),
    );
  }

  /// Used for the GetX tag and the detail refresh (any schedule works).
  int get firstScheduleId => trips.isEmpty ? 0 : trips.first.scheduleId;

  bool hasSchedule(int scheduleId) =>
      trips.any((t) => t.scheduleId == scheduleId);

  String get stopsLabel => stopCount == 1 ? '1 stop' : '$stopCount stops';

  /// "via 5 stops" (stops between the first and the last) / "Direct".
  String get viaLabel {
    final middle = stopCount - 2;
    if (middle <= 0) return 'Direct';
    return middle == 1 ? 'via 1 stop' : 'via $middle stops';
  }

  String get tripsLabel =>
      trips.length == 1 ? '1 / week' : '${trips.length} / week';

  /// Distinct planned plates, or "No fixed bus".
  List<String> get buses {
    final plates = <String>{
      for (final t in trips)
        if (t.busPlateNo != null) t.busPlateNo!,
    }.toList();
    return plates.isEmpty ? ['No fixed bus'] : plates;
  }

  /// "Mon–Sat", "Mon–Fri", "Every day".
  String get daysLabelText =>
      daysLabel(trips.map((t) => t.dayIndex).toSet().toList());

  /// A running trip on this route right now (from Live Tracking), or null.
  int? liveScheduleId(Set<int> liveScheduleIds) {
    for (final t in trips) {
      if (liveScheduleIds.contains(t.scheduleId)) return t.scheduleId;
    }
    return null;
  }

  /// Days with the same planned times merged: Mon–Thu / Fri / Sat.
  List<LinePattern> get patterns {
    final perDay = <int, List<LineTripModel>>{};
    for (final t in trips) {
      if (t.dayIndex == 0) continue;
      perDay.putIfAbsent(t.dayIndex, () => []).add(t);
    }

    // Same sorted list of times = same pattern.
    final groups = <String, List<int>>{};
    for (var day = 1; day <= 7; day++) {
      final list = perDay[day];
      if (list == null) continue;
      final times = list.map((t) => t.startMinutes).toList()..sort();
      groups.putIfAbsent(times.join(','), () => []).add(day);
    }

    final result = <LinePattern>[];

    for (final days in groups.values) {
      final slots = <int, LineSlot>{};
      for (final day in days) {
        for (final t in perDay[day]!) {
          slots
              .putIfAbsent(t.startMinutes, () => LineSlot(t.startMinutes, {}))
              .byDay[day] = t;
        }
      }

      final sorted = slots.values.toList()
        ..sort((a, b) => a.minutes.compareTo(b.minutes));
      result.add(LinePattern(days, sorted));
    }

    result.sort((a, b) => a.days.first.compareTo(b.days.first));
    return result;
  }

  /// Next planned departure within the coming week, or null.
  NextTrip? get nextTrip {
    final now = DateTime.now();
    final current = nowMinutes();

    for (var ahead = 0; ahead < 7; ahead++) {
      final weekday = now.add(Duration(days: ahead)).weekday;

      final candidates = trips
          .where((t) => t.dayIndex == weekday)
          .where((t) => ahead > 0 || t.startMinutes >= current)
          .toList()
        ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));

      if (candidates.isNotEmpty) return NextTrip(candidates.first, ahead);
    }

    return null;
  }

  String get nextLabel => nextTrip?.label ?? 'No upcoming departures';
}
