import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constans/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/location_background_service.dart';
import '../../../core/services/storage_servic.dart';
import '../models/user_model.dart';

class AuthController extends GetxController {
  final ApiService _apiService = ApiService.instance;
  final StorageService _storageService = StorageService.instance;

  final isLoading = false.obs;
  final isLoggedIn = false.obs;

  final currentUser = Rxn<UserModel>();

  /// Shown in the login screen's error banner (null = none).
  final loginError = RxnString();
  final isGoogleLoading = false.obs;

  /// serverClientId = the Web client ID, so Google returns an ID token
  /// that Laravel can verify. No hostedDomain filter: the server checks the
  /// domain, so demo accounts (STUDENT_TEST_EMAILS) still work.
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const ['email', 'profile'],
    serverClientId: ApiConstants.googleServerClientId,
  );

  void clearLoginError() => loginError.value = null;

  bool _endingSession = false;

  @override
  void onInit() {
    super.onInit();

    // Any 401 on a logged-in request ends the session (e.g. the admin
    // deactivated this account, which revokes its tokens).
    _apiService.onUnauthorized = handleSessionEnded;
  }

  /// Clears the session and returns to login without calling /api/logout
  /// (the token is already invalid). Runs once, even if several polling
  /// requests fail at the same time.
  Future<void> handleSessionEnded() async {
    if (_endingSession || !isLoggedIn.value) {
      return;
    }

    _endingSession = true;

    try {
      await LocationBackgroundService.stop();
      await _storageService.clearAuthentication();

      currentUser.value = null;
      isLoggedIn.value = false;

      Get.offAllNamed(AppRoutes.login);

      // Shown after the login page opens.
      Future.delayed(const Duration(milliseconds: 400), () {
        Get.snackbar(
          'Session Ended',
          'Your session has ended. Please sign in again. If your account was deactivated, contact the StudyRide admin.',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
          duration: const Duration(seconds: 5),
        );
      });
    } finally {
      _endingSession = false;
    }
  }

  /// Email + password (students and drivers). [role] = the login tab.
  Future<bool> login({
    required String email,
    required String password,
    String? role,
  }) async {
    try {
      isLoading.value = true;
      loginError.value = null;

      final response = await _apiService.login(
        email: email.trim(),
        password: password,
        role: role,
      );

      return await _saveSession(response);
    } on ApiException catch (e) {
      loginError.value = e.message;
      return false;
    } catch (e) {
      loginError.value =
          'Unable to connect to the server. Check your connection and try again.';
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Student "Sign in with UMPSA Google". The server checks the token and
  /// the student email domain, and creates the account on first sign-in.
  Future<bool> signInWithGoogle() async {
    try {
      isGoogleLoading.value = true;
      loginError.value = null;

      // Always show the account picker, so the right account can be chosen.
      await _googleSignIn.signOut();

      final account = await _googleSignIn.signIn();
      if (account == null) return false; // picker closed

      final auth = await account.authentication;
      final idToken = auth.idToken;

      if (idToken == null || idToken.isEmpty) {
        loginError.value =
            'Google did not return a sign-in token. Check the Web client ID in the app.';
        return false;
      }

      final response = await _apiService.googleLogin(idToken: idToken);

      return await _saveSession(response);
    } on ApiException catch (e) {
      // Wrong domain, deactivated, driver account ...
      loginError.value = e.message;
      await _googleSignIn.signOut();
      return false;
    } on PlatformException catch (e) {
      if (e.code == 'sign_in_canceled') return false;

      loginError.value = _googleErrorMessage(e);
      return false;
    } catch (e) {
      loginError.value =
          'Unable to connect to the server. Check your connection and try again.';
      return false;
    } finally {
      isGoogleLoading.value = false;
    }
  }

  String _googleErrorMessage(PlatformException e) {
    final details = '${e.code} ${e.message ?? ''}';

    if (e.code == 'network_error' || details.contains(': 7:')) {
      return 'No internet connection. Connect and try again.';
    }

    // ApiException 10 / 12500 = package name, SHA-1 or client ID not set up.
    if (details.contains(': 10:') || details.contains('12500')) {
      return 'Google sign-in is not set up for this app yet '
          '(package name, SHA-1 or client ID).';
    }

    return 'Google sign-in failed (${e.code}). Please try again.';
  }

  /// Saves the token + user from a login response.
  Future<bool> _saveSession(Map<String, dynamic> response) async {
    final token = response['token'];

    if (token == null || token.toString().isEmpty) {
      loginError.value = 'Authentication token was not received.';
      return false;
    }

    final user = UserModel.fromJson(response['user']);

    await _storageService.saveAuthentication(
      token: token.toString(),
      user: user,
    );

    currentUser.value = user;
    isLoggedIn.value = true;

    // First Google sign-in: the account was just created.
    if (response['created'] == true) {
      Future.delayed(const Duration(milliseconds: 400), () {
        Get.snackbar(
          'Welcome to StudyRide',
          'Your student account is ready.',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
        );
      });
    }

    return true;
  }

  /// Splash: checks the saved token with Laravel.
  /// - 401 (token revoked / expired / account deactivated): sign out and
  ///   stop GPS sharing.
  /// - No connection, timeout or server error: keep the saved account, so
  ///   a driver on a trip is not logged out while GPS keeps sharing. The
  ///   next request that gets 401 still ends the session as usual.
  Future<void> loadStoredAuthentication() async {
    final token = await _storageService.getToken();

    if (token == null || token.isEmpty) {
      currentUser.value = null;
      isLoggedIn.value = false;
      return;
    }

    try {
      final response =
          await _apiService.getUser(token).timeout(const Duration(seconds: 8));

      final user = UserModel.fromJson(
        response['user'],
      );

      // Keep the saved copy up to date for the next offline start.
      await _storageService.saveAuthentication(
        token: token,
        user: user,
      );

      currentUser.value = user;
      isLoggedIn.value = true;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _endStoredSession();
        return;
      }

      // Server error (500 etc.): not a reason to sign out.
      await _useSavedUser();
    } catch (e) {
      // No connection, timeout or unreadable response.
      await _useSavedUser();
    }
  }

  /// Offline start: continue with the account saved at the last sign-in.
  Future<void> _useSavedUser() async {
    final saved = await _storageService.getUser();

    if (saved == null) {
      currentUser.value = null;
      isLoggedIn.value = false;
      return;
    }

    currentUser.value = saved;
    isLoggedIn.value = true;
  }

  /// The saved token is no longer valid: sign out completely.
  Future<void> _endStoredSession() async {
    await LocationBackgroundService.stop();
    await _storageService.clearAuthentication();

    currentUser.value = null;
    isLoggedIn.value = false;
  }

  Future<void> logout() async {
    try {
      await LocationBackgroundService.stop();
      final token = await _storageService.getToken();

      if (token != null && token.isNotEmpty) {
        await _apiService.logout(token);
      }
    } catch (e) {
      // Authentication storage is cleared even if
      // the server logout request fails.
    } finally {
      await _storageService.clearAuthentication();

      currentUser.value = null;
      isLoggedIn.value = false;

      Get.offAllNamed(AppRoutes.login);
    }
  }

  String? get userRole {
    return currentUser.value?.userRole;
  }

  bool get isStudent {
    return userRole == 'student';
  }

  bool get isBusDriver {
    return userRole == 'bus_driver';
  }

  /// The first screen for the logged-in user, based on UserRole.
  /// Used by the login screen and the splash screen.
  String get homeRoute {
    final user = currentUser.value;

    // First sign-in: finish the setup screen before anything else.
    if (user != null && !user.isSetupComplete && (isBusDriver || isStudent)) {
      return AppRoutes.setupProfile;
    }

    if (isBusDriver) {
      return AppRoutes.driverHome;
    }

    if (isStudent) {
      return AppRoutes.home;
    }

    return AppRoutes.login;
  }

  Future<bool> updateProfile({
    required String userName,
    required String userContact,
  }) async {
    try {
      isLoading.value = true;

      final token = await _storageService.getToken();

      if (token == null || token.isEmpty) {
        Get.snackbar(
          'Session Expired',
          'Please login again.',
          snackPosition: SnackPosition.BOTTOM,
        );

        return false;
      }

      final response = await _apiService.updateProfile(
        token: token,
        userName: userName.trim(),
        userContact: userContact.trim(),
      );

      final updatedUser = UserModel.fromJson(
        response['user'],
      );

      // Update the user currently held in memory.
      currentUser.value = updatedUser;

      // Keep the updated user information in local storage.
      await _storageService.saveAuthentication(
        token: token,
        user: updatedUser,
      );

      Get.snackbar(
        'Success',
        response['message'] ?? 'Profile updated successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );

      return true;
    } on ApiException catch (e) {
      Get.snackbar(
        'Update Failed',
        e.message,
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    } catch (e) {
      Get.snackbar(
        'Error',
        'Unable to update profile.',
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// First-time setup (SetupProfileView). On success the user goes to
  /// their home screen and never sees the setup screen again.
  Future<bool> completeSetup({
    required String userName,
    required String userContact,
    String? newPassword,
    String? confirmPassword,
  }) async {
    try {
      isLoading.value = true;

      final token = await _storageService.getToken();

      if (token == null || token.isEmpty) {
        Get.snackbar(
          'Session Expired',
          'Please login again.',
          snackPosition: SnackPosition.BOTTOM,
        );

        return false;
      }

      final response = await _apiService.setupProfile(
        token: token,
        userName: userName,
        userContact: userContact,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );

      final user = UserModel.fromJson(response['user']);

      currentUser.value = user;

      await _storageService.saveAuthentication(
        token: token,
        user: user,
      );

      Get.offAllNamed(homeRoute);

      Future.delayed(const Duration(milliseconds: 400), () {
        Get.snackbar(
          'All set',
          response['message']?.toString() ?? 'Your account is set up.',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
        );
      });

      return true;
    } on ApiException catch (e) {
      Get.snackbar(
        'Setup Failed',
        e.message,
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    } catch (e) {
      Get.snackbar(
        'Error',
        'Unable to connect to the server. Check your connection and try again.',
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      isLoading.value = true;

      final token = await _storageService.getToken();

      if (token == null || token.isEmpty) {
        Get.snackbar(
          'Session Expired',
          'Please login again.',
          snackPosition: SnackPosition.BOTTOM,
        );

        return false;
      }

      final response = await _apiService.changePassword(
        token: token,
        currentPassword: currentPassword,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );

      Get.snackbar(
        'Success',
        response['message'] ?? 'Password changed successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );

      return true;
    } on ApiException catch (e) {
      Get.snackbar(
        'Change Password Failed',
        e.message,
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    } catch (e) {
      Get.snackbar(
        'Error',
        'Unable to change password.',
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    } finally {
      isLoading.value = false;
    }
  }
}
