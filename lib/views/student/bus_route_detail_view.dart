import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../controllers/student/live_track_controller.dart';
import '../../models/timetable.dart';
import '../../controllers/student/bus_route_detail_controller.dart';
import '../../models/bus_route_model.dart';

/// One route: next trip, map, stops in order and the weekly timetable.
class BusRouteDetailView extends StatelessWidget {
  const BusRouteDetailView({
    super.key,
    required this.scheduleId,
    required this.color,
    this.initialLine,
    this.highlightScheduleId,
  });

  /// Any schedule on this route (used to load / refresh it).
  final int scheduleId;
  final Color color;

  /// Passed from the Bus Routes list so the screen shows at once.
  final BusLineModel? initialLine;

  /// From Live Tracking: mark this trip as "This trip" in the timetable.
  final int? highlightScheduleId;

  static const Color _liveColor = Color(0xFF059669);

  @override
  Widget build(BuildContext context) {
    final tag = 'route_$scheduleId';

    final controller = Get.isRegistered<BusRouteDetailController>(tag: tag)
        ? Get.find<BusRouteDetailController>(tag: tag)
        : Get.put(
            BusRouteDetailController(
              scheduleId: scheduleId,
              initialLine: initialLine,
            ),
            tag: tag,
          );

    final live = Get.isRegistered<LiveTrackController>()
        ? Get.find<LiveTrackController>()
        : Get.put(LiveTrackController());

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Obx(() {
        final line = controller.line.value;
        final liveId = line?.liveScheduleId(live.liveScheduleIds);

        return Column(
          children: [
            _buildHeader(line),
            Expanded(
              child: RefreshIndicator(
                color: color,
                onRefresh: controller.fetchDetail,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: line == null
                      ? [_buildLoadState(controller)]
                      : [
                          _buildInfoStrip(line),
                          if (liveId != null) ...[
                            const SizedBox(height: 12),
                            _buildTrackLive(live, liveId),
                          ],
                          const SizedBox(height: 20),
                          _buildSectionTitle('Stop Sequence'),
                          const SizedBox(height: 12),
                          _buildStops(line),
                          const SizedBox(height: 20),
                          _buildSectionTitle('Planned Timetable'),
                          const SizedBox(height: 12),
                          _buildTimetable(line),
                        ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildLoadState(BusRouteDetailController controller) {
    if (controller.errorMessage.value.isNotEmpty) {
      return _buildMessage(
        controller.errorMessage.value,
        onRetry: controller.fetchDetail,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Center(child: CircularProgressIndicator(color: color)),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: AppTheme.headingFont,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppTheme.darkColor,
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader(BusLineModel? line) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 52, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.darkColor,
            Color(0xFF1E3A56),
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.chevron_left_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line?.name ?? 'Bus Route',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
                if (line != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${line.viaLabel} · ${line.stopsLabel} · ~${line.duration}',
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 12,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (line != null) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: color.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                line.daysLabelText,
                style: TextStyle(
                  fontFamily: AppTheme.headingFont,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // INFO STRIP
  // ============================================================

  Widget _buildInfoStrip(BusLineModel line) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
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
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: _buildInfoItem(line.nextLabel, 'Next planned'),
            ),
            _buildDivider(),
            Expanded(
              flex: 2,
              child: _buildInfoItem('${line.trips.length}', 'Per week'),
            ),
            _buildDivider(),
            Expanded(
              flex: 3,
              child: _buildInfoItem(line.buses.join(', '), 'Bus'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(String value, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.headingFont,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 10,
              color: AppTheme.mutedColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      color: AppTheme.backgroundColor,
    );
  }

  // ============================================================
  // TRACK LIVE (a bus is running on this route now)
  // ============================================================

  Widget _buildTrackLive(LiveTrackController live, int scheduleId) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: ElevatedButton.icon(
        onPressed: () {
          Get.back();
          live.focusSchedule(scheduleId);
        },
        icon: const Icon(Icons.my_location_rounded, size: 18),
        label: const Text(
          'Bus on this route now · Track live',
          style: TextStyle(
            fontFamily: AppTheme.bodyFont,
            fontSize: 13,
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
    );
  }

  // ============================================================
  // STOPS
  // ============================================================

  Widget _buildStops(BusLineModel line) {
    final stops = line.stops;

    if (stops.isEmpty) {
      return _buildMessage('No stops have been added to this route yet.');
    }

    return Column(
      children: [
        for (var i = 0; i < stops.length; i++)
          _buildStopItem(
            stop: stops[i],
            isFirst: i == 0,
            isLast: i == stops.length - 1,
            total: stops.length,
            index: i,
          ),
      ],
    );
  }

  Widget _buildStopItem({
    required BusStopModel stop,
    required bool isFirst,
    required bool isLast,
    required int total,
    required int index,
  }) {
    final isEnd = isFirst || isLast;

    String subtitle;
    if (isFirst) {
      subtitle = 'Starting point';
    } else if (isLast) {
      subtitle = 'Final stop';
    } else {
      subtitle = 'Stop ${index + 1} of $total';
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 2,
                    color:
                        isFirst ? Colors.transparent : color.withOpacity(0.35),
                  ),
                ),
                Container(
                  width: isEnd ? 18 : 12,
                  height: isEnd ? 18 : 12,
                  decoration: BoxDecoration(
                    color: isEnd ? color : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isEnd ? color.withOpacity(0.25) : color,
                      width: isEnd ? 4 : 2,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color:
                        isLast ? Colors.transparent : color.withOpacity(0.35),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Card
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isEnd ? color.withOpacity(0.08) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border:
                    isEnd ? Border.all(color: color.withOpacity(0.25)) : null,
                boxShadow: isEnd
                    ? null
                    : const [
                        BoxShadow(
                          color: Color.fromRGBO(23, 37, 58, 0.06),
                          blurRadius: 10,
                          offset: Offset(0, 2),
                        ),
                      ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stop.name,
                          style: TextStyle(
                            fontFamily: AppTheme.headingFont,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: isEnd ? color : AppTheme.darkColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontFamily: AppTheme.bodyFont,
                            fontSize: 11,
                            color: AppTheme.mutedColor,
                          ),
                        ),
                        if (isEnd) ...[
                          const SizedBox(height: 8),
                          _buildBadge(isFirst ? 'Origin' : 'Destination'),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Stop ${(index + 1).toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.mutedColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PLANNED TIMETABLE (days with the same times merged)
  // ============================================================

  Widget _buildTimetable(BusLineModel line) {
    final patterns = line.patterns;

    if (patterns.isEmpty) {
      return _buildMessage('No departures planned on this route.');
    }

    final nextId = line.nextTrip?.trip.scheduleId;

    return Column(
      children: [
        for (final p in patterns) ...[
          _buildPatternCard(p, nextId),
          const SizedBox(height: 10),
        ],
        const Text(
          'Planned times. Actual times may vary — use Live Tracking.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppTheme.bodyFont,
            fontSize: 11,
            color: AppTheme.mutedColor,
          ),
        ),
      ],
    );
  }

  Widget _buildPatternCard(LinePattern pattern, int? nextId) {
    final bool isToday = pattern.includesToday;
    final int today = DateTime.now().weekday;
    final int now = nowMinutes();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isToday ? Border.all(color: color.withOpacity(0.35)) : null,
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(23, 37, 58, 0.06),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isToday
                ? '${pattern.label} · today (${kShortDays[today - 1]})'
                : pattern.label,
            style: TextStyle(
              fontFamily: AppTheme.headingFont,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isToday ? color : AppTheme.darkColor,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in pattern.slots)
                _buildTimeChip(
                  slot.time,
                  departed: isToday && slot.minutes < now,
                  isNext: isToday &&
                      nextId != null &&
                      slot.byDay[today]?.scheduleId == nextId,
                  isThis: highlightScheduleId != null &&
                      slot.hasSchedule(highlightScheduleId!),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeChip(
    String time, {
    required bool departed,
    required bool isNext,
    required bool isThis,
  }) {
    final bool strong = isNext || isThis;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: strong ? color : AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        isThis ? '$time · This trip' : (isNext ? '$time · Next' : time),
        style: TextStyle(
          fontFamily: AppTheme.bodyFont,
          fontSize: 12,
          fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
          color: strong
              ? Colors.white
              : departed
                  ? AppTheme.mutedColor.withOpacity(0.6)
                  : AppTheme.darkColor,
          decoration: departed && !strong ? TextDecoration.lineThrough : null,
        ),
      ),
    );
  }

  Widget _buildMessage(String text, {Future<void> Function()? onRetry}) {
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 12,
              color: AppTheme.mutedColor,
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: color),
              child: const Text(
                'Try again',
                style: TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
