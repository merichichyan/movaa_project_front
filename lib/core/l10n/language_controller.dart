import 'package:flutter/material.dart';
import 'language_model.dart';

class LanguageController extends ValueNotifier<Locale> {
  LanguageController._() : super(LanguageModel.defaultLanguage.locale);

  static final LanguageController instance = LanguageController._();

  LanguageModel get currentLanguage => LanguageModel.fromCode(value.languageCode);

  void changeLanguage(String code) {
    final lang = LanguageModel.fromCode(code);
    if (value.languageCode != lang.locale.languageCode) {
      value = lang.locale;
    }
  }

  void setLocale(Locale locale) {
    if (value != locale) {
      value = locale;
    }
  }
}
