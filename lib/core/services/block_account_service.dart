import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_environment.dart';

class BlockAccountService {
  static const String _blockedListKey = 'blocked_phones_list';

  /// Get failed login attempts count for a phone number
  static Future<int> getFailedAttempts(String phone) async {
    final cleanPhone = _normalizePhone(phone);
    if (cleanPhone.isEmpty) return 0;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('failed_login_attempts_$cleanPhone') ?? 0;
  }

  /// Check if a phone number is currently blocked
  static Future<bool> isBlocked(String phone) async {
    final cleanPhone = _normalizePhone(phone);
    if (cleanPhone.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    final attempts = prefs.getInt('failed_login_attempts_$cleanPhone') ?? 0;
    final blockedList = prefs.getStringList(_blockedListKey) ?? [];
    return attempts >= 5 || blockedList.contains(cleanPhone);
  }

  /// Record a failed login attempt for a phone number
  static Future<int> recordFailedAttempt(String phone) async {
    final cleanPhone = _normalizePhone(phone);
    if (cleanPhone.isEmpty) return 1;

    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt('failed_login_attempts_$cleanPhone') ?? 0;
    final updated = current + 1;
    await prefs.setInt('failed_login_attempts_$cleanPhone', updated);

    if (updated >= 5) {
      await blockPhone(cleanPhone, reason: '5 սխալ փորձ');
    }

    return updated;
  }

  /// Manually block a phone number (e.g. via admin action)
  static Future<void> blockPhone(String phone, {String reason = 'Ադմինիստրատորի կողմից'}) async {
    final cleanPhone = _normalizePhone(phone);
    if (cleanPhone.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_blockedListKey) ?? [];
    if (!list.contains(cleanPhone)) {
      list.add(cleanPhone);
      await prefs.setStringList(_blockedListKey, list);
    }
    await prefs.setInt('failed_login_attempts_$cleanPhone', 5);
  }

  /// Unblock a phone number and reset failed attempts
  static Future<void> unblockPhone(String phone) async {
    final cleanPhone = _normalizePhone(phone);
    if (cleanPhone.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('failed_login_attempts_$cleanPhone');
    final list = prefs.getStringList(_blockedListKey) ?? [];
    list.removeWhere((p) => p == cleanPhone || _normalizePhone(p) == cleanPhone);
    await prefs.setStringList(_blockedListKey, list);

    try {
      final dio = Dio(BaseOptions(baseUrl: AppEnvironment.apiBaseUrl));
      await dio.post('/unblock-phone', data: {'phone': cleanPhone});
    } catch (_) {}
  }

  /// Reset failed attempts on successful login
  static Future<void> resetFailedAttempts(String phone) async {
    await unblockPhone(phone);
  }

  /// Get all currently blocked phone numbers
  static Future<List<String>> getBlockedPhones() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_blockedListKey) ?? [];
  }

  static String _normalizePhone(String phone) {
    final raw = phone.replaceAll(' ', '').replaceAll('-', '').trim();
    if (raw.isEmpty) return '';
    return raw.startsWith('+374') ? raw : '+374${raw.replaceAll('+374', '')}';
  }
}
