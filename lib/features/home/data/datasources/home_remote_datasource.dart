import '../../../../core/config/app_environment.dart';
import '../../../../core/network/dio_client.dart';
import '../models/category_model.dart';
import '../models/offer_model.dart';
import '../models/salon_model.dart';
import '../models/specialist_model.dart';

abstract class HomeRemoteDataSource {
  Future<List<SalonModel>> getSalons({bool forceRefresh = false});
  Future<List<SpecialistModel>> getSpecialists({bool forceRefresh = false});
  Future<List<CategoryModel>> getCategories({bool forceRefresh = false});
  Future<List<OfferModel>> getOffers({bool forceRefresh = false});
}

class HomeRemoteDataSourceImpl implements HomeRemoteDataSource {
  final DioClient dioClient;

  List<SalonModel>? _cachedSalons;
  List<SpecialistModel>? _cachedSpecialists;
  List<CategoryModel>? _cachedCategories;
  List<OfferModel>? _cachedOffers;

  DateTime? _lastSalonsFetch;
  DateTime? _lastSpecialistsFetch;
  DateTime? _lastCategoriesFetch;
  DateTime? _lastOffersFetch;

  static const Duration _cacheDuration = Duration(minutes: 3);

  HomeRemoteDataSourceImpl({required this.dioClient});

  bool _isCacheValid(DateTime? lastFetch) {
    if (lastFetch == null) return false;
    return DateTime.now().difference(lastFetch) < _cacheDuration;
  }

  @override
  Future<List<SalonModel>> getSalons({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedSalons != null && _isCacheValid(_lastSalonsFetch)) {
      return _cachedSalons!;
    }
    try {
      final response = await dioClient.get('${AppEnvironment.apiBaseUrl}/salons?activeOnly=true');
      if (response.data is List) {
        _cachedSalons = (response.data as List)
            .map((item) => SalonModel.fromJson(item as Map<String, dynamic>))
            .where((s) => s.isActivated && !s.isBlocked)
            .toList();
        _lastSalonsFetch = DateTime.now();
        return _cachedSalons!;
      }
    } catch (_) {
      if (_cachedSalons != null) return _cachedSalons!;
    }
    return [];
  }

  @override
  Future<List<SpecialistModel>> getSpecialists({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedSpecialists != null && _isCacheValid(_lastSpecialistsFetch)) {
      return _cachedSpecialists!;
    }
    try {
      final response = await dioClient.get('${AppEnvironment.apiBaseUrl}/specialists?activeOnly=true');
      if (response.data is List) {
        _cachedSpecialists = (response.data as List)
            .map((item) => SpecialistModel.fromJson(item as Map<String, dynamic>))
            .where((sp) => sp.isActivated && !sp.isBlocked)
            .toList();
        _lastSpecialistsFetch = DateTime.now();
        return _cachedSpecialists!;
      }
    } catch (_) {
      if (_cachedSpecialists != null) return _cachedSpecialists!;
    }
    return [];
  }

  @override
  Future<List<CategoryModel>> getCategories({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCategories != null && _isCacheValid(_lastCategoriesFetch)) {
      return _cachedCategories!;
    }
    try {
      final response = await dioClient.get('${AppEnvironment.apiBaseUrl}/categories');
      if (response.data is List) {
        _cachedCategories = (response.data as List)
            .map((item) => CategoryModel.fromJson(item as Map<String, dynamic>))
            .toList();
        _lastCategoriesFetch = DateTime.now();
        return _cachedCategories!;
      }
    } catch (_) {
      if (_cachedCategories != null) return _cachedCategories!;
    }
    return [];
  }

  @override
  Future<List<OfferModel>> getOffers({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedOffers != null && _isCacheValid(_lastOffersFetch)) {
      return _cachedOffers!;
    }
    try {
      final response = await dioClient.get('${AppEnvironment.apiBaseUrl}/offers');
      if (response.data is List) {
        _cachedOffers = (response.data as List)
            .map((item) => OfferModel.fromJson(item as Map<String, dynamic>))
            .toList();
        _lastOffersFetch = DateTime.now();
        return _cachedOffers!;
      }
    } catch (_) {
      if (_cachedOffers != null) return _cachedOffers!;
    }
    return [];
  }
}
