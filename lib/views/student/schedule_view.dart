import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../controllers/student/live_track_controller.dart';
import '../../controllers/student/schedule_controller.dart';
import '../../models/timetable.dart';

/// Schedule tab = "when": the PPPH timetable, digitised.
///
/// Days with the same planned departures are merged (Mon–Thu / Fri / Sat),
/// so the student sees each list once. Today's pattern shows Departed /
/// Next / Live / Cancelled. All times are planned; Live = real bus.
class ScheduleView extends StatefulWidget {
  const ScheduleView({super.key});

  @override
  State<ScheduleView> createState() => _ScheduleViewState();
}

class _ScheduleViewState extends State<ScheduleView> {
  static const Color _liveColor = Color(0xFF059669);
  static const Color _nextColor = Color(0xFF3B82F6);
  static const Color _cancelColor = Color(0xFFDC2626);

  late final ScheduleController controller;

  /// Same live bus list as Home (refreshes every 10 s).
  late final LiveTrackController liveController;

  /// Selected pattern (by its first day, so it survives a refresh).
  int? _selectedFirstDay;

  /// Selected route filter (TripRoute.key), null = All.
  String? _routeKey;

  @override
  void initState() {
    super.initState();

    controller = Get.isRegistered<ScheduleController>()
        ? Get.find<ScheduleController>()
        : Get.put(ScheduleController());

    liveController = Get.isRegistered<LiveTrackController>()
        ? Get.find<LiveTrackController>()
        : Get.put(LiveTrackController());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Obx(() {
        final timetable = Timetable.from(controller.schedules);
        final liveIds = liveController.liveScheduleIds;
        final pattern = _currentPattern(timetable);

        return Column(
          children: [
            _buildHeader(timetable, pattern),
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.primaryColor,
                onRefresh: () async {
                  await Future.wait([
                    controller.fetchSchedules(),
                    liveController.fetchLiveBuses(silent: true, force: true),
                  ]);
                },
                child: _buildBody(timetable, pattern, liveIds),
              ),
            ),
          ],
        );
      }),
    );
  }

  /// Selected pattern, or today's, or the first one (e.g. on Sunday).
  DayPattern? _currentPattern(Timetable timetable) {
    if (timetable.isEmpty) return null;

    for (final p in timetable.patterns) {
      if (p.days.first == _selectedFirstDay) return p;
    }
    return timetable.todayPattern ?? timetable.patterns.first;
  }

  // ============================================================
  // HEADER + PATTERN TABS
  // ============================================================

  Widget _buildHeader(Timetable timetable, DayPattern? pattern) {
    final todayName = kDayNames[DateTime.now().weekday - 1];
    final bool serviceToday = timetable.todayPattern != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.darkColor,
            Color(0xFF1E3A56),
          ],
          transform: GradientRotation(
            160 * 3.1415926535 / 180,
          ),
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Bus Schedule',
            style: TextStyle(
              fontFamily: AppTheme.headingFont,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            serviceToday
                ? 'Today is $todayName · planned times'
                : 'No service today ($todayName) · planned times',
            style: const TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 12,
              color: Colors.white38,
            ),
          ),
          if (timetable.patterns.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildPatternTabs(timetable, pattern),
          ],
        ],
      ),
    );
  }

  Widget _buildPatternTabs(Timetable timetable, DayPattern? selected) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: timetable.patterns.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final p = timetable.patterns[index];
          final bool isSelected = identical(p, selected);

          return GestureDetector(
            onTap: () => setState(() {
              _selectedFirstDay = p.days.first;
              _routeKey = null;
            }),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primaryColor
                    : Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    p.label,
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? Colors.white
                          : Colors.white.withOpacity(0.6),
                    ),
                  ),
                  // Dot on the pattern that includes today.
                  if (p.includesToday) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color:
                            isSelected ? Colors.white : AppTheme.primaryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // BODY
  // ============================================================

  Widget _buildBody(
    Timetable timetable,
    DayPattern? pattern,
    Set<int> liveIds,
  ) {
    if (controller.isLoading.value && controller.schedules.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryColor),
      );
    }

    if (controller.errorMessage.value.isNotEmpty &&
        controller.schedules.isEmpty) {
      return _buildMessage(
        Icons.error_outline,
        controller.errorMessage.value,
        retry: true,
      );
    }

    if (pattern == null) {
      return _buildMessage(
        Icons.directions_bus_outlined,
        'No bus schedules have been published yet.',
      );
    }

    final routes = pattern.routes;
    final rows = pattern.rows
        .where((r) => _routeKey == null || r.route.key == _routeKey)
        .toList();

    // Status only on today's pattern.
    final states = pattern.includesToday
        ? timetable.todayStates(liveIds)
        : <TimetableRow, TripState>{};

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      children: [
        if (routes.length > 1) ...[
          _buildRouteFilter(routes),
          const SizedBox(height: 12),
        ],
        if (!pattern.includesToday)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Planned departures for ${pattern.label}',
              style: const TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 12,
                color: AppTheme.mutedColor,
              ),
            ),
          ),
        if (rows.isEmpty)
          _buildMessage(
            Icons.filter_alt_off_outlined,
            'No departures for this route.',
            inList: true,
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(23, 37, 58, 0.07),
                  blurRadius: 12,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppTheme.backgroundColor,
                    ),
                  _buildRow(rows[i], states[rows[i]], pattern),
                ],
              ],
            ),
          ),
      ],
    );
  }

  // ============================================================
  // ROUTE FILTER CHIPS
  // ============================================================

  Widget _buildRouteFilter(List<TripRoute> routes) {
    Widget chip(String label, String? key) {
      final bool selected = _routeKey == key;

      return GestureDetector(
        onTap: () => setState(() => _routeKey = key),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppTheme.darkColor : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppTheme.darkColor : const Color(0xFFE2E8F0),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppTheme.textColor,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          chip('All', null),
          for (final r in routes) ...[
            const SizedBox(width: 8),
            chip(r.label, r.key),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // ONE DEPARTURE ROW
  // ============================================================

  Widget _buildRow(TimetableRow row, TripState? state, DayPattern pattern) {
    final bool departed = state == TripState.departed;
    final bool cancelled = state == TripState.cancelled;

    // Planned bus plate (today's row, or the first day's).
    final schedule =
        row.scheduleOn(DateTime.now().weekday) ?? row.byDay.values.first;

    return InkWell(
      onTap: () => _showStops(row, state),
      child: Opacity(
        opacity: departed || cancelled ? 0.5 : 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                child: Text(
                  row.time,
                  style: TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: state == TripState.next
                        ? _nextColor
                        : AppTheme.darkColor,
                    decoration: cancelled ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.route.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        row.route.viaLabel,
                        if (schedule.hasFixedBus) schedule.busLabel,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 11,
                        color: AppTheme.mutedColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (state != null) ...[
                const SizedBox(width: 8),
                _buildState(row, state),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildState(TimetableRow row, TripState state) {
    switch (state) {
      case TripState.live:
        return _pill('● Live', _liveColor, filled: true);
      case TripState.next:
        return _pill(inLabel(row.minutes - nowMinutes()), _nextColor);
      case TripState.departed:
        return _pill('Departed', AppTheme.mutedColor);
      case TripState.cancelled:
        return _pill('Cancelled', _cancelColor);
      case TripState.upcoming:
        return const SizedBox.shrink();
    }
  }

  Widget _pill(String text, Color color, {bool filled = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? color : color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: AppTheme.bodyFont,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: filled ? Colors.white : color,
        ),
      ),
    );
  }

  // ============================================================
  // STOPS SHEET
  // ============================================================

  void _showStops(TimetableRow row, TripState? state) {
    final today = row.scheduleOn(DateTime.now().weekday);
    final bool live = state == TripState.live && today != null;
    final stops = row.route.stops;

    Get.bottomSheet(
      Container(
        constraints: BoxConstraints(maxHeight: Get.height * 0.75),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${row.time} · ${row.route.label}',
                style: const TextStyle(
                  fontFamily: AppTheme.headingFont,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkColor,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Planned departure · actual times may vary',
                style: TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 12,
                  color: AppTheme.mutedColor,
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (var i = 0; i < stops.length; i++)
                        _buildStopLine(
                          i + 1,
                          stops[i],
                          isEnd: i == 0 || i == stops.length - 1,
                          isLast: i == stops.length - 1,
                        ),
                    ],
                  ),
                ),
              ),
              if (live) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: Builder(
                    builder: (sheetContext) => ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        liveController.focusSchedule(today.scheduleID);
                      },
                      icon: const Icon(Icons.my_location_rounded, size: 18),
                      label: const Text(
                        'Track live',
                        style: TextStyle(
                          fontFamily: AppTheme.bodyFont,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _liveColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildStopLine(
    int number,
    String name, {
    required bool isEnd,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 26,
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isEnd ? AppTheme.primaryColor : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.primaryColor, width: 2),
                  ),
                  child: Text(
                    '$number',
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: isEnd ? Colors.white : AppTheme.primaryColor,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AppTheme.primaryColor.withOpacity(0.3),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 14),
              child: Text(
                name,
                style: TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 13.5,
                  fontWeight: isEnd ? FontWeight.w700 : FontWeight.w500,
                  color: AppTheme.darkColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  Widget _buildMessage(
    IconData icon,
    String text, {
    bool retry = false,
    bool inList = false,
  }) {
    final content = Column(
      children: [
        SizedBox(height: inList ? 40 : 100),
        Icon(icon, size: 42, color: AppTheme.mutedColor),
        const SizedBox(height: 12),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTheme.bodyFont,
            fontSize: 13,
            color: AppTheme.mutedColor,
          ),
        ),
        if (retry) ...[
          const SizedBox(height: 12),
          TextButton(
            onPressed: controller.fetchSchedules,
            child: const Text('Try again'),
          ),
        ],
      ],
    );

    if (inList) return content;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [content],
    );
  }
}
