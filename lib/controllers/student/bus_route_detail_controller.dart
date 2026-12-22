import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/api_service.dart';
import '../../models/bus_route_model.dart';

/// One route (stop list) with its timetable.
///
/// Opened from the Bus Routes list (the line is passed in, shown at once)
/// or from Live Tracking (only the schedule ID is known, so it loads).
/// GET /api/bus-routes/{scheduleId} returns the route that schedule is on.
class BusRouteDetailController extends GetxController {
  BusRouteDetailController({
    required this.scheduleId,
    BusLineModel? initialLine,
  }) : line = Rxn<BusLineModel>(initialLine);

  final int scheduleId;
  final Rxn<BusLineModel> line;
  final isLoading = false.obs;
  final errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();

    // From the list we already have everything; only load when needed.
    if (line.value == null) fetchDetail();
  }

  Future<void> fetchDetail() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null || token.isEmpty) {
        errorMessage.value = 'Session expired. Please log in again.';
        return;
      }

      final response = await ApiService.instance.getBusRouteDetail(
        token,
        scheduleId,
      );

      line.value = BusLineModel.fromJson(
        Map<String, dynamic>.from(response['data'] as Map),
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
