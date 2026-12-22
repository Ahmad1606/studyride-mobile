import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';

class ApiService {
  ApiService._();

  static final ApiService instance = ApiService._();

  /// Called when a request sent with a token gets 401
  /// (token revoked: account deactivated by the admin, or expired).
  /// Set by AuthController.onInit.
  void Function()? onUnauthorized;

  // ============================================================
  // SHARED HELPERS
  // ============================================================

  Map<String, String> _headers({String? token, bool json = false}) {
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Decodes the response, returns the body on 2xx, otherwise throws
  /// ApiException with the first Laravel validation error.
  /// sessionCheck = false for login, register and logout (no session to end).
  Map<String, dynamic> _handle(
    http.Response response,
    String fallbackMessage, {
    bool sessionCheck = true,
  }) {
    final bool sessionEnded = sessionCheck && response.statusCode == 401;

    if (sessionEnded) {
      onUnauthorized?.call();
    }

    Map<String, dynamic> data;

    try {
      final decoded = jsonDecode(response.body);
      data = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      throw ApiException(
        message: sessionEnded
            ? 'Your session has ended. Please sign in again.'
            : 'Invalid response received from the server.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    String message = data['message']?.toString() ?? fallbackMessage;

    if (data['errors'] is Map<String, dynamic>) {
      final errors = data['errors'] as Map<String, dynamic>;

      if (errors.isNotEmpty) {
        final firstError = errors.values.first;

        if (firstError is List && firstError.isNotEmpty) {
          message = firstError.first.toString();
        }
      }
    }

    // Rate limit (60 requests per minute per user).
    if (response.statusCode == 429) {
      message = 'Too many requests. Please wait a moment and try again.';
    }

    if (sessionEnded) {
      message = 'Your session has ended. Please sign in again.';
    }

    throw ApiException(
      message: message,
      statusCode: response.statusCode,
    );
  }

  // ============================================================
  // AUTH & PROFILE
  // ============================================================

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    String? role,
  }) async {
    final response = await http.post(
      Uri.parse(ApiConstants.login),
      headers: _headers(json: true),
      body: jsonEncode({
        'UserEmail': email,
        'Password': password,
        // The login tab; the server refuses a wrong role.
        if (role != null) 'Role': role,
      }),
    );

    // 401 here means a wrong password, not an ended session.
    return _handle(response, 'Something went wrong.', sessionCheck: false);
  }

  Future<Map<String, dynamic>> getUser(String token) async {
    final response = await http.get(
      Uri.parse(ApiConstants.user),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to retrieve user.');
  }

  Future<Map<String, dynamic>> logout(String token) async {
    final response = await http.post(
      Uri.parse(ApiConstants.logout),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to logout.', sessionCheck: false);
  }

  Future<Map<String, dynamic>> updateProfile({
    required String token,
    required String userName,
    required String userContact,
  }) async {
    final response = await http.put(
      Uri.parse(ApiConstants.profile),
      headers: _headers(token: token, json: true),
      body: jsonEncode({
        'UserName': userName,
        'UserContact': userContact,
      }),
    );

    return _handle(response, 'Unable to update profile.');
  }

  Future<Map<String, dynamic>> changePassword({
    required String token,
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final response = await http.put(
      Uri.parse(ApiConstants.changePassword),
      headers: _headers(token: token, json: true),
      body: jsonEncode({
        'CurrentPassword': currentPassword,
        'NewPassword': newPassword,
        'ConfirmPassword': confirmPassword,
      }),
    );

    return _handle(response, 'Unable to change password.');
  }

  /// First-time setup. Drivers also send their new password.
  Future<Map<String, dynamic>> setupProfile({
    required String token,
    required String userName,
    required String userContact,
    String? newPassword,
    String? confirmPassword,
  }) async {
    final response = await http.put(
      Uri.parse(ApiConstants.profileSetup),
      headers: _headers(token: token, json: true),
      body: jsonEncode({
        'UserName': userName,
        'UserContact': userContact,
        if (newPassword != null) 'NewPassword': newPassword,
        if (confirmPassword != null) 'ConfirmPassword': confirmPassword,
      }),
    );

    return _handle(response, 'Unable to save your account setup.');
  }

  /// Student Google sign-in: Laravel verifies the ID token with Google,
  /// checks the student email domain and creates the account if needed.
  Future<Map<String, dynamic>> googleLogin({
    required String idToken,
  }) async {
    final response = await http.post(
      Uri.parse(ApiConstants.googleLogin),
      headers: _headers(json: true),
      body: jsonEncode({
        'IdToken': idToken,
      }),
    );

    return _handle(response, 'Google sign-in failed.', sessionCheck: false);
  }

  // ============================================================
  // STUDENT: SCHEDULES, ROUTES, LIVE TRACKING, CHECK-IN
  // ============================================================

  Future<Map<String, dynamic>> getBusSchedules(String token) async {
    final response = await http.get(
      Uri.parse(ApiConstants.busSchedules),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to retrieve bus schedules.');
  }

  Future<Map<String, dynamic>> getBusRoutes(String token) async {
    final response = await http.get(
      Uri.parse(ApiConstants.busRoutes),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to retrieve bus routes.');
  }

  Future<Map<String, dynamic>> getBusRouteDetail(
    String token,
    int scheduleId,
  ) async {
    final response = await http.get(
      Uri.parse('${ApiConstants.busRoutes}/$scheduleId'),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to retrieve route details.');
  }

  Future<Map<String, dynamic>> getAnnouncements(String token) async {
    final response = await http.get(
      Uri.parse(ApiConstants.announcements),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to retrieve announcements.');
  }

  Future<Map<String, dynamic>> getLiveBuses(String token) async {
    final response = await http.get(
      Uri.parse(ApiConstants.liveBuses),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to retrieve live buses.');
  }

  Future<Map<String, dynamic>> checkIn(
    String token,
    int operationId, {
    double? latitude,
    double? longitude,
  }) async {
    final response = await http.post(
      Uri.parse(ApiConstants.checkIns),
      headers: _headers(token: token, json: true),
      body: jsonEncode({
        'OperationID': operationId,
        // Only sent when the server's check-in radius is on.
        if (latitude != null) 'Latitude': latitude,
        if (longitude != null) 'Longitude': longitude,
      }),
    );

    return _handle(response, 'Unable to check in.');
  }

  Future<Map<String, dynamic>> checkOut(String token, int checkInId) async {
    final response = await http.post(
      Uri.parse('${ApiConstants.checkIns}/$checkInId/check-out'),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to check out.');
  }

  // ============================================================
  // BUS DRIVER
  // ============================================================

  Future<Map<String, dynamic>> getDriverSchedules(String token) async {
    final response = await http.get(
      Uri.parse(ApiConstants.driverSchedules),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to retrieve your schedules.');
  }

  /// GET /api/driver/schedules/{scheduleId} (any schedule, assigned or covering).
  Future<Map<String, dynamic>> getDriverScheduleDetail(
    String token,
    int scheduleId,
  ) async {
    final response = await http.get(
      Uri.parse('${ApiConstants.driverSchedules}/$scheduleId'),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to retrieve schedule details.');
  }

  /// GET /api/driver/today: every Active schedule running today.
  Future<Map<String, dynamic>> getDriverToday(String token) async {
    final response = await http.get(
      Uri.parse(ApiConstants.driverToday),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to retrieve today\'s trips.');
  }

  /// GET /api/driver/buses/available?ScheduleID=
  Future<Map<String, dynamic>> getAvailableBuses(
    String token,
    int scheduleId,
  ) async {
    final response = await http.get(
      Uri.parse('${ApiConstants.driverAvailableBuses}?ScheduleID=$scheduleId'),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to retrieve the available buses.');
  }

  Future<Map<String, dynamic>> getCurrentOperation(String token) async {
    final response = await http.get(
      Uri.parse('${ApiConstants.driverOperations}/current'),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to retrieve your current trip.');
  }

  Future<Map<String, dynamic>> startOperation({
    required String token,
    required int scheduleId,
    required int busId,
    double? latitude,
    double? longitude,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConstants.driverOperations}/start'),
      headers: _headers(token: token, json: true),
      body: jsonEncode({
        'ScheduleID': scheduleId,
        'BusID': busId,
        // Phone position for the start radius (null = not checked).
        if (latitude != null) 'Latitude': latitude,
        if (longitude != null) 'Longitude': longitude,
      }),
    );

    return _handle(response, 'Unable to start the trip.');
  }

  Future<Map<String, dynamic>> nextOperationStop({
    required String token,
    required int operationId,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConstants.driverOperations}/$operationId/next-stop'),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to move to the next stop.');
  }

  Future<Map<String, dynamic>> completeOperation({
    required String token,
    required int operationId,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConstants.driverOperations}/$operationId/complete'),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to complete the trip.');
  }

  Future<Map<String, dynamic>> updateOperationLocation({
    required String token,
    required int operationId,
    required double latitude,
    required double longitude,
    double? heading,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConstants.driverOperations}/$operationId/location'),
      headers: _headers(token: token, json: true),
      body: jsonEncode({
        'Latitude': latitude,
        'Longitude': longitude,
        'Heading': heading,
      }),
    );

    return _handle(response, 'Unable to update the bus location.');
  }

  Future<Map<String, dynamic>> getDriverTrips(String token) async {
    final response = await http.get(
      Uri.parse('${ApiConstants.baseUrl}/api/driver/trips'),
      headers: _headers(token: token),
    );

    return _handle(response, 'Unable to retrieve your trip history.');
  }

  // ============================================================
  // STUDENT REPORT & FEEDBACK
  // ============================================================

  Future<List<dynamic>> getReportFeedback(String token) async {
    final response = await http.get(
      Uri.parse(ApiConstants.reportFeedback),
      headers: _headers(token: token),
    );

    final data = _handle(response, 'Unable to retrieve your submissions.');

    return (data['data'] as List<dynamic>?) ?? <dynamic>[];
  }

  Future<List<dynamic>> getFeedbackTrips(String token) async {
    final response = await http.get(
      Uri.parse(ApiConstants.reportFeedbackTrips),
      headers: _headers(token: token),
    );

    final data = _handle(response, 'Unable to retrieve your trips.');

    return (data['data'] as List<dynamic>?) ?? <dynamic>[];
  }

  Future<Map<String, dynamic>> submitReportFeedback(
    String token,
    Map<String, dynamic> payload,
  ) async {
    final response = await http.post(
      Uri.parse(ApiConstants.reportFeedback),
      headers: _headers(token: token, json: true),
      body: jsonEncode(payload),
    );

    return _handle(response, 'Unable to submit. Please try again.');
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException({
    required this.message,
    required this.statusCode,
  });

  @override
  String toString() {
    return message;
  }
}
