import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

class ImagePickerHelper {
  static Future<String?> pickImageAsBase64() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.bytes != null) {
          final base64Str = base64Encode(file.bytes!);
          final extension = file.extension?.toLowerCase() ?? 'png';
          final mimeType = extension == 'jpg' || extension == 'jpeg'
              ? 'image/jpeg'
              : extension == 'webp'
                  ? 'image/webp'
                  : 'image/png';

          return 'data:$mimeType;base64,$base64Str';
        }
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
    return null;
  }
}
