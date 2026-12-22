import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/api_service.dart';
import '../../../core/services/storage_servic.dart';
import '../../auth/controllers/auth_controller.dart';
import '../models/announcement_model.dart';

/// Live announcements for students and drivers (shared).
///
/// - Loads GET /api/announcements on start, every 2 minutes, on
///   pull-to-refresh and when the Announcements screen opens.
/// - "Seen" is kept on the phone (SharedPreferences, per user): the bell
///   shows a dot when a notice was published after the last time the
///   Announcements screen was opened. No read tracking on the server.
class AnnouncementController extends GetxController
    with WidgetsBindingObserver {
  /// Finds the controller, or creates it the first time.
  static AnnouncementController get to =>
      Get.isRegistered<AnnouncementController>()
          ? Get.find<AnnouncementController>()
          : Get.put(AnnouncementController());

  static const Duration refreshInterval = Duration(minutes: 2);

  /// How many notices Home shows.
  static const int homeCount = 3;

  final items = <AnnouncementModel>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final lastSeen = Rxn<DateTime>();

  Timer? _timer;
  bool _fetching = false;

  @override
  void onInit() {
    super.onInit();
    _loadLastSeen();
    fetch();

    WidgetsBinding.instance.addObserver(this);
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(refreshInterval, (_) => fetch(silent: true));
  }

  /// Paused while the app is in the background; refreshed on return.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      fetch(silent: true);
      _startTimer();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.onClose();
  }

  /// The first few for Home (already ordered by the server).
  List<AnnouncementModel> get top => items.take(homeCount).toList();

  /// True when any notice was published after the last visit.
  bool get hasUnread {
    final seen = lastSeen.value;

    return items.any((a) {
      final time = a.publishAt;
      if (time == null) return false;
      return seen == null || time.isAfter(seen);
    });
  }

  Future<void> fetch({bool silent = false}) async {
    if (_fetching) return;
    _fetching = true;

    if (!silent) isLoading.value = true;

    try {
      final token = await StorageService.instance.getToken();
      if (token == null || token.isEmpty) return;

      final response = await ApiService.instance.getAnnouncements(token);
      final list = response['data'] is List ? response['data'] as List : [];

      items.assignAll(
        list
            .whereType<Map>()
            .map((item) =>
                AnnouncementModel.fromJson(Map<String, dynamic>.from(item)))
            .toList(),
      );

      errorMessage.value = '';
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value = 'Unable to load announcements.';
    } finally {
      isLoading.value = false;
      _fetching = false;
    }
  }

  /// Announcements screen opened: everything shown so far is seen.
  /// Uses the newest notice's time (not the phone clock), so a phone with
  /// a wrong clock still works.
  Future<void> markAllSeen() async {
    DateTime? newest;

    for (final a in items) {
      final time = a.publishAt;
      if (time != null && (newest == null || time.isAfter(newest))) {
        newest = time;
      }
    }

    final seen = newest ?? DateTime.now();
    lastSeen.value = seen;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_seenKey, seen.toIso8601String());
  }

  Future<void> _loadLastSeen() async {
    final prefs = await SharedPreferences.getInstance();
    lastSeen.value = DateTime.tryParse(prefs.getString(_seenKey) ?? '');
  }

  /// Per user, so two accounts on one phone don't share the dot.
  String get _seenKey {
    final userId = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>().currentUser.value?.userID
        : null;
    return 'announcements_seen_${userId ?? 0}';
  }
}
