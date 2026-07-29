import '../../../../core/config/app_environment.dart';
import '../../../../core/network/dio_client.dart';
import '../models/category_model.dart';
import '../models/offer_model.dart';
import '../models/salon_model.dart';
import '../models/specialist_model.dart';

abstract class HomeRemoteDataSource {
  Future<List<SalonModel>> getSalons();
  Future<List<SpecialistModel>> getSpecialists();
  Future<List<CategoryModel>> getCategories();
  Future<List<OfferModel>> getOffers();
}

class HomeRemoteDataSourceImpl implements HomeRemoteDataSource {
  final DioClient dioClient;

  HomeRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<List<SalonModel>> getSalons() async {
    final response = await dioClient.get('${AppEnvironment.apiBaseUrl}/salons');
    if (response.data is List) {
      return (response.data as List)
          .map((item) => SalonModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<List<SpecialistModel>> getSpecialists() async {
    final response = await dioClient.get('${AppEnvironment.apiBaseUrl}/specialists');
    if (response.data is List) {
      return (response.data as List)
          .map((item) => SpecialistModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    final response = await dioClient.get('${AppEnvironment.apiBaseUrl}/categories');
    if (response.data is List) {
      return (response.data as List)
          .map((item) => CategoryModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<List<OfferModel>> getOffers() async {
    try {
      final response = await dioClient.get('${AppEnvironment.apiBaseUrl}/offers');
      if (response.data is List) {
        return (response.data as List)
            .map((item) => OfferModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }
}
