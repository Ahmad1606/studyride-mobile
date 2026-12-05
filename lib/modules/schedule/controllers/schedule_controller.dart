import 'package:get/get.dart';

import '../../../core/services/api_service.dart';
import '../../../core/services/storage_servic.dart';
import '../models/bus_schedule_model.dart';

class ScheduleController extends GetxController {
  final ApiService _apiService = ApiService.instance;
  final StorageService _storageService = StorageService.instance;

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxList<BusScheduleModel> schedules = <BusScheduleModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchSchedules();
  }

  Future<void> fetchSchedules() async {
    if (isLoading.value) return;

    isLoading.value = true;
    errorMessage.value = '';

    try {
      final String? token = await _storageService.getToken();

      if (token == null || token.isEmpty) {
        errorMessage.value = 'Your session has expired. Please log in again.';
        return;
      }

      final Map<String, dynamic> response =
          await _apiService.getBusSchedules(token);

      if (response['data'] is! List) {
        errorMessage.value =
            'Invalid bus schedule data received from the server.';
        return;
      }

      final List<dynamic> data = response['data'] as List<dynamic>;

      schedules.assignAll(
        data.map(
          (item) => BusScheduleModel.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        ),
      );
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } catch (e) {
      errorMessage.value = 'Unable to load bus schedules. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }
}
