import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/driver/driver_controller.dart';
import '../../widgets/driver/driver_placeholders.dart';
import '../../models/driver_schedule_model.dart';
import '../../widgets/driver/driver_ui.dart';

/// Assigned Bus overlay (driver design spec, section 4).
/// Shows the bus actually used while a trip is shown (plan vs actual),
/// otherwise the schedule's planned bus.
/// Real: plate, capacity, status, campus, note, route.
/// Placeholder: year, fuel, service dates.
class AssignedBusView extends StatelessWidget {
  const AssignedBusView({super.key});

  @override
  Widget build(BuildContext context) {
    final DriverController controller = Get.find<DriverController>();

    return Scaffold(
      backgroundColor: DriverColors.background,
      body: Obx(() {
        final schedule = controller.selected.value;
        final DriverBusModel? bus = controller.currentBus;
        final bool isTripBus = controller.currentBusIsTripBus;
        final bool operating = controller.operationState.value == 'operating';

        return ListView(
          padding: EdgeInsets.zero,
          children: [
            DriverDetailHeader(
              title: bus != null ? bus.plateNo : 'Assigned Bus',
              subtitle: isTripBus
                  ? 'Bus used on this trip · Pre-trip Inspection'
                  : 'Vehicle · Pre-trip Inspection',
              badge: _buildBadge(
                hasBus: bus != null,
                isTripBus: isTripBus,
                operating: operating,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: schedule == null
                  ? const DriverMessageCard(
                      icon: Icons.event_busy_rounded,
                      title: 'No schedule selected',
                      message:
                          'Pick a schedule in the Assignment tab to see its bus.',
                    )
                  : bus == null
                      ? const DriverMessageCard(
                          icon: Icons.no_transfer_rounded,
                          title: 'No fixed bus',
                          message:
                              'This schedule has no planned bus. You choose the bus at Start Trip.',
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildBusVisual(
                              plate: bus.plateNo,
                              capacity: bus.capacity,
                            ),
                            const SizedBox(height: 16),
                            const DriverSectionTitle('Vehicle Details'),
                            const SizedBox(height: 10),
                            _buildDetails([
                              ('Registration No.', bus.plateNo),
                              (
                                'Route',
                                '${schedule.scheduleCode} · ${schedule.scheduleName}'
                              ),
                              ('Bus Status', bus.statusLabel),
                              ('Campus', bus.campusLocation ?? '-'),
                              ('Capacity', _capacityLabel(bus.capacity)),
                              if (bus.note != null &&
                                  bus.note!.trim().isNotEmpty)
                                ('Note', bus.note!.trim()),
                              ('Fuel Type', DriverPlaceholders.fuelType),
                              (
                                'Last Serviced',
                                DriverPlaceholders.lastServiced
                              ),
                              (
                                'Next Service Due',
                                DriverPlaceholders.nextServiceDue
                              ),
                            ]),
                          ],
                        ),
            ),
          ],
        );
      }),
    );
  }

  // ============================================================
  // HEADER BADGE
  // ============================================================

  Widget _buildBadge({
    required bool hasBus,
    required bool isTripBus,
    required bool operating,
  }) {
    if (isTripBus) {
      return DriverBadge(
        text: operating ? 'On this trip' : 'Last trip',
        color: operating ? DriverColors.success : DriverColors.secondary,
        onDark: true,
      );
    }

    if (hasBus) {
      return const DriverBadge(
        text: 'Planned',
        color: DriverColors.primary,
        onDark: true,
      );
    }

    return const DriverBadge(
      text: 'No fixed bus',
      color: DriverColors.warning,
      onDark: true,
    );
  }

  /// Capacity 0 = unlimited (same rule as student check-in).
  String _capacityLabel(int capacity) =>
      capacity <= 0 ? 'No limit' : '$capacity seats';

  // ============================================================
  // BUS VISUAL
  // ============================================================

  Widget _buildBusVisual({
    required String plate,
    required int capacity,
  }) {
    return Container(
      decoration: DriverUi.card(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            height: 140,
            color: DriverColors.primary.withOpacity(0.08),
            child: Center(
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: DriverColors.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: const Icon(
                  Icons.directions_bus_filled_rounded,
                  size: 60,
                  color: DriverColors.primary,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Row(
              children: [
                _buildStripItem('Plate', plate),
                _buildStripItem('Year', DriverPlaceholders.busYear),
                _buildStripItem(
                  'Capacity',
                  capacity <= 0 ? 'No limit' : '$capacity',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStripItem(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DriverUi.poppins(14, weight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: DriverUi.inter(10, color: DriverColors.muted),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // VEHICLE DETAILS
  // ============================================================

  Widget _buildDetails(List<(String, String)> rows) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: DriverUi.card(),
      child: Column(
        children: List.generate(rows.length, (index) {
          final (label, value) = rows[index];

          return Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              border: index == rows.length - 1
                  ? null
                  : const Border(
                      bottom: BorderSide(color: DriverColors.background),
                    ),
            ),
            child: Row(
              children: [
                Text(
                  label,
                  style: DriverUi.inter(12, color: DriverColors.muted),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    maxLines: 2,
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
        }),
      ),
    );
  }
}
