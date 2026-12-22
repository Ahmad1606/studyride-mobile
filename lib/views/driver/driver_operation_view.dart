import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/driver/driver_controller.dart';
import '../../models/driver_schedule_model.dart';
import '../../widgets/driver/driver_ui.dart';
import 'operation_status_view.dart';

/// Bus Operation tab (driver design spec, section 6).
/// Ready -> Start Trip -> Next Stop ... -> Complete Trip -> New Trip.
/// The state comes from bus_operations; the three-state row is read-only.
class DriverOperationView extends StatelessWidget {
  const DriverOperationView({super.key});

  @override
  Widget build(BuildContext context) {
    final DriverController controller = Get.find<DriverController>();

    return RefreshIndicator(
      color: DriverColors.primary,
      onRefresh: controller.refreshAll,
      child: Obx(() {
        final String state = controller.operationState.value;
        final schedule = controller.selected.value;

        return ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _buildHeader(controller, state),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: _buildBody(controller, state, schedule),
            ),
          ],
        );
      }),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader(DriverController controller, String state) {
    final Color color = DriverUi.operationColor(state);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
      decoration: BoxDecoration(
        gradient: DriverUi.operationHeaderGradient(state),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BUS OPERATION',
                      style: DriverUi.eyebrow(color: color),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      DriverUi.operationLabel(state),
                      style: DriverUi.poppins(
                        26,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      DriverUi.operationSublabel(state),
                      style: DriverUi.inter(
                        12,
                        color: Colors.white.withOpacity(0.60),
                      ),
                    ),
                  ],
                ),
              ),
              DriverProgressRing(
                size: 72,
                value: controller.tripProgress,
                color: color,
                child: Icon(
                  DriverUi.operationIcon(state),
                  color: color,
                  size: 28,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Read-only state indicator.
          Row(
            children: [
              _buildStateChip('Ready', 'ready', state),
              const SizedBox(width: 8),
              _buildStateChip('Operating', 'operating', state),
              const SizedBox(width: 8),
              _buildStateChip('Completed', 'completed', state),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStateChip(String label, String value, String current) {
    final bool active = value == current;
    final Color color = DriverUi.operationColor(value);

    return Expanded(
      child: Container(
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? color : Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: DriverUi.inter(
            11.5,
            weight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? Colors.white : Colors.white.withOpacity(0.55),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BODY
  // ============================================================

  Widget _buildBody(
    DriverController controller,
    String state,
    DriverScheduleModel? schedule,
  ) {
    if (controller.isLoading.value && !controller.hasSchedules) {
      return const DriverLoadingCard();
    }

    if (schedule == null) {
      return const DriverMessageCard(
        icon: Icons.event_busy_rounded,
        title: 'No trip selected',
        message:
            'Open the Assignment tab and tap one of Today\'s Trips, then come back here to start it.',
      );
    }

    final Color color = DriverUi.operationColor(state);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // "Arrived at ...?" (bus within 50 m of the next stop).
        if (controller.showArrivalPrompt) ...[
          DriverArrivalCard(
            stopName: controller.arrivalLabel,
            busy: controller.isOperationBusy.value,
            onConfirm: controller.confirmArrival,
            onDismiss: controller.dismissArrival,
          ),
          const SizedBox(height: 16),
        ],
        _buildDescription(controller, state, color),
        const SizedBox(height: 16),
        const DriverSectionTitle('Current Trip'),
        const SizedBox(height: 10),
        _buildCurrentTrip(controller, state, schedule),
        if (state == 'operating') ...[
          const SizedBox(height: 16),
          const DriverSectionTitle('Trip Timeline'),
          const SizedBox(height: 10),
          _buildTimeline(controller),
        ],
        const SizedBox(height: 20),
        ..._buildActions(controller, state),
      ],
    );
  }

  // ============================================================
  // STATE DESCRIPTION
  // ============================================================

  Widget _buildDescription(
    DriverController controller,
    String state,
    Color color,
  ) {
    String text;

    switch (state) {
      case 'operating':
        text = controller.isAtFinalStop
            ? 'You are at the final stop. Complete the trip when all passengers have alighted.'
            : 'Tap Next Stop as you leave each stop, so students can see where the bus is.';
        break;
      case 'completed':
        final op = controller.displayedOperation;
        text = 'Trip finished at ${op?.endLabel ?? '--:--'}. '
            'Tap New Trip when you are ready for the next run.';
        break;
      default:
        final String? timeNote = controller.selected.value?.timeNote;
        text = controller.startBlockedReason ??
            '${timeNote != null ? '$timeNote ' : ''}'
                'Tap Start Trip, choose your bus, then start at '
                '${controller.nextStop?.routeName ?? 'the first stop'}.';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              DriverUi.operationIcon(state),
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${DriverUi.operationLabel(state)} · '
                  '${DriverUi.operationSublabel(state)}',
                  style: DriverUi.poppins(13.5),
                ),
                const SizedBox(height: 3),
                Text(
                  text,
                  style: DriverUi.inter(
                    12,
                    color: DriverColors.text,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CURRENT TRIP
  // ============================================================

  Widget _buildCurrentTrip(
    DriverController controller,
    String state,
    DriverScheduleModel schedule,
  ) {
    final op = controller.displayedOperation;

    final String departure =
        op != null ? op.startLabel : 'Scheduled ${schedule.startLabel}';

    String stopText;

    switch (state) {
      case 'operating':
        stopText = op?.currentStop ?? controller.nextStop?.routeName ?? '-';
        break;
      case 'completed':
        stopText =
            controller.stops.isNotEmpty ? controller.stops.last.routeName : '-';
        break;
      default:
        stopText = controller.nextStop?.routeName ?? '-';
    }

    final String passengers = op != null
        ? '${op.passengers} / ${op.capacity}'
        : schedule.bus != null
            ? '0 / ${schedule.bus!.capacity}'
            : '-';

    // Plan vs actual: the trip's own bus once started, else the planned one.
    final String busText = op?.plateNo != null
        ? op!.plateNo!
        : schedule.bus != null
            ? '${schedule.bus!.plateNo} (planned)'
            : 'You choose at Start Trip';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: DriverUi.card(),
      child: Column(
        children: [
          _buildRow('Bus', busText),
          _buildRow(
            'Trip',
            schedule.isAssigned ? 'Assigned to you' : 'Covering',
          ),
          _buildRow(
            'Route',
            '${schedule.scheduleCode} · ${schedule.scheduleName}',
          ),
          _buildRow('Departure', departure),
          _buildRow(
            state == 'ready' ? 'First Stop' : 'Current Stop',
            stopText,
          ),
          _buildRow('Passengers', passengers, last: true),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool last = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(
                bottom: BorderSide(color: DriverColors.background),
              ),
      ),
      child: Row(
        children: [
          Text(label, style: DriverUi.inter(12, color: DriverColors.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DriverUi.inter(
                12.5,
                weight: FontWeight.w600,
                color: DriverColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TRIP TIMELINE (operating only)
  // ============================================================

  Widget _buildTimeline(DriverController controller) {
    final op = controller.activeOperation.value;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: DriverUi.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                alignment: Alignment.center,
                child: const Icon(
                  Icons.flag_rounded,
                  size: 18,
                  color: DriverColors.success,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Trip started · ${op?.startLabel ?? '--:--'}',
                style: DriverUi.inter(
                  12.5,
                  weight: FontWeight.w600,
                  color: DriverColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DriverStopTimeline(
            stops: controller.stops,
            currentIndex: controller.currentStopIndex,
            accent: DriverColors.warning,
            currentLabel: 'Current stop',
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  List<Widget> _buildActions(DriverController controller, String state) {
    final bool busy = controller.isOperationBusy.value;

    Widget primary;

    switch (state) {
      case 'operating':
        if (controller.isAtFinalStop) {
          primary = DriverActionButton(
            label: 'Complete Trip',
            icon: Icons.check_circle_rounded,
            loading: busy,
            gradient: const LinearGradient(
              colors: [DriverColors.success, Color(0xFF047857)],
            ),
            onTap: controller.confirmCompleteTrip,
          );
        } else {
          final next = controller.followingStop;

          primary = DriverActionButton(
            label: next != null ? 'Next Stop · ${next.routeName}' : 'Next Stop',
            icon: Icons.skip_next_rounded,
            loading: busy,
            onTap: controller.nextStopAction,
          );
        }
        break;
      case 'completed':
        primary = DriverActionButton(
          label: 'New Trip',
          icon: Icons.replay_rounded,
          loading: busy,
          onTap: controller.newTrip,
        );
        break;
      default:
        primary = DriverActionButton(
          label: 'Start Trip',
          icon: Icons.play_arrow_rounded,
          loading: busy,
          onTap: controller.startBlockedReason == null
              ? controller.startTrip
              : null,
        );
    }

    return [
      primary,
      if (state == 'operating' && !controller.isAtFinalStop) ...[
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed: busy ? null : controller.confirmCompleteTrip,
            child: Text(
              'End trip early',
              style: DriverUi.inter(
                12.5,
                weight: FontWeight.w600,
                color: DriverColors.error,
              ),
            ),
          ),
        ),
      ] else
        const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        height: 50,
        child: OutlinedButton.icon(
          onPressed: () => Get.to(() => const OperationStatusView()),
          style: OutlinedButton.styleFrom(
            foregroundColor: DriverColors.primary,
            side: const BorderSide(color: DriverColors.primary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.insights_rounded, size: 18),
          label: Text(
            'View Operation Status',
            style: DriverUi.inter(
              13.5,
              weight: FontWeight.w700,
              color: DriverColors.primary,
            ),
          ),
        ),
      ),
    ];
  }
}
