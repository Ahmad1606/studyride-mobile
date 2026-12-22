import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../controllers/student/live_track_controller.dart';
import '../../controllers/student/bus_route_controller.dart';
import '../../models/bus_route_model.dart';
import 'bus_route_detail_view.dart';

/// Bus Routes: one card per stop list, with its days, times and next trip.
class BusRouteView extends StatelessWidget {
  const BusRouteView({super.key});

  // Route colours, assigned in turn to each route from the API.
  static const List<Color> _routeColors = [
    AppTheme.primaryColor,
    Color(0xFF3B82F6),
    Color(0xFF22C55E),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
  ];

  static const Color _liveColor = Color(0xFF059669);

  Color _colorFor(int index) => _routeColors[index % _routeColors.length];

  LiveTrackController get _live => Get.isRegistered<LiveTrackController>()
      ? Get.find<LiveTrackController>()
      : Get.put(LiveTrackController());

  BusRouteController get _controller => Get.isRegistered<BusRouteController>()
      ? Get.find<BusRouteController>()
      : Get.put(BusRouteController());

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final live = _live;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Column(
        children: [
          Obx(() => _buildHeader(controller.lines.length)),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.lines.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryColor,
                  ),
                );
              }

              if (controller.errorMessage.value.isNotEmpty &&
                  controller.lines.isEmpty) {
                return _buildMessage(
                  title: 'Unable to load routes',
                  subtitle: controller.errorMessage.value,
                  onRetry: controller.fetchBusRoutes,
                );
              }

              if (controller.lines.isEmpty) {
                return _buildMessage(
                  title: 'No routes available',
                  subtitle: 'There are no active bus routes at the moment.',
                  onRetry: controller.fetchBusRoutes,
                );
              }

              // Read here so the cards update when a bus starts / ends.
              final liveIds = live.liveScheduleIds;

              return RefreshIndicator(
                color: AppTheme.primaryColor,
                onRefresh: () async {
                  await Future.wait([
                    controller.fetchBusRoutes(),
                    live.fetchLiveBuses(silent: true, force: true),
                  ]);
                },
                child: _buildRouteList(controller.lines, liveIds),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // LOADING / EMPTY / ERROR MESSAGE
  // ============================================================

  Widget _buildMessage({
    required String title,
    required String subtitle,
    required Future<void> Function() onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.headingFont,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 12,
                color: AppTheme.mutedColor,
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
              ),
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
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader(int count) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 22),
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
            'Bus Routes',
            style: TextStyle(
              fontFamily: AppTheme.headingFont,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            count == 0
                ? 'Campus routes, stops and timetables'
                : '${count == 1 ? '1 route' : '$count routes'} · tap one for stops and times',
            style: const TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 12,
              color: Colors.white38,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ROUTE LIST
  // ============================================================

  Widget _buildRouteList(List<BusLineModel> lines, Set<int> liveIds) {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      itemCount: lines.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final line = lines[index];
        final color = _colorFor(index);

        return _buildRouteCard(
          line: line,
          color: color,
          liveId: line.liveScheduleId(liveIds),
          onTap: () => Get.to(
            () => BusRouteDetailView(
              scheduleId: line.firstScheduleId,
              initialLine: line,
              color: color,
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // ROUTE CARD
  // ============================================================

  Widget _buildRouteCard({
    required BusLineModel line,
    required Color color,
    required int? liveId,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(23, 37, 58, 0.07),
              blurRadius: 12,
              offset: Offset(0, 2),
            ),
          ],
        ),
        // The connector line stretches to the card's height.
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildRouteConnector(color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildRouteTitle(line: line, color: color, liveId: liveId),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        _buildMetaChip(
                          icon: _targetIcon,
                          label: line.viaLabel,
                          iconColor: color,
                        ),
                        _buildMetaChip(
                          icon: _stopwatchIcon,
                          label: '~${line.duration}',
                        ),
                        _buildMetaChip(
                          icon: _clockIcon,
                          label: line.tripsLabel,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildPatterns(line: line, color: color),
                    const SizedBox(height: 12),
                    _buildBusRow(color: color, buses: line.buses),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // LEFT CONNECTOR
  // ============================================================

  Widget _buildRouteConnector(Color color) {
    return SizedBox(
      width: 16,
      child: Column(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Container(
              width: 2,
              margin: const EdgeInsets.symmetric(vertical: 4),
              color: color.withOpacity(0.20),
            ),
          ),
          Opacity(
            opacity: 0.4,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TITLE
  // ============================================================

  Widget _buildRouteTitle({
    required BusLineModel line,
    required Color color,
    required int? liveId,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            line.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: AppTheme.headingFont,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkColor,
              height: 1.3,
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (liveId != null)
          // A bus is on this route now: tap = Live Tracking on it.
          GestureDetector(
            onTap: () => _live.focusSchedule(liveId),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: _liveColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                '● Live · Track',
                style: TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              line.daysLabelText,
              style: TextStyle(
                fontFamily: AppTheme.headingFont,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
      ],
    );
  }

  // ============================================================
  // META CHIP
  // ============================================================

  Widget _buildMetaChip({
    required String icon,
    required String label,
    Color iconColor = AppTheme.mutedColor,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.string(
          icon,
          width: 12,
          height: 12,
          colorFilter: ColorFilter.mode(
            iconColor,
            BlendMode.srcIn,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTheme.bodyFont,
            fontSize: 11,
            color: AppTheme.mutedColor,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // NEXT TRIP STRIP
  // ============================================================

  Widget _buildPatterns({
    required BusLineModel line,
    required Color color,
  }) {
    final next = line.nextTrip;
    final bool nextToday = next != null && next.daysAhead == 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final p in line.patterns)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 62,
                    child: Text(
                      p.label,
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.includesToday ? color : AppTheme.darkColor,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      p.timesLabel,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 11,
                        color: AppTheme.textColor,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 2),
          Text(
            'Next planned: ${line.nextLabel}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: nextToday ? color : AppTheme.darkColor,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BUS ROW
  // ============================================================

  Widget _buildBusRow({
    required Color color,
    required List<String> buses,
  }) {
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: buses.map((bus) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  bus,
                  style: TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'View route',
              style: TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 11,
                color: AppTheme.mutedColor,
              ),
            ),
            const SizedBox(width: 3),
            SvgPicture.string(
              _chevronIcon,
              width: 14,
              height: 14,
            ),
          ],
        ),
      ],
    );
  }

  // ============================================================
  // META SVG ICONS
  // ============================================================

  static const String _clockIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<circle cx="12" cy="12" r="8.5"
stroke="currentColor"
stroke-width="1.5"/>
<path d="M12 7V12L15 14"
stroke="currentColor"
stroke-width="1.5"
stroke-linecap="round"
stroke-linejoin="round"/>
</svg>
''';

  static const String _stopwatchIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<circle cx="12" cy="13" r="7"
stroke="currentColor"
stroke-width="1.5"/>
<path d="M12 6V3M9.5 3H14.5"
stroke="currentColor"
stroke-width="1.5"
stroke-linecap="round"/>
<path d="M17 8L19 6"
stroke="currentColor"
stroke-width="1.5"
stroke-linecap="round"/>
<path d="M12 10V13L14 14"
stroke="currentColor"
stroke-width="1.5"
stroke-linecap="round"/>
</svg>
''';

  static const String _targetIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<circle cx="12" cy="12" r="8"
stroke="currentColor"
stroke-width="1.5"/>
<circle cx="12" cy="12" r="4"
stroke="currentColor"
stroke-width="1.5"/>
<circle cx="12" cy="12" r="1.5"
fill="currentColor"/>
</svg>
''';

  static const String _chevronIcon = '''
<svg viewBox="0 0 24 24" fill="none"
xmlns="http://www.w3.org/2000/svg">
<path d="M9 6L15 12L9 18"
stroke="#8994A5"
stroke-width="1.5"
stroke-linecap="round"
stroke-linejoin="round"/>
</svg>
''';
}
