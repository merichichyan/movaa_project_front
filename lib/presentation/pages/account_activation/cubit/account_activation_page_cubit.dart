import 'package:flutter_bloc/flutter_bloc.dart';
import 'account_activation_page_state.dart';

class AccountActivationPageCubit extends Cubit<AccountActivationPageState> {
  AccountActivationPageCubit() : super(AccountActivationPageInitial());

  Future<void> activateAccount(String email, String password) async {
    emit(AccountActivationPageLoading());
    try {
      await Future.delayed(const Duration(milliseconds: 1000));
      emit(AccountActivationPageSuccess());
    } catch (e) {
      emit(AccountActivationPageError(e.toString()));
    }
  }
}
