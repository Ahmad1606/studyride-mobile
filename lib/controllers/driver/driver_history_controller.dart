import 'package:get/get.dart';

import '../../core/services/api_service.dart';
import '../../models/driver_trip_model.dart';
import 'driver_base_controller.dart';

/// The driver's completed trips and the summary (Home, Profile, Trip Logs).
class DriverHistoryController extends DriverBaseController {
  final recentTrips = <DriverTripModel>[].obs;
  final tripSummary = Rxn<DriverTripSummary>();
  final isTripsLoading = false.obs;

  Future<void> loadTrips() async {
    try {
      isTripsLoading.value = true;

      final token = await requireToken();
      if (token == null) return;

      final response = await api.getDriverTrips(token);
      final data = response['data'];

      if (data is Map) {
        final trips = data['Trips'];

        recentTrips.assignAll(
          trips is List
              ? trips
                  .map((item) => DriverTripModel.fromJson(
                        Map<String, dynamic>.from(item),
                      ))
                  .toList()
              : <DriverTripModel>[],
        );

        tripSummary.value = data['Summary'] is Map
            ? DriverTripSummary.fromJson(
                Map<String, dynamic>.from(data['Summary']),
              )
            : null;
      }
    } on ApiException catch (_) {
      // 401 is handled globally; Home and Profile show an empty state.
    } catch (e) {
      // Home and Profile show an empty state.
    } finally {
      isTripsLoading.value = false;
    }
  }
}
