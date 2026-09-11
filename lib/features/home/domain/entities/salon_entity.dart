import 'dart:convert';
import 'package:equatable/equatable.dart';

class SalonEntity extends Equatable {
  final String id;
  final String name;
  final String? nameHy;
  final String? nameEn;
  final String? nameRu;
  final String? logoUrl;
  final double rating;
  final int reviewCount;
  final String? address;
  final String? addressHy;
  final String? addressEn;
  final String? addressRu;
  final String? phone;
  final String? email;
  final String? ownerName;
  final String? ownerNameHy;
  final String? ownerNameEn;
  final String? ownerNameRu;
  final String? description;
  final String? descriptionHy;
  final String? descriptionEn;
  final String? descriptionRu;
  final String? category;
  final Map<String, dynamic> rawJson;

  String? get phoneNumber => phone;
  bool get isBlocked => rawJson['isBlocked'] == true || rawJson['IsBlocked'] == true;
  bool get isActivated => rawJson['isActivated'] == true || rawJson['IsActivated'] == true;
  String? get ownerPhoneNumber =>
      rawJson['ownerPhoneNumber']?.toString() ??
      rawJson['ownerPhone']?.toString() ??
      rawJson['OwnerPhoneNumber']?.toString() ??
      rawJson['OwnerPhone']?.toString();
  String? get workingHours =>
      rawJson['workingHours']?.toString() ?? rawJson['WorkingHours']?.toString();

  String get additionalPhonesJson =>
      rawJson['additionalPhonesJson']?.toString() ??
      rawJson['AdditionalPhonesJson']?.toString() ??
      '[]';

  List<String> get additionalPhones {
    try {
      if (additionalPhonesJson.isEmpty || additionalPhonesJson == '[]') return [];
      final List parsed = jsonDecode(additionalPhonesJson);
      return parsed.map((e) => e.toString()).toList();
    } catch (_) {
      return [];
    }
  }

  const SalonEntity({
    required this.id,
    required this.name,
    this.nameHy,
    this.nameEn,
    this.nameRu,
    this.logoUrl,
    this.rating = 5.0,
    this.reviewCount = 0,
    this.address,
    this.addressHy,
    this.addressEn,
    this.addressRu,
    this.phone,
    this.email,
    this.ownerName,
    this.ownerNameHy,
    this.ownerNameEn,
    this.ownerNameRu,
    this.description,
    this.descriptionHy,
    this.descriptionEn,
    this.descriptionRu,
    this.category,
    this.rawJson = const {},
  });

  @override
  List<Object?> get props => [
        id,
        name,
        nameHy,
        nameEn,
        nameRu,
        logoUrl,
        rating,
        reviewCount,
        address,
        phone,
        email,
        category,
      ];
}
