import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/api_service.dart';
import '../models/bus_route_model.dart';

/// Bus Routes list: one item per distinct stop list (grouped by the API).
class BusRouteController extends GetxController {
  final lines = <BusLineModel>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchBusRoutes();
  }

  Future<void> fetchBusRoutes() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      // Same key that StorageService saves the token under.
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null || token.isEmpty) {
        errorMessage.value = 'Session expired. Please log in again.';
        return;
      }

      final response = await ApiService.instance.getBusRoutes(token);
      final list = response['data'] is List ? response['data'] as List : [];

      lines.assignAll(
        list
            .whereType<Map>()
            .map((item) =>
                BusLineModel.fromJson(Map<String, dynamic>.from(item)))
            .toList(),
      );
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value = 'Unable to connect to the server.';
    } finally {
      isLoading.value = false;
    }
  }
}
