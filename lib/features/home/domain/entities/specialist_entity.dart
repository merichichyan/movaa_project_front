import 'dart:convert';
import 'package:equatable/equatable.dart';
import '../../data/models/social_link_model.dart';

class SpecialistEntity extends Equatable {
  final String id;
  final String name;
  final String? salonId;
  final String? nameHy;
  final String? nameEn;
  final String? nameRu;
  final String? avatarUrl;
  final double rating;
  final int reviewCount;
  final String? category;
  final String? jobTitle;
  final String? jobTitleHy;
  final String? jobTitleEn;
  final String? jobTitleRu;
  final String? salonName;
  final String? phone;
  final int experienceYears;
  final String? workingHours;
  final String? bio;
  final String? bioHy;
  final String? bioEn;
  final String? bioRu;
  final Map<String, dynamic> rawJson;

  const SpecialistEntity({
    required this.id,
    required this.name,
    this.salonId,
    this.nameHy,
    this.nameEn,
    this.nameRu,
    this.avatarUrl,
    this.rating = 5.0,
    this.reviewCount = 0,
    this.category,
    this.jobTitle,
    this.jobTitleHy,
    this.jobTitleEn,
    this.jobTitleRu,
    this.salonName,
    this.phone,
    this.experienceYears = 0,
    this.workingHours,
    this.bio,
    this.bioHy,
    this.bioEn,
    this.bioRu,
    this.rawJson = const {},
  });

  bool get isBlocked => rawJson['isBlocked'] == true || rawJson['IsBlocked'] == true;
  bool get isActivated => rawJson['isActivated'] == true || rawJson['IsActivated'] == true;

  String get workplacesJson => rawJson['workplacesJson']?.toString() ?? rawJson['WorkplacesJson']?.toString() ?? '[]';

  String get additionalPhonesJson => rawJson['additionalPhonesJson']?.toString() ?? rawJson['AdditionalPhonesJson']?.toString() ?? '[]';

  List<SocialLinkModel> get socialLinks {
    try {
      final rawList = rawJson['socialLinks'] ?? rawJson['SocialLinks'];
      if (rawList is List) {
        return rawList.map((e) => SocialLinkModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      }
    } catch (_) {}
    return [];
  }

  List<String> get additionalPhones {
    try {
      if (additionalPhonesJson.isEmpty || additionalPhonesJson == '[]') return [];
      final List parsed = jsonDecode(additionalPhonesJson);
      return parsed.map((e) => e.toString()).toList();
    } catch (_) {
      return [];
    }
  }

  List<String> get allPhones {
    final list = <String>[if (phone != null && phone!.isNotEmpty) phone!];
    for (final p in additionalPhones) {
      if (p.isNotEmpty && !list.contains(p)) {
        list.add(p);
      }
    }
    return list;
  }

  String _getCleanWorkingHours(String salonName, String rawHours) {
    if (rawHours.isEmpty) return '10:00 - 22:00';
    if (!rawHours.contains('|') && !rawHours.contains(': ')) {
      return rawHours;
    }

    final parts = rawHours.split('|');
    for (final part in parts) {
      final trimmed = part.trim();
      final lowerPart = trimmed.toLowerCase();
      final lowerName = salonName.toLowerCase();

      final isMatch = lowerPart.contains(lowerName) ||
          (lowerName.contains('անկախ') && lowerPart.contains('անկախ')) ||
          (lowerName.contains('անհատ') && lowerPart.contains('անհատ')) ||
          (lowerName.contains('luna') && lowerPart.contains('luna')) ||
          (lowerName.contains('արևիկ') && lowerPart.contains('արևիկ'));

      if (isMatch) {
        if (trimmed.contains(':')) {
          final colonIdx = trimmed.indexOf(':');
          return trimmed.substring(colonIdx + 1).trim();
        }
        return trimmed;
      }
    }

    if (rawHours.contains(':')) {
      final colonIdx = rawHours.indexOf(':');
      final textAfterColon = rawHours.substring(colonIdx + 1).trim();
      final timeRegExp = RegExp(r'\d{1,2}:\d{2}\s*(?:-|to)\s*\d{1,2}:\d{2}');
      if (timeRegExp.hasMatch(textAfterColon)) {
        return textAfterColon;
      }
    }

    final timeReg = RegExp(r'\d{1,2}:\d{2}\s*(?:-|to)\s*\d{1,2}:\d{2}(?:\s*\([^)]+\))?');
    final match = timeReg.firstMatch(rawHours);
    if (match != null) {
      return match.group(0)!;
    }

    return rawHours;
  }

  List<Map<String, dynamic>> get workplaces {
    final jsonStr = workplacesJson;
    if (jsonStr.isNotEmpty && jsonStr != '[]') {
      try {
        final List parsed = jsonDecode(jsonStr);
        if (parsed.isNotEmpty) {
          return parsed.map((e) {
            final m = Map<String, dynamic>.from(e as Map);
            final sName = m['salonName']?.toString() ?? 'Անհատ';
            final rawWh = m['workingHours']?.toString() ?? '';
            m['workingHours'] = _getCleanWorkingHours(sName, rawWh);
            return m;
          }).toList();
        }
      } catch (_) {}
    }
    final rawWh = workingHours ?? '';
    if (salonName != null && salonName!.isNotEmpty && salonName!.toLowerCase() != 'null') {
      if (salonName!.contains(',')) {
        final parts = salonName!.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
        if (parts.isNotEmpty) {
          final sId = salonId ?? rawJson['salonId']?.toString() ?? rawJson['SalonId']?.toString();
          return parts.map((part) => {
            'salonId': sId,
            'salonName': part,
            'workingHours': _getCleanWorkingHours(part, rawWh),
          }).toList();
        }
      }
    }
    return [
      {
        'salonId': salonId ?? rawJson['salonId']?.toString() ?? rawJson['SalonId']?.toString(),
        'salonName': (salonName != null && salonName!.isNotEmpty && salonName!.toLowerCase() != 'null') ? salonName : 'Անհատ',
        'workingHours': _getCleanWorkingHours(salonName ?? 'Անհատ', rawWh),
      }
    ];
  }

  @override
  List<Object?> get props => [
        id,
        name,
        salonId,
        nameHy,
        nameEn,
        nameRu,
        avatarUrl,
        rating,
        reviewCount,
        category,
        jobTitle,
        salonName,
        phone,
        experienceYears,
      ];
}
