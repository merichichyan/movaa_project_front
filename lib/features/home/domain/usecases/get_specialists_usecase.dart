import '../entities/specialist_entity.dart';
import '../repositories/home_repository.dart';

class GetSpecialistsUseCase {
  final HomeRepository repository;

  GetSpecialistsUseCase(this.repository);

  Future<List<SpecialistEntity>> call() {
    return repository.getSpecialists();
  }
}
