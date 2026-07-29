import '../../domain/entities/category_entity.dart';

class CategoryModel extends CategoryEntity {
  const CategoryModel({
    required super.id,
    super.nameHy,
    super.nameEn,
    super.nameRu,
    super.iconName,
    super.isActive = true,
    super.rawJson = const {},
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    String? getStr(String k1, String k2) => (json[k1] ?? json[k2])?.toString();

    return CategoryModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      nameHy: getStr('nameHy', 'NameHy'),
      nameEn: getStr('nameEn', 'NameEn'),
      nameRu: getStr('nameRu', 'NameRu'),
      iconName: getStr('iconName', 'IconName'),
      isActive: json['isActive'] ?? json['IsActive'] ?? true,
      rawJson: json,
    );
  }
}
