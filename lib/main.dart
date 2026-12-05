import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'core/services/location_background_service.dart';
import 'modules/auth/controllers/auth_controller.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'app/themes/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Driver GPS background service (set up only, not started).
  await LocationBackgroundService.initialize();

  Get.put<AuthController>(
    AuthController(),
    permanent: true,
  );

  runApp(const StudyRideApp());
}

class StudyRideApp extends StatelessWidget {
  const StudyRideApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'StudyRide',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: AppRoutes.splash,
      getPages: AppPages.pages,
    );
  }
}
