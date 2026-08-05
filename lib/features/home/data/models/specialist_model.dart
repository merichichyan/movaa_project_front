import '../../domain/entities/specialist_entity.dart';

class SpecialistModel extends SpecialistEntity {
  const SpecialistModel({
    required super.id,
    required super.name,
    super.salonId,
    super.nameHy,
    super.nameEn,
    super.nameRu,
    super.avatarUrl,
    super.rating = 5.0,
    super.reviewCount = 0,
    super.category,
    super.jobTitle,
    super.jobTitleHy,
    super.jobTitleEn,
    super.jobTitleRu,
    super.salonName,
    super.phone,
    super.experienceYears = 0,
    super.workingHours,
    super.bio,
    super.bioHy,
    super.bioEn,
    super.bioRu,
    super.rawJson = const {},
  });

  factory SpecialistModel.fromJson(Map<String, dynamic> json) {
    String? getStr(String k1, String k2) => (json[k1] ?? json[k2])?.toString();

    return SpecialistModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      name: (json['name'] ?? json['Name'] ?? '').toString(),
      salonId: getStr('salonId', 'SalonId'),
      nameHy: getStr('nameHy', 'NameHy'),
      nameEn: getStr('nameEn', 'NameEn'),
      nameRu: getStr('nameRu', 'NameRu'),
      avatarUrl: getStr('avatarUrl', 'AvatarUrl'),
      rating: double.tryParse((json['rating'] ?? json['Rating'] ?? 5.0).toString()) ?? 5.0,
      reviewCount: int.tryParse((json['reviewCount'] ?? json['ReviewCount'] ?? 0).toString()) ?? 0,
      category: getStr('category', 'Category'),
      jobTitle: getStr('jobTitle', 'JobTitle'),
      jobTitleHy: getStr('jobTitleHy', 'JobTitleHy'),
      jobTitleEn: getStr('jobTitleEn', 'JobTitleEn'),
      jobTitleRu: getStr('jobTitleRu', 'JobTitleRu'),
      salonName: getStr('salonName', 'SalonName'),
      phone: getStr('phone', 'Phone'),
      experienceYears: int.tryParse((json['experienceYears'] ?? json['ExperienceYears'] ?? 0).toString()) ?? 0,
      workingHours: getStr('workingHours', 'WorkingHours'),
      bio: getStr('bio', 'Bio'),
      bioHy: getStr('bioHy', 'BioHy'),
      bioEn: getStr('bioEn', 'BioEn'),
      bioRu: getStr('bioRu', 'BioRu'),
      rawJson: json,
    );
  }
}
