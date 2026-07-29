import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../features/home/domain/usecases/get_categories_usecase.dart';
import '../../../../features/home/domain/usecases/get_offers_usecase.dart';
import '../../../../features/home/domain/usecases/get_salons_usecase.dart';
import '../../../../features/home/domain/usecases/get_specialists_usecase.dart';
import 'home_page_state.dart';

class HomePageCubit extends Cubit<HomePageState> {
  final GetSalonsUseCase getSalonsUseCase;
  final GetSpecialistsUseCase getSpecialistsUseCase;
  final GetCategoriesUseCase getCategoriesUseCase;
  final GetOffersUseCase getOffersUseCase;

  HomePageCubit({
    required this.getSalonsUseCase,
    required this.getSpecialistsUseCase,
    required this.getCategoriesUseCase,
    required this.getOffersUseCase,
  }) : super(HomePageInitial());

  Future<void> fetchHomeData() async {
    final currentState = state;
    if (currentState is! HomePageLoaded) {
      emit(HomePageLoading());
    }

    try {
      final results = await Future.wait([
        getSalonsUseCase(),
        getSpecialistsUseCase(),
        getCategoriesUseCase(),
        getOffersUseCase(),
      ]);

      final salons = results[0].cast<dynamic>();
      final specialists = results[1].cast<dynamic>();
      final categories = results[2].cast<dynamic>();
      final offers = results[3].cast<dynamic>();

      emit(HomePageLoaded(
        salons: List.from(salons),
        specialists: List.from(specialists),
        categories: List.from(categories),
        offers: List.from(offers),
        selectedCategoryIndex: currentState is HomePageLoaded ? currentState.selectedCategoryIndex : 0,
        searchQuery: currentState is HomePageLoaded ? currentState.searchQuery : '',
        currentNavIndex: currentState is HomePageLoaded ? currentState.currentNavIndex : 0,
        isLoadingSalons: false,
        isLoadingSpecialists: false,
      ));
    } catch (e) {
      if (currentState is! HomePageLoaded) {
        emit(HomePageError(e.toString()));
      }
    }
  }

  void selectCategory(int index) {
    if (state is HomePageLoaded) {
      emit((state as HomePageLoaded).copyWith(selectedCategoryIndex: index));
    }
  }

  void updateSearchQuery(String query) {
    if (state is HomePageLoaded) {
      emit((state as HomePageLoaded).copyWith(searchQuery: query));
    }
  }

  void changeNavIndex(int index) {
    if (state is HomePageLoaded) {
      emit((state as HomePageLoaded).copyWith(currentNavIndex: index));
    }
  }
}
