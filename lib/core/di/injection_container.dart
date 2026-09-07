import 'package:get_it/get_it.dart';
import '../../features/auth/data/datasource/remote/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/domain/usecases/register_usecase.dart';
import '../../features/auth/domain/usecases/verify_otp_usecase.dart';

import '../../features/home/data/datasources/home_remote_datasource.dart';
import '../../features/home/data/datasources/booking_remote_datasource.dart';
import '../../features/home/data/repositories/home_repository_impl.dart';
import '../../features/home/domain/repositories/home_repository.dart';
import '../../features/home/domain/usecases/get_categories_usecase.dart';
import '../../features/home/domain/usecases/get_offers_usecase.dart';
import '../../features/home/domain/usecases/get_salons_usecase.dart';
import '../../features/home/domain/usecases/get_specialists_usecase.dart';

import '../../presentation/pages/account_activation/cubit/account_activation_page_cubit.dart';
import '../../presentation/pages/home/cubit/home_page_cubit.dart';
import '../../presentation/pages/login/cubit/login_page_cubit.dart';
import '../../presentation/pages/onboarding/cubit/onboarding_page_cubit.dart';
import '../../presentation/pages/otp/cubit/otp_page_cubit.dart';
import '../../presentation/pages/register/cubit/register_page_cubit.dart';
import '../../presentation/pages/splash/cubit/splash_page_cubit.dart';
import '../network/dio_client.dart';

import '../l10n/language_controller.dart';
import '../services/favorites_service.dart';
import '../services/salon_context_service.dart';

final GetIt sl = GetIt.instance;

Future<void> initDependencies() async {
  // 0. Language Initialization
  await LanguageController.instance.init();

  // 1. Networking (Dio & DioClient)
  sl.registerLazySingleton<DioClient>(() => DioClient());

  // Favorites Service
  final favoritesService = FavoritesService.instance;
  await favoritesService.init();
  sl.registerSingleton<FavoritesService>(favoritesService);

  // Salon Context Service
  final salonContextService = SalonContextService(dioClient: sl());
  sl.registerSingleton<SalonContextService>(salonContextService);

  // 2. ApiService

  // 3. DataSources
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(dioClient: sl()),
  );
  sl.registerLazySingleton<HomeRemoteDataSource>(
    () => HomeRemoteDataSourceImpl(dioClient: sl()),
  );
  sl.registerLazySingleton<BookingRemoteDataSource>(
    () => BookingRemoteDataSourceImpl(dioClient: sl()),
  );

  // 4. Repository Implementations
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<HomeRepository>(
    () => HomeRepositoryImpl(remoteDataSource: sl()),
  );

  // 5. UseCases
  sl.registerLazySingleton<LoginUseCase>(() => LoginUseCase(sl()));
  sl.registerLazySingleton<RegisterUseCase>(() => RegisterUseCase(sl()));
  sl.registerLazySingleton<VerifyOtpUseCase>(() => VerifyOtpUseCase(sl()));

  sl.registerLazySingleton<GetSalonsUseCase>(() => GetSalonsUseCase(sl()));
  sl.registerLazySingleton<GetSpecialistsUseCase>(() => GetSpecialistsUseCase(sl()));
  sl.registerLazySingleton<GetCategoriesUseCase>(() => GetCategoriesUseCase(sl()));
  sl.registerLazySingleton<GetOffersUseCase>(() => GetOffersUseCase(sl()));

  // 6. Page Cubits
  sl.registerFactory<LoginPageCubit>(
    () => LoginPageCubit(loginUseCase: sl()),
  );

  sl.registerFactory<HomePageCubit>(
    () => HomePageCubit(
      getSalonsUseCase: sl(),
      getSpecialistsUseCase: sl(),
      getCategoriesUseCase: sl(),
      getOffersUseCase: sl(),
    ),
  );

  sl.registerFactory<AccountActivationPageCubit>(
    () => AccountActivationPageCubit(authRemoteDataSource: sl()),
  );

  sl.registerFactory<OtpPageCubit>(
    () => OtpPageCubit(verifyOtpUseCase: sl()),
  );

  sl.registerFactory<RegisterPageCubit>(
    () => RegisterPageCubit(registerUseCase: sl()),
  );

  sl.registerFactory<OnboardingPageCubit>(
    () => OnboardingPageCubit(),
  );

  sl.registerFactory<SplashPageCubit>(
    () => SplashPageCubit(),
  );
}
