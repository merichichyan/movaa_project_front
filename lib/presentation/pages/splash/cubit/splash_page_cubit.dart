import 'package:flutter_bloc/flutter_bloc.dart';
import 'splash_page_state.dart';

class SplashPageCubit extends Cubit<SplashPageState> {
  SplashPageCubit() : super(SplashPageInitial());
}
