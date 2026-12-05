import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../modules/auth/models/user_model.dart';

class StorageService {
  StorageService._();

  static final StorageService instance = StorageService._();

  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'auth_user';

  Future<void> saveAuthentication({
    required String token,
    required UserModel user,
  }) async {
    final preferences = await SharedPreferences.getInstance();

    await preferences.setString(_tokenKey, token);
    await preferences.setString(
      _userKey,
      jsonEncode(user.toJson()),
    );
  }

  Future<String?> getToken() async {
    final preferences = await SharedPreferences.getInstance();

    return preferences.getString(_tokenKey);
  }

  Future<UserModel?> getUser() async {
    final preferences = await SharedPreferences.getInstance();

    final userJson = preferences.getString(_userKey);

    if (userJson == null) {
      return null;
    }

    return UserModel.fromJson(
      jsonDecode(userJson),
    );
  }

  Future<bool> isLoggedIn() async {
    final token = await getToken();

    return token != null && token.isNotEmpty;
  }

  Future<void> clearAuthentication() async {
    final preferences = await SharedPreferences.getInstance();

    await preferences.remove(_tokenKey);
    await preferences.remove(_userKey);
  }
}
