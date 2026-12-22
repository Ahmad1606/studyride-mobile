import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/themes/app_theme.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../../models/report_feedback_model.dart';
import '../../views/student/report_feedback_view.dart';

/// Bottom sheet shown right after a student checks out of a bus.
class TripFeedbackSheet extends StatefulWidget {
  final int checkInId;
  final String? busLabel;

  const TripFeedbackSheet({
    super.key,
    required this.checkInId,
    this.busLabel,
  });

  static Future<void> show({required int checkInId, String? busLabel}) {
    return Get.bottomSheet(
      TripFeedbackSheet(checkInId: checkInId, busLabel: busLabel),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  State<TripFeedbackSheet> createState() => _TripFeedbackSheetState();
}

class _TripFeedbackSheetState extends State<TripFeedbackSheet> {
  static const Color _amber = Color(0xFFF59E0B);
  static const Color _faint = Color(0xFFC4CBD6);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _green = Color(0xFF059669);

  static const List<String> _goodTags = [
    'On time',
    'Friendly driver',
    'Safe driving',
    'Clean bus',
    'Comfortable',
  ];

  static const List<String> _badTags = [
    'Late',
    'Unfriendly driver',
    'Unsafe driving',
    'Dirty bus',
    'Overcrowded',
  ];

  final TextEditingController _commentController = TextEditingController();
  final Set<String> _tags = {};

  int _rating = 0;
  bool _submitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  List<String> get _tagOptions => _rating >= 4 ? _goodTags : _badTags;

  String _label(int value) {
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

  void _setRating(int value) {
    setState(() {
      final wasGood = _rating >= 4;
      _rating = value;
      // Tag list changes between good and bad, so clear old picks.
      if (wasGood != (value >= 4)) _tags.clear();
    });
  }

  String _description() {
    final comment = _commentController.text.trim();
    final parts = <String>[];

    if (_tags.isNotEmpty) parts.add(_tags.join(', '));
    if (comment.isNotEmpty) parts.add(comment);

    var text = parts.isEmpty
        ? '${_label(_rating)} ride ($_rating/5)'
        : parts.join(' - ');

    if (text.length > 255) text = text.substring(0, 255);
    return text;
  }

  Future<void> _submit() async {
    if (_rating == 0 || _submitting) return;

    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

    try {
      final token = await StorageService.instance.getToken() ?? '';

      await ApiService.instance.submitReportFeedback(token, {
        'ReportFeedbackType': ReportFeedbackTypes.feedback,
        'Description': _description(),
        'Rating': _rating,
        'CheckInID': widget.checkInId,
      });

      _close();
      _snack('Thanks for your feedback!', 'Your rating has been sent.',
          success: true);
    } catch (e) {
      final message = e is ApiException
          ? e.message
          : 'Unable to connect to the server. Please try again.';

      // Already rated this trip: nothing more to do here.
      if (e is ApiException && e.statusCode == 409) {
        _close();
        _snack('Already rated', message, success: false);
        return;
      }

      if (mounted) setState(() => _submitting = false);
      _snack('Could not send', message, success: false);
    }
  }

  /// Navigator.pop, not Get.back: Get.back closes the open
  /// check-out snackbar instead of the sheet.
  void _close() {
    if (mounted) Navigator.of(context).pop();
  }

  void _openReport() {
    _close();
    Get.to(() => const ReportFeedbackView());
  }

  void _snack(String title, String message, {required bool success}) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: success ? _green : const Color(0xFFDC2626),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 16,
      duration: const Duration(seconds: 3),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFDF5),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: _green,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "You've checked out",
                  style: TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _green,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'How was your ride?',
                  style: TextStyle(
                    fontFamily: AppTheme.headingFont,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkColor,
                  ),
                ),
                if (widget.busLabel != null && widget.busLabel!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    widget.busLabel!,
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 12,
                      color: AppTheme.mutedColor,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) {
                    final filled = i < _rating;
                    return GestureDetector(
                      onTap: _submitting ? null : () => _setRating(i + 1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          filled
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 42,
                          color: filled ? _amber : _faint,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 6),
                Text(
                  _label(_rating),
                  style: TextStyle(
                    fontFamily: AppTheme.bodyFont,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _rating > 0
                        ? const Color(0xFFD97706)
                        : AppTheme.mutedColor,
                  ),
                ),
                if (_rating > 0) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: _tagOptions.map(_tagChip).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _commentController,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: 180,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 13.5,
                      color: AppTheme.darkColor,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Add a comment (optional)',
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
                        borderSide:
                            const BorderSide(color: _border, width: 1.5),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppTheme.primaryColor,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                _submitButton(),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: _submitting ? null : _close,
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          fontFamily: AppTheme.bodyFont,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.mutedColor,
                        ),
                      ),
                    ),
                    const Text(
                      '·',
                      style: TextStyle(
                          fontFamily: AppTheme.bodyFont, color: _faint),
                    ),
                    TextButton(
                      onPressed: _submitting ? null : _openReport,
                      child: const Text(
                        'Report an issue',
                        style: TextStyle(
                          fontFamily: AppTheme.bodyFont,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tagChip(String tag) {
    final selected = _tags.contains(tag);

    return GestureDetector(
      onTap: _submitting
          ? null
          : () => setState(() {
                selected ? _tags.remove(tag) : _tags.add(tag);
              }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.primaryColor : _border,
            width: 1.5,
          ),
        ),
        child: Text(
          tag,
          style: TextStyle(
            fontFamily: AppTheme.bodyFont,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? Colors.white : AppTheme.textColor,
          ),
        ),
      ),
    );
  }

  Widget _submitButton() {
    final enabled = _rating > 0 && !_submitting;

    return GestureDetector(
      onTap: enabled ? _submit : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: _rating > 0 ? 1 : 0.45,
        child: Container(
          height: 52,
          width: double.infinity,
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
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Submit Rating',
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
