import '../entities/offer_entity.dart';
import '../repositories/home_repository.dart';

class GetOffersUseCase {
  final HomeRepository repository;

  GetOffersUseCase(this.repository);

  Future<List<OfferEntity>> call() async {
    return repository.getOffers();
  }
}
