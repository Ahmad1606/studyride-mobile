import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../common/auth_controller.dart';
import 'driver_history_controller.dart';
import 'driver_location_controller.dart';
import 'driver_schedule_controller.dart';
import 'driver_trip_controller.dart';

/// Shared by the four driver controllers: API access, the sign-in token,
/// and a way to reach each other.
///
/// All four are registered together by the /driver-home route binding,
/// so each one finds the others only when it needs them.
abstract class DriverBaseController extends GetxController {
  @protected
  final ApiService api = ApiService.instance;

  @protected
  final StorageService storage = StorageService.instance;

  @protected
  DriverScheduleController get scheduleController =>
      Get.find<DriverScheduleController>();

  @protected
  DriverTripController get tripController => Get.find<DriverTripController>();

  @protected
  DriverLocationController get locationController =>
      Get.find<DriverLocationController>();

  @protected
  DriverHistoryController get historyController =>
      Get.find<DriverHistoryController>();

  /// The saved token, or null after sending the driver back to sign in.
  @protected
  Future<String?> requireToken() async {
    final token = await storage.getToken();

    if (token == null || token.isEmpty) {
      await Get.find<AuthController>().handleSessionEnded();
      return null;
    }

    return token;
  }
}
