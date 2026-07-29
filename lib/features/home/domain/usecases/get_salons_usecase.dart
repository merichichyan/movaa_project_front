import '../entities/salon_entity.dart';
import '../repositories/home_repository.dart';

class GetSalonsUseCase {
  final HomeRepository repository;

  GetSalonsUseCase(this.repository);

  Future<List<SalonEntity>> call() {
    return repository.getSalons();
  }
}
