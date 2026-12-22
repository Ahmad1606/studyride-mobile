class ApiConstants {
  ApiConstants._();

  // Change this to your actual Laravel server URL.
  //
  // Example Laragon:
  // http://studyrider.test
  //
  // Android emulator with Laravel running on your PC:
  // http://10.0.2.2:8000
  // http://localhost:8000
  // Physical phone:
  // http://192.168.1.216:8000
  // https://0dcxvq8g-8000.asse.devtunnels.ms/
  // https://studyride-web-production.up.railway.app
  static const String baseUrl =
      'https://studyride-web-production.up.railway.app';

  static const String login = '$baseUrl/api/login';
  static const String logout = '$baseUrl/api/logout';
  static const String user = '$baseUrl/api/user';
  static const String profile = '$baseUrl/api/profile';
  static const String changePassword = '$baseUrl/api/profile/password';
  static const String profileSetup = '$baseUrl/api/profile/setup';
  static const String googleLogin = '$baseUrl/api/login/google';

  // Google Cloud "Web application" OAuth client ID (same as GOOGLE_CLIENT_ID
  // in Laravel .env). Needed so Google returns a token Laravel can verify.
  static const String googleServerClientId =
      '465331414394-12jqt9dgqkt43br1h3n11gncs04grlhr.apps.googleusercontent.com';
  static const String busSchedules = '$baseUrl/api/bus-schedules';
  static const String busRoutes = '$baseUrl/api/bus-routes';
  static const String liveBuses = '$baseUrl/api/live-buses';
  static const String announcements = '$baseUrl/api/announcements';
  static const String checkIns = '$baseUrl/api/check-ins';
  static const String reportFeedback = '$baseUrl/api/report-feedback';
  static const String reportFeedbackTrips =
      '$baseUrl/api/report-feedback/trips';

  // Bus driver
  static const String driverSchedules = '$baseUrl/api/driver/schedules';
  static const String driverOperations = '$baseUrl/api/driver/operations';
  static const String driverToday = '$baseUrl/api/driver/today';
  static const String driverAvailableBuses =
      '$baseUrl/api/driver/buses/available';
}
