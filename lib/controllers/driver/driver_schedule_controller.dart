import 'package:get/get.dart';

import '../../core/services/api_service.dart';
import '../../core/utils/app_feedback.dart';
import '../../models/driver_schedule_model.dart';
import 'driver_base_controller.dart';

/// The driver's schedules: assigned ones (the plan), every Active one
/// today (can be covered), and the one selected on the driver screens.
class DriverScheduleController extends DriverBaseController {
  /// Schedules assigned to this driver (the plan).
  final schedules = <DriverScheduleModel>[].obs;

  /// Every Active schedule running today, assigned or not.
  final todaySchedules = <DriverScheduleModel>[].obs;

  /// In Service buses not on a trip right now.
  final freeBuses = 0.obs;

  /// Start radius from GET /api/driver/today (Enabled false = demo).
  /// Defaults to on until the server says otherwise.
  final startRadiusEnabled = true.obs;
  final startRadiusMeters = 200.obs;

  /// The depot every trip starts from (from GET /api/driver/today).
  /// Null = no depot set, the first stop is used instead.
  final depotName = RxnString();
  double? depotLatitude;
  double? depotLongitude;
  final isTodayLoading = false.obs;

  /// The schedule shown on Home / Assignment / Bus / Route / Operation.
  /// Includes the ordered stops once the detail has loaded.
  final selected = Rxn<DriverScheduleModel>();

  final isLoading = false.obs;
  final isDetailLoading = false.obs;
  final errorMessage = RxnString();

  bool get hasSchedules => schedules.isNotEmpty || todaySchedules.isNotEmpty;

  List<DriverStopModel> get stops => selected.value?.stops ?? const [];

  /// GET /api/driver/today: every Active schedule today, assigned or not.
  Future<void> loadToday() async {
    try {
      isTodayLoading.value = true;

      final token = await requireToken();
      if (token == null) return;

      final response = await api.getDriverToday(token);
      final data = response['data'];

      if (data is Map) {
        final value = data['FreeBuses'];
        freeBuses.value = value is int ? value : int.tryParse('$value') ?? 0;

        final radius = data['StartRadius'];
        if (radius is Map) {
          startRadiusEnabled.value = radius['Enabled'] == true;
          startRadiusMeters.value =
              int.tryParse('${radius['Meters']}') ?? startRadiusMeters.value;

          final depot = radius['Depot'];
          if (depot is Map) {
            depotLatitude = double.tryParse('${depot['Latitude']}');
            depotLongitude = double.tryParse('${depot['Longitude']}');
            depotName.value = depot['Name']?.toString() ?? 'the depot';
          } else {
            depotLatitude = null;
            depotLongitude = null;
            depotName.value = null;
          }
        }

        final list = data['Schedules'];

        todaySchedules.assignAll(
          list is List
              ? list
                  .map((item) => DriverScheduleModel.fromJson(
                        Map<String, dynamic>.from(item),
                      ))
                  .toList()
              : <DriverScheduleModel>[],
        );
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401) return;
    } catch (e) {
      // The Assignment tab shows an empty list.
    } finally {
      isTodayLoading.value = false;
    }
  }

  Future<void> loadSchedules() async {
    try {
      isLoading.value = true;
      errorMessage.value = null;

      final token = await requireToken();
      if (token == null) return;

      final response = await api.getDriverSchedules(token);
      final data = response['data'];

      final list = data is List
          ? data
              .map((item) => DriverScheduleModel.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .toList()
          : <DriverScheduleModel>[];

      schedules.assignAll(list);

      // 1. The schedule with the active trip (may be a covered one).
      // 2. The current selection.
      // 3. The first assigned one (the API lists today's first).
      final int? preferredId =
          tripController.activeOperation.value?.scheduleId ??
              selected.value?.scheduleId;

      if (preferredId != null && preferredId > 0) {
        await loadDetailById(preferredId, preview: _findSchedule(preferredId));
        return;
      }

      if (list.isEmpty) {
        selected.value = null;
        return;
      }

      await loadDetailById(list.first.scheduleId, preview: list.first);
    } on ApiException catch (e) {
      if (e.statusCode == 401) return;

      errorMessage.value = e.message;
    } catch (e) {
      errorMessage.value = 'Unable to connect to the server.';
    } finally {
      isLoading.value = false;
    }
  }

  /// Loads one schedule with its stops (by ScheduleID, assigned or not).
  /// [preview] is shown straight away while the stops load.
  Future<void> loadDetailById(
    int scheduleId, {
    DriverScheduleModel? preview,
  }) async {
    if (preview != null) {
      selected.value = preview;
    }

    try {
      isDetailLoading.value = true;

      final token = await requireToken();
      if (token == null) return;

      final response = await api.getDriverScheduleDetail(
        token,
        scheduleId,
      );

      selected.value = DriverScheduleModel.fromJson(
        Map<String, dynamic>.from(response['data']),
      );
    } on ApiException catch (e) {
      if (e.statusCode == 401) return;

      AppFeedback.error('Schedule', e.message);
    } catch (e) {
      AppFeedback.error('Schedule', 'Unable to load the schedule details.');
    } finally {
      isDetailLoading.value = false;
    }
  }

  Future<void> loadDetail(DriverScheduleModel schedule) =>
      loadDetailById(schedule.scheduleId, preview: schedule);

  /// Selects a schedule (assigned or one of today's trips).
  /// Returns false when a running trip on another schedule blocks it.
  bool selectSchedule(DriverScheduleModel schedule) {
    final active = tripController.activeOperation.value;

    if (active != null && active.scheduleId != schedule.scheduleId) {
      AppFeedback.error(
        'Trip in progress',
        'Complete your current trip before switching schedules.',
      );
      return false;
    }

    if (selected.value?.scheduleId == schedule.scheduleId && stops.isNotEmpty) {
      return true;
    }

    loadDetail(schedule);
    return true;
  }

  DriverScheduleModel? _findSchedule(int scheduleId) {
    for (final item in schedules) {
      if (item.scheduleId == scheduleId) return item;
    }
    for (final item in todaySchedules) {
      if (item.scheduleId == scheduleId) return item;
    }
    return null;
  }
}
