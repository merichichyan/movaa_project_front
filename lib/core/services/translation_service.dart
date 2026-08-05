import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class TranslationService {
  static final Dio _dio = Dio();

  /// Translates text using Google Translate free endpoint
  /// [targetLang] e.g. 'en', 'ru', 'hy'
  static Future<String> translate(String text, {required String targetLang, String sourceLang = 'auto'}) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty) return '';

    try {
      final url = 'https://translate.googleapis.com/translate_a/single?client=gtx&sl=$sourceLang&tl=$targetLang&dt=t&q=${Uri.encodeComponent(cleanText)}';
      final response = await _dio.get(url);

      if (response.statusCode == 200 && response.data != null) {
        final List dynamicList = response.data;
        if (dynamicList.isNotEmpty && dynamicList[0] is List) {
          final StringBuffer translatedText = StringBuffer();
          for (var item in dynamicList[0]) {
            if (item is List && item.isNotEmpty) {
              translatedText.write(item[0]?.toString() ?? '');
            }
          }
          final result = translatedText.toString().trim();
          return result.isNotEmpty ? result : cleanText;
        }
      }
    } catch (e) {
      debugPrint('Translation error for target "$targetLang": $e');
    }
    return cleanText;
  }
}
