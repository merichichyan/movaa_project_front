import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AuthTokenService {
  static const String _tokenKey = 'movaa_auth_token';
  static const String _userKey = 'movaa_user_data';
  static const String _isLoggedInKey = 'movaa_is_logged_in';

  static Future<void> saveSession({required String token, Map<String, dynamic>? userData}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setBool(_isLoggedInKey, true);
    if (userData != null) {
      await prefs.setString(_userKey, jsonEncode(userData));
    }
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString(_userKey);
    if (userStr != null && userStr.isNotEmpty) {
      try {
        return jsonDecode(userStr) as Map<String, dynamic>;
      } catch (_) {}
    }
    return null;
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final isLogged = prefs.getBool(_isLoggedInKey) ?? false;
    return isLogged && token != null && token.isNotEmpty;
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    await prefs.setBool(_isLoggedInKey, false);
  }
}
