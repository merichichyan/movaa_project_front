import 'package:equatable/equatable.dart';

class CategoryEntity extends Equatable {
  final String id;
  final String? nameHy;
  final String? nameEn;
  final String? nameRu;
  final String? iconName;
  final bool isActive;
  final Map<String, dynamic> rawJson;

  const CategoryEntity({
    required this.id,
    this.nameHy,
    this.nameEn,
    this.nameRu,
    this.iconName,
    this.isActive = true,
    this.rawJson = const {},
  });

  @override
  List<Object?> get props => [id, nameHy, nameEn, nameRu, iconName, isActive];
}
