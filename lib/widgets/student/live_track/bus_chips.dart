import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';
import '../../../models/live_bus_model.dart';
import 'live_bus_style.dart';

/// Horizontal list of running buses (shown when more than one runs).
class BusChips extends StatelessWidget {
  final List<LiveBusModel> buses;
  final LiveBusModel? selected;
  final ValueChanged<LiveBusModel> onSelect;

  const BusChips({
    super.key,
    required this.buses,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 76,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        scrollDirection: Axis.horizontal,
        itemCount: buses.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final bus = buses[index];
          final isSelected = bus.operationId == selected?.operationId;
          final routeColor = LiveBusStyle.routeColor(bus);

          return GestureDetector(
            onTap: () => onSelect(bus),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.darkColor : Colors.white,
                border: Border.all(
                  color: isSelected ? routeColor : AppTheme.borderColor,
                  width: isSelected ? 2 : 1.5,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? routeColor.withOpacity(0.20)
                        : const Color.fromRGBO(23, 37, 58, 0.05),
                    blurRadius: isSelected ? 12 : 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: LiveBusStyle.statusColor(bus),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bus.plateLabel,
                        style: TextStyle(
                          fontFamily: AppTheme.headingFont,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isSelected ? Colors.white : AppTheme.darkColor,
                        ),
                      ),
                      SizedBox(
                        width: 80,
                        child: Text(
                          bus.scheduleName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFont,
                            fontSize: 9.5,
                            color: isSelected
                                ? Colors.white54
                                : AppTheme.mutedColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: routeColor.withOpacity(isSelected ? 0.20 : 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      bus.hasSeatLimit
                          ? (bus.isFull
                              ? 'Full'
                              : '${bus.seatsAvailable} seats')
                          : 'Open seating',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: routeColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
