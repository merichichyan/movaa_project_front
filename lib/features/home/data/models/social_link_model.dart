import '../../../../core/utils/social_helper.dart';

class SocialLinkModel {
  final String id;
  final String specialistId;
  final SocialPlatform platform;
  final String url;
  final int displayOrder;
  final String? createdAt;
  final String? updatedAt;

  SocialLinkModel({
    required this.id,
    required this.specialistId,
    required this.platform,
    required this.url,
    this.displayOrder = 0,
    this.createdAt,
    this.updatedAt,
  });

  factory SocialLinkModel.fromJson(Map<String, dynamic> json) {
    final rawPlatform = (json['platform'] ?? json['Platform'])?.toString();
    final rawUrl = (json['url'] ?? json['Url'])?.toString() ?? '';
    final platform = SocialHelper.parsePlatform(rawPlatform);

    return SocialLinkModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      specialistId: (json['specialistId'] ?? json['SpecialistId'] ?? '').toString(),
      platform: platform,
      url: rawUrl,
      displayOrder: int.tryParse((json['displayOrder'] ?? json['DisplayOrder'] ?? 0).toString()) ?? 0,
      createdAt: (json['createdAt'] ?? json['CreatedAt'])?.toString(),
      updatedAt: (json['updatedAt'] ?? json['UpdatedAt'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'specialistId': specialistId,
      'platform': SocialHelper.platformToString(platform),
      'url': url,
      'displayOrder': displayOrder,
    };
  }
}
