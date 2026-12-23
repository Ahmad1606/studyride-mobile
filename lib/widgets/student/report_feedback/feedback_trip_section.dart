import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../../../controllers/student/report_feedback_controller.dart';
import '../../../models/report_feedback_model.dart';
import 'feedback_common.dart';

/// "Which trip?": General first, then the student's recent trips.
class FeedbackTripSection extends StatelessWidget {
  final ReportFeedbackController c;

  const FeedbackTripSection({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final trips = c.trips;
      final selectedId = c.selectedCheckInId.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FeedbackSectionLabel('Which trip?', trailing: 'Optional'),
          SizedBox(
            height: 118,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: trips.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, index) {
                if (index == 0) {
                  return _TripTile(
                    selected: selectedId == null,
                    onTap: () => c.selectTrip(null),
                    child: _GeneralTileContent(selected: selectedId == null),
                  );
                }
                final trip = trips[index - 1];
                final selected = selectedId == trip.checkInID;
                return _TripTile(
                  selected: selected,
                  onTap: () => c.selectTrip(trip.checkInID),
                  child: _TripTileContent(trip: trip, selected: selected),
                );
              },
            ),
          ),
          if (trips.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'No trips yet. Check in to a bus to rate a trip. You can still send general feedback.',
                style: AppTheme.body(11.5, color: AppTheme.mutedColor),
              ),
            ),
        ],
      );
    });
  }
}

class _TripTile extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  const _TripTile({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 170,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color:
              selected ? AppTheme.primaryColor.withOpacity(0.06) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppTheme.primaryColor : AppTheme.borderColor,
            width: 1.5,
          ),
        ),
        child: child,
      ),
    );
  }
}

class _SelectedCheck extends StatelessWidget {
  final bool selected;

  const _SelectedCheck({required this.selected});

  @override
  Widget build(BuildContext context) {
    return selected
        ? const Icon(Icons.check_circle_rounded,
            size: 18, color: AppTheme.primaryColor)
        : const SizedBox(width: 18, height: 18);
  }
}

class _GeneralTileContent extends StatelessWidget {
  final bool selected;

  const _GeneralTileContent({required this.selected});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 15,
                color: AppTheme.primaryColor,
              ),
            ),
            const Spacer(),
            _SelectedCheck(selected: selected),
          ],
        ),
        const Spacer(),
        Text('General', style: AppTheme.heading(13)),
        const SizedBox(height: 2),
        Text(
          'Not about a specific trip',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(11, color: AppTheme.mutedColor),
        ),
      ],
    );
  }
}

class _TripTileContent extends StatelessWidget {
  final FeedbackTripModel trip;
  final bool selected;

  const _TripTileContent({required this.trip, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                trip.shortLabel.isEmpty ? 'Trip' : trip.shortLabel,
                style: AppTheme.heading(10.5, color: AppTheme.primaryColor),
              ),
            ),
            const Spacer(),
            _SelectedCheck(selected: selected),
          ],
        ),
        const Spacer(),
        Text(
          trip.busLabel.isEmpty ? 'Bus' : trip.busLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.heading(13),
        ),
        const SizedBox(height: 2),
        Text(
          trip.scheduleName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(11.5),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                trip.whenLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(10.5, color: AppTheme.mutedColor),
              ),
            ),
            if (trip.hasRated) ...[
              const Icon(Icons.star_rounded,
                  size: 12, color: AppTheme.warningColor),
              const SizedBox(width: 2),
              Text(
                'Rated',
                style: AppTheme.body(
                  10,
                  weight: FontWeight.w700,
                  color: AppTheme.successColor,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
