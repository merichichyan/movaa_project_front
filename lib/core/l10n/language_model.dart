import 'package:flutter/material.dart';

class LanguageModel {
  final String code;
  final String name;
  final String nativeName;
  final String flag;
  final Locale locale;

  const LanguageModel({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.flag,
    required this.locale,
  });

  String get languageCode => code;

  static const List<LanguageModel> supportedLanguages = [
    LanguageModel(
      code: 'hy',
      name: 'Armenian',
      nativeName: 'Հայերեն',
      flag: '🇦🇲',
      locale: Locale('hy'),
    ),
    LanguageModel(
      code: 'en',
      name: 'English',
      nativeName: 'English',
      flag: '🇺🇸',
      locale: Locale('en'),
    ),
    LanguageModel(
      code: 'ru',
      name: 'Russian',
      nativeName: 'Русский',
      flag: '🇷🇺',
      locale: Locale('ru'),
    ),
  ];

  static LanguageModel get defaultLanguage => supportedLanguages.first; // Armenian (hy)

  static LanguageModel fromCode(String code) {
    return supportedLanguages.firstWhere(
      (lang) => lang.code.toLowerCase() == code.toLowerCase(),
      orElse: () => defaultLanguage,
    );
  }
}
