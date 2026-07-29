import '../entities/category_entity.dart';
import '../entities/offer_entity.dart';
import '../entities/salon_entity.dart';
import '../entities/specialist_entity.dart';

abstract class HomeRepository {
  Future<List<SalonEntity>> getSalons();
  Future<List<SpecialistEntity>> getSpecialists();
  Future<List<CategoryEntity>> getCategories();
  Future<List<OfferEntity>> getOffers();
}
