import 'package:flutter_bloc/flutter_bloc.dart';
import 'onboarding_page_state.dart';

class OnboardingPageCubit extends Cubit<OnboardingPageState> {
  OnboardingPageCubit() : super(OnboardingPageInitial());
}
