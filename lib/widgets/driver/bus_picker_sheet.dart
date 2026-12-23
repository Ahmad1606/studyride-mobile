import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../core/services/api_service.dart';
import '../../controllers/driver/driver_trip_controller.dart';
import '../../models/driver_schedule_model.dart';
import 'driver_ui.dart';

/// Start Trip: the driver confirms the bus actually used (plan vs actual).
/// Lists In Service buses that are not on another trip; the planned bus
/// is first and preselected when it is free. Type a plate to filter.
/// Returns the chosen BusID with Navigator.pop, or null when cancelled.
class BusPickerSheet extends StatefulWidget {
  final DriverScheduleModel schedule;

  const BusPickerSheet({super.key, required this.schedule});

  @override
  State<BusPickerSheet> createState() => _BusPickerSheetState();
}

class _BusPickerSheetState extends State<BusPickerSheet> {
  final DriverTripController controller = Get.find<DriverTripController>();
  final TextEditingController searchController = TextEditingController();

  DriverAvailableBuses? result;
  String? error;
  bool loading = true;
  int? selectedBusId;
  String query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final data = await controller.fetchAvailableBuses(
        widget.schedule.scheduleId,
      );

      if (!mounted) return;

      setState(() {
        result = data;

        final planned = data.buses.where((bus) => bus.isPlanned);
        final stillThere = data.buses.any((bus) => bus.busId == selectedBusId);

        if (planned.isNotEmpty) {
          selectedBusId = planned.first.busId;
        } else if (!stillThere) {
          selectedBusId = null;
        }

        loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.message;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        error = 'Unable to load the buses. Check your connection.';
        loading = false;
      });
    }
  }

  /// Plates are compared without spaces, like the admin search.
  static String _normalise(String value) =>
      value.replaceAll(' ', '').toUpperCase();

  List<DriverAvailableBus> get _filtered {
    final buses = result?.buses ?? const <DriverAvailableBus>[];
    final q = _normalise(query);

    if (q.isEmpty) return buses;

    return buses.where((bus) => _normalise(bus.plateNo).contains(q)).toList();
  }

  DriverAvailableBus? get _selected {
    for (final bus in result?.buses ?? const <DriverAvailableBus>[]) {
      if (bus.busId == selectedBusId) return bus;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final planned = result?.planned;
    final selected = _selected;

    return Container(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 14),
                decoration: BoxDecoration(
                  color: AppTheme.borderColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Choose your bus', style: AppTheme.heading(18)),
                  const SizedBox(height: 2),
                  Text(
                    '${widget.schedule.day} · ${widget.schedule.startLabel} – '
                    '${widget.schedule.endLabel} · ${widget.schedule.stopCount} stops',
                    style: AppTheme.body(12, color: AppTheme.mutedColor),
                  ),
                  if (planned != null && !planned.available) ...[
                    const SizedBox(height: 12),
                    _buildPlannedWarning(planned),
                  ],
                  const SizedBox(height: 12),
                  _buildSearch(),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            Flexible(child: _buildList()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                children: [
                  DriverActionButton(
                    label: selected != null
                        ? 'Start trip on ${selected.plateNo}'
                        : 'Choose a bus',
                    icon: Icons.play_arrow_rounded,
                    loading: false,
                    onTap: selected == null
                        ? null
                        : () => Navigator.of(context).pop(selected.busId),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Cancel',
                      style: AppTheme.body(
                        13,
                        weight: FontWeight.w600,
                        color: AppTheme.mutedColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlannedWarning(DriverPlannedBus planned) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.warningColor.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.warningColor.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppTheme.warningColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Planned bus ${planned.plateNo} can\'t be used: '
              '${planned.reason ?? 'not available'} Choose another bus.',
              style: AppTheme.body(
                12,
                color: AppTheme.textColor,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller: searchController,
        textCapitalization: TextCapitalization.characters,
        onChanged: (value) => setState(() => query = value),
        style: AppTheme.body(14, color: AppTheme.darkColor),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: 'Type the bus plate, e.g. VKN 1234',
          hintStyle: AppTheme.body(13.5, color: AppTheme.mutedColor),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 19,
            color: AppTheme.mutedColor,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
        ),
      ),
    );
  }

  Widget _buildList() {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(28),
        child: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
      );
    }

    if (error != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              error!,
              textAlign: TextAlign.center,
              style: AppTheme.body(12.5, color: AppTheme.errorColor),
            ),
            TextButton(onPressed: _load, child: const Text('Try again')),
          ],
        ),
      );
    }

    final buses = _filtered;

    if (buses.isEmpty) {
      final bool searching = query.trim().isNotEmpty;

      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Text(
          searching
              ? 'No free bus matches "${query.trim()}". The bus must be registered '
                  'and In Service. Ask the admin if it is missing.'
              : 'No bus is free right now. Every In Service bus is on a trip.',
          textAlign: TextAlign.center,
          style: AppTheme.body(12.5, color: AppTheme.mutedColor, height: 1.4),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      itemCount: buses.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final bus = buses[index];
        final bool isSelected = bus.busId == selectedBusId;

        return GestureDetector(
          onTap: () => setState(() => selectedBusId = bus.busId),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppTheme.primaryColor.withOpacity(0.08)
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color:
                    isSelected ? AppTheme.primaryColor : AppTheme.borderColor,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: isSelected ? AppTheme.primaryColor : AppTheme.mutedColor,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bus.plateNo,
                        style: AppTheme.heading(15, weight: FontWeight.w800),
                      ),
                      Text(
                        '${bus.campusLocation ?? '-'} · ${bus.capacity} seats',
                        style: AppTheme.body(11.5, color: AppTheme.mutedColor),
                      ),
                    ],
                  ),
                ),
                if (bus.isPlanned)
                  const DriverBadge(
                    text: 'Planned',
                    color: AppTheme.successColor,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
