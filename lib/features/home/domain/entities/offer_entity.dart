import 'package:equatable/equatable.dart';

class OfferEntity extends Equatable {
  final String id;
  final String title;
  final String? titleHy;
  final String? titleEn;
  final String? titleRu;

  final String subtitle;
  final String? subtitleHy;
  final String? subtitleEn;
  final String? subtitleRu;

  final String badgeText;
  final String? badgeTextHy;
  final String? badgeTextEn;
  final String? badgeTextRu;

  final double? discountPercent;
  final String? salonId;
  final String? salonName;
  final String? specialistId;
  final String? specialistName;
  final String? imageUrl;
  final String? validUntil;
  final int orderIndex;
  final bool isActive;
  final Map<String, dynamic> rawJson;

  const OfferEntity({
    required this.id,
    required this.title,
    this.titleHy,
    this.titleEn,
    this.titleRu,
    required this.subtitle,
    this.subtitleHy,
    this.subtitleEn,
    this.subtitleRu,
    this.badgeText = 'SPECIAL OFFER',
    this.badgeTextHy,
    this.badgeTextEn,
    this.badgeTextRu,
    this.discountPercent,
    this.salonId,
    this.salonName,
    this.specialistId,
    this.specialistName,
    this.imageUrl,
    this.validUntil,
    this.orderIndex = 0,
    this.isActive = true,
    this.rawJson = const {},
  });

  @override
  List<Object?> get props => [
        id,
        title,
        titleHy,
        titleEn,
        titleRu,
        subtitle,
        subtitleHy,
        subtitleEn,
        subtitleRu,
        badgeText,
        discountPercent,
        salonId,
        specialistId,
        isActive,
      ];
}
