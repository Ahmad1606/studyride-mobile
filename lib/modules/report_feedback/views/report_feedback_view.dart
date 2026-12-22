import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/themes/app_theme.dart';
import '../controllers/report_feedback_controller.dart';
import '../models/report_feedback_model.dart';

class ReportFeedbackView extends StatefulWidget {
  const ReportFeedbackView({super.key});

  @override
  State<ReportFeedbackView> createState() => _ReportFeedbackViewState();
}

class _ReportFeedbackViewState extends State<ReportFeedbackView> {
  late final ReportFeedbackController c;

  static const Color _navy = Color(0xFF17253A);
  static const Color _navy2 = Color(0xFF1E3A56);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _faint = Color(0xFFC4CBD6);
  static const Color _amber = Color(0xFFF59E0B);
  static const Color _red = Color(0xFFDC2626);
  static const Color _green = Color(0xFF059669);

  static const Map<String, IconData> _categoryIcons = {
    'Bus Delay': Icons.schedule_rounded,
    'Driver Behaviour': Icons.person_outline_rounded,
    'Bus Condition': Icons.directions_bus_outlined,
    'Overcrowding': Icons.groups_outlined,
    'App Issue': Icons.phone_android_rounded,
    'Other': Icons.more_horiz_rounded,
  };

  @override
  void initState() {
    super.initState();
    c = Get.put(ReportFeedbackController());
  }

  @override
  void dispose() {
    Get.delete<ReportFeedbackController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Column(
          children: [
            _header(),
            Expanded(
              child: Obx(() {
                if (c.isLoading.value && c.trips.isEmpty && c.history.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.primaryColor,
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppTheme.primaryColor,
                  onRefresh: () => c.loadAll(silent: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                    children: [
                      if (c.errorMessage.value.isNotEmpty) ...[
                        _errorCard(c.errorMessage.value),
                        const SizedBox(height: 16),
                      ],
                      _modeToggle(),
                      const SizedBox(height: 20),
                      if (c.isReport.value) ...[
                        _categorySection(),
                        const SizedBox(height: 20),
                      ],
                      _tripSection(),
                      const SizedBox(height: 20),
                      if (c.canRate) ...[
                        _ratingCard(),
                        const SizedBox(height: 16),
                      ] else if (!c.isReport.value &&
                          c.selectedTrip != null &&
                          c.selectedTrip!.hasRated) ...[
                        _ratedNote(),
                        const SizedBox(height: 16),
                      ],
                      _descriptionCard(),
                      const SizedBox(height: 20),
                      _submitButton(),
                      const SizedBox(height: 28),
                      _historySection(),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- header

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 16,
        20,
        20,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_navy, _navy2],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Report & Feedback',
                  style: TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Help us improve your rides',
                  style: TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 11.5,
                    color: Colors.white.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.rate_review_outlined,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- shared

  Widget _card({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(16),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionLabel(String title, {String? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: AppTheme.headingFont,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkColor,
            ),
          ),
          const Spacer(),
          if (trailing != null)
            Text(
              trailing,
              style: const TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppTheme.mutedColor,
              ),
            ),
        ],
      ),
    );
  }

  Widget _errorCard(String message) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: _red, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                  fontFamily: AppTheme.bodyFont, fontSize: 12.5, color: _red),
            ),
          ),
          TextButton(
            onPressed: () => c.loadAll(),
            child: const Text(
              'Retry',
              style: TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: _red,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- mode

  Widget _modeToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EEF3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _modeTab(
            'Give Feedback',
            Icons.star_outline_rounded,
            !c.isReport.value,
            () => c.setMode(false),
          ),
          _modeTab(
            'Report Issue',
            Icons.flag_outlined,
            c.isReport.value,
            () => c.setMode(true),
          ),
        ],
      ),
    );
  }

  Widget _modeTab(
    String label,
    IconData icon,
    bool selected,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: _navy.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? AppTheme.primaryColor : AppTheme.mutedColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppTheme.darkColor : AppTheme.mutedColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- category

  Widget _categorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('What is the issue?'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ReportFeedbackTypes.reportCategories.map((type) {
            final selected = c.category.value == type;
            return GestureDetector(
              onTap: () => c.setCategory(type),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? AppTheme.primaryColor : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? AppTheme.primaryColor : _border,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _categoryIcons[type] ?? Icons.label_outline,
                      size: 16,
                      color: selected ? Colors.white : AppTheme.textColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      type,
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 12.5,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? Colors.white : AppTheme.textColor,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- trips

  Widget _tripSection() {
    final trips = c.trips;
    final selectedId = c.selectedCheckInId.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Which trip?', trailing: 'Optional'),
        SizedBox(
          height: 118,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: trips.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              if (index == 0) {
                return _tripTile(
                  selected: selectedId == null,
                  onTap: () => c.selectTrip(null),
                  child: _generalTileContent(selectedId == null),
                );
              }
              final trip = trips[index - 1];
              final selected = selectedId == trip.checkInID;
              return _tripTile(
                selected: selected,
                onTap: () => c.selectTrip(trip.checkInID),
                child: _tripTileContent(trip, selected),
              );
            },
          ),
        ),
        if (trips.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
              'No trips yet. Check in to a bus to rate a trip. You can still send general feedback.',
              style: TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 11.5,
                color: AppTheme.mutedColor,
              ),
            ),
          ),
      ],
    );
  }

  Widget _tripTile({
    required bool selected,
    required VoidCallback onTap,
    required Widget child,
  }) {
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
            color: selected ? AppTheme.primaryColor : _border,
            width: 1.5,
          ),
        ),
        child: child,
      ),
    );
  }

  Widget _selectedCheck(bool selected) {
    return selected
        ? const Icon(Icons.check_circle_rounded,
            size: 18, color: AppTheme.primaryColor)
        : const SizedBox(width: 18, height: 18);
  }

  Widget _generalTileContent(bool selected) {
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
            _selectedCheck(selected),
          ],
        ),
        const Spacer(),
        const Text(
          'General',
          style: TextStyle(
            fontFamily: AppTheme.headingFont,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.darkColor,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Not about a specific trip',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: AppTheme.bodyFont,
            fontSize: 11,
            color: AppTheme.mutedColor,
          ),
        ),
      ],
    );
  }

  Widget _tripTileContent(FeedbackTripModel trip, bool selected) {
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
                style: const TextStyle(
                  fontFamily: AppTheme.headingFont,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
            const Spacer(),
            _selectedCheck(selected),
          ],
        ),
        const Spacer(),
        Text(
          trip.busLabel.isEmpty ? 'Bus' : trip.busLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: AppTheme.headingFont,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.darkColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          trip.scheduleName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: AppTheme.bodyFont,
            fontSize: 11.5,
            color: AppTheme.textColor,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                trip.whenLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 10.5,
                  color: AppTheme.mutedColor,
                ),
              ),
            ),
            if (trip.hasRated) ...[
              const Icon(Icons.star_rounded, size: 12, color: _amber),
              const SizedBox(width: 2),
              const Text(
                'Rated',
                style: TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: _green,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- rating

  String _ratingLabel(int value) {
    switch (value) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very good';
      case 5:
        return 'Excellent';
      default:
        return 'Tap a star to rate';
    }
  }

  Widget _ratingCard() {
    final trip = c.selectedTrip!;
    final value = c.rating.value;

    return _card(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      child: Column(
        children: [
          const Text(
            'Rate this trip',
            style: TextStyle(
              fontFamily: AppTheme.headingFont,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            trip.busPlateNo.isEmpty
                ? 'How was your ride?'
                : 'How was your ride on ${trip.busPlateNo} · ${trip.shortLabel}?',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 12,
              color: AppTheme.mutedColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final filled = i < value;
              return GestureDetector(
                onTap: () => c.setRating(i + 1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    filled ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 38,
                    color: filled ? _amber : _faint,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Text(
            _ratingLabel(value),
            style: TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: value > 0 ? const Color(0xFFD97706) : AppTheme.mutedColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ratedNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFDCFDF5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_outline_rounded,
              color: _green, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "You've already rated this trip. You can still send a comment.",
              style: TextStyle(
                  fontFamily: AppTheme.bodyFont, fontSize: 12.5, color: _green),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- description

  Widget _descriptionCard() {
    final report = c.isReport.value;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            report ? 'Describe the issue' : 'Your feedback',
            style: const TextStyle(
              fontFamily: AppTheme.headingFont,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkColor,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: c.descriptionController,
            minLines: 4,
            maxLines: 6,
            maxLength: ReportFeedbackController.maxLength,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 14,
                color: AppTheme.darkColor),
            decoration: InputDecoration(
              hintText: report
                  ? 'What happened? Include the stop or time if you can.'
                  : 'Tell us what went well or what we can improve…',
              hintStyle: const TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 13,
                color: AppTheme.mutedColor,
              ),
              counterText: '',
              filled: true,
              fillColor: AppTheme.backgroundColor,
              contentPadding: const EdgeInsets.all(14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: _border, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    const BorderSide(color: AppTheme.primaryColor, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${c.descriptionLength.value}/${ReportFeedbackController.maxLength}',
              style: const TextStyle(
                fontFamily: AppTheme.bodyFont,
                fontSize: 10.5,
                color: AppTheme.mutedColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- submit

  Widget _submitButton() {
    final submitting = c.isSubmitting.value;
    final label = c.isReport.value ? 'Submit Report' : 'Send Feedback';

    return GestureDetector(
      onTap: submitting
          ? null
          : () {
              FocusScope.of(context).unfocus();
              c.submit();
            },
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: submitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.send_rounded,
                        color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- history

  Widget _historySection() {
    final items = c.history;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('My Submissions',
            trailing: items.isEmpty ? null : '${items.length}'),
        if (items.isEmpty)
          _card(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.inbox_outlined,
                    size: 30,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'No submissions yet',
                  style: TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkColor,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Your reports and feedback will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 12,
                    color: AppTheme.mutedColor,
                  ),
                ),
              ],
            ),
          )
        else
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _historyCard(item),
            ),
          ),
      ],
    );
  }

  Widget _historyCard(ReportFeedbackModel item) {
    final isFeedback = item.isFeedback;
    final accent = isFeedback ? _amber : _red;
    final icon = isFeedback
        ? Icons.star_rounded
        : (_categoryIcons[item.type] ?? Icons.flag_outlined);

    return _card(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.type,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTheme.headingFont,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      item.whenLabel,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFont,
                        fontSize: 10.5,
                        color: AppTheme.mutedColor,
                      ),
                    ),
                  ],
                ),
                if (item.rating != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: List.generate(
                      5,
                      (i) => Icon(
                        i < item.rating!
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 15,
                        color: i < item.rating! ? _amber : _faint,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  item.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppTheme.textColor,
                  ),
                ),
                if (item.hasTrip && item.tripLabel.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.directions_bus_outlined,
                          size: 13, color: AppTheme.mutedColor),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          item.tripLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTheme.bodyFont,
                            fontSize: 11,
                            color: AppTheme.mutedColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
