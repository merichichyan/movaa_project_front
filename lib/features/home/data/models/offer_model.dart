import '../../domain/entities/offer_entity.dart';

class OfferModel extends OfferEntity {
  const OfferModel({
    required super.id,
    required super.title,
    super.titleHy,
    super.titleEn,
    super.titleRu,
    required super.subtitle,
    super.subtitleHy,
    super.subtitleEn,
    super.subtitleRu,
    super.badgeText = 'SPECIAL OFFER',
    super.badgeTextHy,
    super.badgeTextEn,
    super.badgeTextRu,
    super.discountPercent,
    super.salonId,
    super.salonName,
    super.specialistId,
    super.specialistName,
    super.imageUrl,
    super.validUntil,
    super.orderIndex = 0,
    super.isActive = true,
    super.rawJson = const {},
  });

  factory OfferModel.fromJson(Map<String, dynamic> json) {
    String? getStr(String k1, String k2) => (json[k1] ?? json[k2])?.toString();

    return OfferModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      title: (json['title'] ?? json['Title'] ?? '').toString(),
      titleHy: getStr('titleHy', 'TitleHy'),
      titleEn: getStr('titleEn', 'TitleEn'),
      titleRu: getStr('titleRu', 'TitleRu'),
      subtitle: (json['subtitle'] ?? json['Subtitle'] ?? '').toString(),
      subtitleHy: getStr('subtitleHy', 'SubtitleHy'),
      subtitleEn: getStr('subtitleEn', 'SubtitleEn'),
      subtitleRu: getStr('subtitleRu', 'SubtitleRu'),
      badgeText: (json['badgeText'] ?? json['BadgeText'] ?? 'SPECIAL OFFER').toString(),
      badgeTextHy: getStr('badgeTextHy', 'BadgeTextHy'),
      badgeTextEn: getStr('badgeTextEn', 'BadgeTextEn'),
      badgeTextRu: getStr('badgeTextRu', 'BadgeTextRu'),
      discountPercent: double.tryParse((json['discountPercent'] ?? json['DiscountPercent'] ?? '').toString()),
      salonId: getStr('salonId', 'SalonId'),
      salonName: getStr('salonName', 'SalonName'),
      specialistId: getStr('specialistId', 'SpecialistId'),
      specialistName: getStr('specialistName', 'SpecialistName'),
      imageUrl: getStr('imageUrl', 'ImageUrl'),
      validUntil: getStr('validUntil', 'ValidUntil'),
      orderIndex: int.tryParse((json['orderIndex'] ?? json['OrderIndex'] ?? '0').toString()) ?? 0,
      isActive: json['isActive'] ?? json['IsActive'] ?? true,
      rawJson: json,
    );
  }
}
