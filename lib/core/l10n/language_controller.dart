import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'language_model.dart';

class LanguageController extends ValueNotifier<Locale> {
  static const String _prefLanguageKey = 'movaa_selected_language';

  LanguageController._() : super(LanguageModel.defaultLanguage.locale);

  static final LanguageController instance = LanguageController._();

  LanguageModel get currentLanguage => LanguageModel.fromCode(value.languageCode);
  String get currentLanguageCode => value.languageCode;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCode = prefs.getString(_prefLanguageKey);
      if (savedCode != null && savedCode.isNotEmpty) {
        final lang = LanguageModel.fromCode(savedCode);
        value = lang.locale;
      }
    } catch (_) {}
  }

  void changeLanguage(String code) async {
    final lang = LanguageModel.fromCode(code);
    if (value.languageCode != lang.locale.languageCode) {
      value = lang.locale;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefLanguageKey, code);
      } catch (_) {}
    }
  }

  void setLocale(Locale locale) async {
    if (value != locale) {
      value = locale;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefLanguageKey, locale.languageCode);
      } catch (_) {}
    }
  }
}
