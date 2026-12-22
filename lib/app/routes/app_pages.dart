import 'package:get/get.dart';

import 'app_routes.dart';
import '../../modules/splash/views/splash_view.dart';
import '../../modules/auth/views/login_view.dart';
import '../../modules/auth/bindings/auth_binding.dart';

import '../../modules/home/views/home_view.dart';
import '../../modules/profile/views/profile_view.dart';
import '../../modules/schedule/views/schedule_view.dart';
import '../../modules/bus_route/views/bus_route_view.dart';
import '../../modules/bus/views/live_track_view.dart';
import '../../modules/profile/views/edit_profile_view.dart';
import '../../modules/profile/views/change_password_view.dart';
import '../../modules/profile/views/setup_profile_view.dart';
import '../../modules/driver/controllers/driver_controller.dart';
import '../../modules/driver/views/driver_main_view.dart';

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
        Get.put(DriverController());
      }),
    ),
  ];
}
