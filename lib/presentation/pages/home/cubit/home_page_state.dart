import 'package:equatable/equatable.dart';
import '../../../../features/home/domain/entities/category_entity.dart';
import '../../../../features/home/domain/entities/offer_entity.dart';
import '../../../../features/home/domain/entities/salon_entity.dart';
import '../../../../features/home/domain/entities/specialist_entity.dart';

abstract class HomePageState extends Equatable {
  const HomePageState();

  @override
  List<Object?> get props => [];
}

class HomePageInitial extends HomePageState {}

class HomePageLoading extends HomePageState {}

class HomePageLoaded extends HomePageState {
  final List<SalonEntity> salons;
  final List<SpecialistEntity> specialists;
  final List<CategoryEntity> categories;
  final List<OfferEntity> offers;
  final int selectedCategoryIndex;
  final String searchQuery;
  final int currentNavIndex;
  final bool isLoadingSalons;
  final bool isLoadingSpecialists;

  const HomePageLoaded({
    required this.salons,
    required this.specialists,
    required this.categories,
    this.offers = const [],
    this.selectedCategoryIndex = 0,
    this.searchQuery = '',
    this.currentNavIndex = 0,
    this.isLoadingSalons = false,
    this.isLoadingSpecialists = false,
  });

  HomePageLoaded copyWith({
    List<SalonEntity>? salons,
    List<SpecialistEntity>? specialists,
    List<CategoryEntity>? categories,
    List<OfferEntity>? offers,
    int? selectedCategoryIndex,
    String? searchQuery,
    int? currentNavIndex,
    bool? isLoadingSalons,
    bool? isLoadingSpecialists,
  }) {
    return HomePageLoaded(
      salons: salons ?? this.salons,
      specialists: specialists ?? this.specialists,
      categories: categories ?? this.categories,
      offers: offers ?? this.offers,
      selectedCategoryIndex: selectedCategoryIndex ?? this.selectedCategoryIndex,
      searchQuery: searchQuery ?? this.searchQuery,
      currentNavIndex: currentNavIndex ?? this.currentNavIndex,
      isLoadingSalons: isLoadingSalons ?? this.isLoadingSalons,
      isLoadingSpecialists: isLoadingSpecialists ?? this.isLoadingSpecialists,
    );
  }

  @override
  List<Object?> get props => [
        salons,
        specialists,
        categories,
        offers,
        selectedCategoryIndex,
        searchQuery,
        currentNavIndex,
        isLoadingSalons,
        isLoadingSpecialists,
      ];
}

class HomePageError extends HomePageState {
  final String message;

  const HomePageError(this.message);

  @override
  List<Object?> get props => [message];
}
