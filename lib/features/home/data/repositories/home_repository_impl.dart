import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/offer_entity.dart';
import '../../domain/entities/salon_entity.dart';
import '../../domain/entities/specialist_entity.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/home_remote_datasource.dart';

class HomeRepositoryImpl implements HomeRepository {
  final HomeRemoteDataSource remoteDataSource;

  HomeRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<SalonEntity>> getSalons() async {
    try {
      return await remoteDataSource.getSalons();
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (_) {
      return [];
    }
  }

  @override
  Future<List<SpecialistEntity>> getSpecialists() async {
    try {
      return await remoteDataSource.getSpecialists();
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (_) {
      return [];
    }
  }

  @override
  Future<List<CategoryEntity>> getCategories() async {
    try {
      return await remoteDataSource.getCategories();
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (_) {
      return [];
    }
  }

  @override
  Future<List<OfferEntity>> getOffers() async {
    try {
      return await remoteDataSource.getOffers();
    } catch (_) {
      return [];
    }
  }
}
