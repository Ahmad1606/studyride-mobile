import 'bus_schedule_model.dart';

/// Planned timetable helpers for the student app (Schedule tab and Home).
///
/// The PPPH timetable repeats: Mon–Thu are the same, Fri differs, Sat is
/// short. Instead of 7 day tabs, days with exactly the same planned
/// departures are merged into one "pattern" (e.g. "Mon–Thu").
/// All times are PLANNED; Live Tracking is the real position.

const List<String> kShortDays = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const List<String> kDayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// "Monday" / "Mon" -> 1 ... 7 (same as DateTime.weekday). 0 = unknown.
int weekdayOf(String day) {
  final d = day.trim().toLowerCase();
  if (d.length < 3) return 0;

  for (var i = 0; i < kDayNames.length; i++) {
    if (kDayNames[i].toLowerCase().startsWith(d.substring(0, 3))) {
      return i + 1;
    }
  }
  return 0;
}

/// "07:15", "7:15", "07:15:00" -> minutes after midnight.
int? minutesOf(String time) {
  final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(time);
  if (match == null) return null;

  final h = int.parse(match.group(1)!);
  final m = int.parse(match.group(2)!);
  if (h > 23 || m > 59) return null;
  return h * 60 + m;
}

/// 435 -> "7:15", 795 -> "13:15" (same style as the PPPH sheet).
String clockOf(int minutes) {
  final h = minutes ~/ 60;
  final m = (minutes % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

int nowMinutes() {
  final now = DateTime.now();
  return now.hour * 60 + now.minute;
}

/// "in 20 min", "in 1 h 5 min".
String inLabel(int minutesAway) {
  if (minutesAway <= 0) return 'now';
  if (minutesAway < 60) return 'in $minutesAway min';
  final h = minutesAway ~/ 60;
  final m = minutesAway % 60;
  return m == 0 ? 'in $h h' : 'in $h h $m min';
}

/// [1,2,3,4] -> "Mon–Thu", [5] -> "Fri", [1,3] -> "Mon, Wed".
String daysLabel(List<int> days) {
  final list = days.where((d) => d >= 1 && d <= 7).toList()..sort();
  if (list.isEmpty) return '-';
  if (list.length == 7) return 'Every day';

  var consecutive = true;
  for (var i = 1; i < list.length; i++) {
    if (list[i] != list[i - 1] + 1) consecutive = false;
  }

  if (consecutive && list.length >= 3) {
    return '${kShortDays[list.first - 1]}–${kShortDays[list.last - 1]}';
  }
  return list.map((d) => kShortDays[d - 1]).join(', ');
}

/// The stop list a schedule follows (from bus_routes in /api/bus-schedules).
class TripRoute {
  /// Same stops in the same order = same key, e.g. "3-5-7".
  final String key;
  final List<String> stops;

  TripRoute(this.key, this.stops);

  factory TripRoute.of(BusScheduleModel schedule) {
    final ids = <String>[];
    final names = <String>[];

    for (final item in schedule.busRoutes) {
      if (item is! Map) continue;
      ids.add('${item['RouteID']}');

      final route = item['route'];
      if (route is Map && route['RouteName'] != null) {
        names.add(route['RouteName'].toString());
      }
    }

    return TripRoute(ids.join('-'), names);
  }

  bool get hasStops => stops.isNotEmpty;

  /// "DHUAM → PAP"
  String get label {
    if (stops.isEmpty) return 'Route not set';
    if (stops.length == 1) return stops.first;
    return '${stops.first} → ${stops.last}';
  }

  /// "via FTKMA, FTKEE, FTKPM +2" / "Direct".
  String get viaLabel {
    if (stops.length <= 2) return 'Direct';
    final middle = stops.sublist(1, stops.length - 1);
    if (middle.length <= 3) return 'via ${middle.join(', ')}';
    return 'via ${middle.take(3).join(', ')} +${middle.length - 3}';
  }
}

/// One planned departure time on one route, across the days of a pattern.
class TimetableRow {
  final int minutes;
  final TripRoute route;

  /// weekday -> that day's schedule (each day has its own schedule row).
  final Map<int, BusScheduleModel> byDay;

  TimetableRow(this.minutes, this.route, this.byDay);

  String get time => clockOf(minutes);

  BusScheduleModel? scheduleOn(int weekday) => byDay[weekday];
}

/// Days that share exactly the same planned departures.
class DayPattern {
  final List<int> days;
  final List<TimetableRow> rows;

  DayPattern(this.days, this.rows);

  String get label => daysLabel(days);

  bool get includesToday => days.contains(DateTime.now().weekday);

  /// Distinct routes in this pattern (for the filter chips).
  List<TripRoute> get routes {
    final seen = <String>{};
    return [
      for (final row in rows)
        if (seen.add(row.route.key)) row.route,
    ];
  }
}

/// Planned state of one of TODAY's departures.
enum TripState { cancelled, live, departed, next, upcoming }

/// Builds the merged timetable from GET /api/bus-schedules.
class Timetable {
  final List<DayPattern> patterns;

  Timetable(this.patterns);

  factory Timetable.from(List<BusScheduleModel> schedules) {
    final today = DateTime.now().weekday;

    // weekday -> rows
    final perDay = <int, List<TimetableRow>>{};

    for (final s in schedules) {
      final day = weekdayOf(s.day);
      final minutes = minutesOf(s.startTime);
      if (day == 0 || minutes == null) continue;

      // Inactive = not running. Only today's are kept (as "Cancelled").
      if (!s.isActive && day != today) continue;

      perDay.putIfAbsent(day, () => []).add(
            TimetableRow(minutes, TripRoute.of(s), {day: s}),
          );
    }

    // Signature of a day = its ACTIVE planned departures (time + route).
    String signature(int day) {
      final keys = [
        for (final row in perDay[day] ?? <TimetableRow>[])
          if (row.byDay[day]!.isActive) '${row.minutes}|${row.route.key}',
      ]..sort();
      return keys.join(',');
    }

    // Group days (Mon -> Sun) with the same signature.
    final groups = <String, List<int>>{};
    for (var day = 1; day <= 7; day++) {
      if ((perDay[day] ?? []).isEmpty) continue;
      // A day with a cancelled trip today stays on its own.
      final hasCancelled = perDay[day]!.any((r) => !r.byDay[day]!.isActive);
      final key = hasCancelled ? 'day$day' : signature(day);
      groups.putIfAbsent(key, () => []).add(day);
    }

    final patterns = <DayPattern>[];

    for (final days in groups.values) {
      // Merge the same time + route across the days into one row.
      final merged = <String, TimetableRow>{};

      for (final day in days) {
        for (final row in perDay[day]!) {
          final schedule = row.byDay[day]!;
          final key = '${row.minutes}|${row.route.key}|${schedule.isActive}';

          final existing = merged[key];
          if (existing == null || existing.byDay.containsKey(day)) {
            // New row (or a 2nd bus at the same time on the same day).
            merged[existing == null ? key : '$key|${schedule.scheduleID}'] =
                TimetableRow(row.minutes, row.route, {day: schedule});
          } else {
            existing.byDay[day] = schedule;
          }
        }
      }

      final rows = merged.values.toList()
        ..sort((a, b) {
          final byTime = a.minutes.compareTo(b.minutes);
          return byTime != 0 ? byTime : a.route.label.compareTo(b.route.label);
        });

      patterns.add(DayPattern(days, rows));
    }

    patterns.sort((a, b) => a.days.first.compareTo(b.days.first));
    return Timetable(patterns);
  }

  bool get isEmpty => patterns.isEmpty;

  DayPattern? get todayPattern {
    for (final p in patterns) {
      if (p.includesToday) return p;
    }
    return null;
  }

  /// State of each of today's rows: Cancelled / Live / Departed / Next.
  /// [liveScheduleIds] = schedules with a running trip (Live Tracking).
  Map<TimetableRow, TripState> todayStates(Set<int> liveScheduleIds) {
    final pattern = todayPattern;
    if (pattern == null) return {};

    final today = DateTime.now().weekday;
    final now = nowMinutes();
    final states = <TimetableRow, TripState>{};
    var nextGiven = false;

    for (final row in pattern.rows) {
      final s = row.scheduleOn(today);
      if (s == null) continue;

      if (!s.isActive) {
        states[row] = TripState.cancelled;
      } else if (liveScheduleIds.contains(s.scheduleID)) {
        states[row] = TripState.live;
      } else if (row.minutes < now) {
        states[row] = TripState.departed;
      } else if (!nextGiven) {
        states[row] = TripState.next;
        nextGiven = true;
      } else {
        states[row] = TripState.upcoming;
      }
    }

    return states;
  }

  /// Home "Next buses": live ones first, then the next planned today.
  List<TimetableRow> nextToday(Set<int> liveScheduleIds, {int count = 3}) {
    final states = todayStates(liveScheduleIds);
    final rows = states.entries
        .where((e) =>
            e.value == TripState.live ||
            e.value == TripState.next ||
            e.value == TripState.upcoming)
        .map((e) => e.key)
        .toList()
      ..sort((a, b) => a.minutes.compareTo(b.minutes));

    return rows.take(count).toList();
  }

  /// First planned departure after today: "Mon 7:15", or null.
  String? nextDayLabel() {
    final today = DateTime.now().weekday;

    for (var ahead = 1; ahead <= 7; ahead++) {
      final day = (today - 1 + ahead) % 7 + 1;

      for (final p in patterns) {
        if (!p.days.contains(day)) continue;

        final rows = p.rows.where((r) => r.byDay[day]?.isActive ?? false);
        if (rows.isEmpty) continue;

        final when = ahead == 1 ? 'Tomorrow' : kShortDays[day - 1];
        return '$when ${rows.first.time}';
      }
    }
    return null;
  }
}
