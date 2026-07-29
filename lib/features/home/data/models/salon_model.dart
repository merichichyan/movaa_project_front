import '../../domain/entities/salon_entity.dart';

class SalonModel extends SalonEntity {
  const SalonModel({
    required super.id,
    required super.name,
    super.nameHy,
    super.nameEn,
    super.nameRu,
    super.logoUrl,
    super.rating = 5.0,
    super.reviewCount = 0,
    super.address,
    super.addressHy,
    super.addressEn,
    super.addressRu,
    super.phone,
    super.email,
    super.ownerName,
    super.ownerNameHy,
    super.ownerNameEn,
    super.ownerNameRu,
    super.description,
    super.descriptionHy,
    super.descriptionEn,
    super.descriptionRu,
    super.category,
    super.rawJson = const {},
  });

  factory SalonModel.fromJson(Map<String, dynamic> json) {
    String? getStr(String k1, String k2) => (json[k1] ?? json[k2])?.toString();

    return SalonModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      name: (json['name'] ?? json['Name'] ?? '').toString(),
      nameHy: getStr('nameHy', 'NameHy'),
      nameEn: getStr('nameEn', 'NameEn'),
      nameRu: getStr('nameRu', 'NameRu'),
      logoUrl: getStr('logoUrl', 'LogoUrl'),
      rating: double.tryParse((json['rating'] ?? json['Rating'] ?? 5.0).toString()) ?? 5.0,
      reviewCount: int.tryParse((json['reviewCount'] ?? json['ReviewCount'] ?? 0).toString()) ?? 0,
      address: getStr('address', 'Address'),
      addressHy: getStr('addressHy', 'AddressHy'),
      addressEn: getStr('addressEn', 'AddressEn'),
      addressRu: getStr('addressRu', 'AddressRu'),
      phone: getStr('phone', 'Phone') ?? getStr('phoneNumber', 'PhoneNumber'),
      email: getStr('email', 'Email'),
      ownerName: getStr('ownerName', 'OwnerName') ?? getStr('ownerFullName', 'OwnerFullName'),
      ownerNameHy: getStr('ownerNameHy', 'OwnerNameHy'),
      ownerNameEn: getStr('ownerNameEn', 'OwnerNameEn'),
      ownerNameRu: getStr('ownerNameRu', 'OwnerNameRu'),
      description: getStr('description', 'Description'),
      descriptionHy: getStr('descriptionHy', 'DescriptionHy'),
      descriptionEn: getStr('descriptionEn', 'DescriptionEn'),
      descriptionRu: getStr('descriptionRu', 'DescriptionRu'),
      category: getStr('category', 'Category'),
      rawJson: json,
    );
  }
}
