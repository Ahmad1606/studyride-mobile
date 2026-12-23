import 'package:get/get.dart';

import 'app_routes.dart';
import '../../views/common/splash_view.dart';
import '../../views/common/login_view.dart';
import '../../bindings/auth_binding.dart';

import '../../views/student/home_view.dart';
import '../../views/student/profile_view.dart';
import '../../views/student/schedule_view.dart';
import '../../views/student/bus_route_view.dart';
import '../../views/student/live_track_view.dart';
import '../../views/common/edit_profile_view.dart';
import '../../views/common/change_password_view.dart';
import '../../views/common/setup_profile_view.dart';
import '../../controllers/driver/driver_history_controller.dart';
import '../../controllers/driver/driver_location_controller.dart';
import '../../controllers/driver/driver_schedule_controller.dart';
import '../../controllers/driver/driver_trip_controller.dart';
import '../../views/driver/driver_main_view.dart';

class AppPages {
  AppPages._();

  static final List<GetPage<dynamic>> pages = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashView(),
    ),
    GetPage(
      name: '/login',
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),

    GetPage(
      name: AppRoutes.home,
      page: () => const HomeView(),
    ),
    GetPage(
      name: '/profile',
      page: () => ProfileView(),
    ),
    GetPage(
      name: AppRoutes.schedule,
      page: () => const ScheduleView(),
    ),
    GetPage(
      name: AppRoutes.busRoute,
      page: () => const BusRouteView(),
    ),
    GetPage(
      name: AppRoutes.liveTrack,
      page: () => const LiveTrackView(),
    ),
    GetPage(
      name: AppRoutes.editProfile,
      page: () => const EditProfileView(),
    ),
    GetPage(
      name: AppRoutes.changePassword,
      page: () => const ChangePasswordView(),
    ),
    GetPage(
      name: AppRoutes.setupProfile,
      page: () => const SetupProfileView(),
    ),

    // Bus driver: main shell with Home / Assignment / Operation / Profile tabs.
    GetPage(
      name: AppRoutes.driverHome,
      page: () => const DriverMainView(),
      binding: BindingsBuilder(() {
        // Trip goes last: its onInit loads everything and uses the others.
        Get.put(DriverScheduleController());
        Get.put(DriverHistoryController());
        Get.put(DriverLocationController());
        Get.put(DriverTripController());
      }),
    ),
  ];
}
