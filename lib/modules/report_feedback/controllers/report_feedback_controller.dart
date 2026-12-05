import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/api_service.dart';
import '../../../core/services/storage_servic.dart';
import '../models/report_feedback_model.dart';

class ReportFeedbackController extends GetxController {
  static const int maxLength = 255;

  final trips = <FeedbackTripModel>[].obs;
  final history = <ReportFeedbackModel>[].obs;

  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;

  /// false = Give Feedback, true = Report Issue
  final isReport = false.obs;

  /// null = "General" (not about a trip)
  final selectedCheckInId = RxnInt();

  final rating = 0.obs;
  final category = ''.obs;
  final descriptionLength = 0.obs;

  final descriptionController = TextEditingController();

  bool _initialSelectionDone = false;

  @override
  void onInit() {
    super.onInit();
    descriptionController.addListener(() {
      descriptionLength.value = descriptionController.text.length;
    });
    loadAll();
  }

  @override
  void onClose() {
    descriptionController.dispose();
    super.onClose();
  }

  FeedbackTripModel? get selectedTrip {
    final id = selectedCheckInId.value;
    if (id == null) return null;
    for (final trip in trips) {
      if (trip.checkInID == id) return trip;
    }
    return null;
  }

  /// Stars only show for feedback on a trip that hasn't been rated yet.
  bool get canRate {
    final trip = selectedTrip;
    return !isReport.value && trip != null && !trip.hasRated;
  }

  Future<void> loadAll({bool silent = false}) async {
    if (!silent) isLoading.value = true;
    errorMessage.value = '';

    try {
      final token = await StorageService.instance.getToken() ?? '';
      if (token.isEmpty) {
        errorMessage.value = 'Your session has expired. Please sign in again.';
        return;
      }

      final tripData = await ApiService.instance.getFeedbackTrips(token);
      final historyData = await ApiService.instance.getReportFeedback(token);

      trips.assignAll(
        tripData
            .whereType<Map<String, dynamic>>()
            .map(FeedbackTripModel.fromJson),
      );
      history.assignAll(
        historyData
            .whereType<Map<String, dynamic>>()
            .map(ReportFeedbackModel.fromJson),
      );

      // Selected trip disappeared from the list.
      if (selectedCheckInId.value != null && selectedTrip == null) {
        selectedCheckInId.value = null;
      }

      // First load: preselect the latest trip if it was today.
      if (!_initialSelectionDone) {
        _initialSelectionDone = true;
        if (trips.isNotEmpty && isTodayDate(trips.first.tripDate)) {
          selectedCheckInId.value = trips.first.checkInID;
        }
      }
    } catch (e) {
      errorMessage.value = _errorText(e);
    } finally {
      isLoading.value = false;
    }
  }

  void setMode(bool report) {
    if (isReport.value == report) return;
    isReport.value = report;
    rating.value = 0;
    category.value = '';
  }

  void selectTrip(int? checkInId) {
    selectedCheckInId.value = checkInId;
    rating.value = 0;
  }

  void setRating(int value) => rating.value = value;

  void setCategory(String value) =>
      category.value = category.value == value ? '' : value;

  Future<void> submit() async {
    if (isSubmitting.value) return;

    final description = descriptionController.text.trim();
    final trip = selectedTrip;

    if (isReport.value && category.value.isEmpty) {
      _showMessage('Choose an issue type', 'Select what your report is about.',
          success: false);
      return;
    }

    if (description.length < 5) {
      _showMessage('Add a few more words',
          'Please describe it in at least 5 characters.',
          success: false);
      return;
    }

    final payload = <String, dynamic>{
      'ReportFeedbackType':
          isReport.value ? category.value : ReportFeedbackTypes.feedback,
      'Description': description,
      if (trip != null) 'CheckInID': trip.checkInID,
      if (canRate && rating.value > 0) 'Rating': rating.value,
    };

    isSubmitting.value = true;

    try {
      final token = await StorageService.instance.getToken() ?? '';
      if (token.isEmpty) {
        _showMessage('Session expired', 'Please sign in again.',
            success: false);
        return;
      }

      await ApiService.instance.submitReportFeedback(token, payload);

      final wasReport = isReport.value;
      _resetForm();

      _showMessage(
        wasReport ? 'Report submitted' : 'Feedback sent',
        'Thank you! Your submission has been sent.',
      );

      await loadAll(silent: true);
    } catch (e) {
      _showMessage('Could not submit', _errorText(e), success: false);
    } finally {
      isSubmitting.value = false;
    }
  }

  void _resetForm() {
    descriptionController.clear();
    rating.value = 0;
    category.value = '';
  }

  String _errorText(Object e) {
    if (e is ApiException) return e.message;
    return 'Unable to connect to the server. Please try again.';
  }

  void _showMessage(String title, String message, {bool success = true}) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor:
          success ? const Color(0xFF059669) : const Color(0xFFDC2626),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 16,
      duration: const Duration(seconds: 3),
    );
  }
}
