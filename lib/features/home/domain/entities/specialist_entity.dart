import 'package:equatable/equatable.dart';

class SpecialistEntity extends Equatable {
  final String id;
  final String name;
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

  @override
  List<Object?> get props => [
        id,
        name,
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
