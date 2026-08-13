import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../features/auth/data/datasource/remote/auth_remote_datasource.dart';
import 'account_activation_page_state.dart';

class AccountActivationPageCubit extends Cubit<AccountActivationPageState> {
  final AuthRemoteDataSource authRemoteDataSource;

  AccountActivationPageCubit({required this.authRemoteDataSource})
      : super(AccountActivationPageInitial());

  Future<void> activateAccount({
    required String phone,
    required String email,
    required String password,
    bool isSalon = false,
  }) async {
    emit(AccountActivationPageLoading());
    try {
      if (isSalon) {
        await authRemoteDataSource.activateSalon(phone, email, password);
      } else {
        await authRemoteDataSource.activateSpecialist(phone, email, password);
      }
      emit(AccountActivationPageSuccess());
    } catch (e) {
      final msg = e.toString().contains('message')
          ? e.toString()
          : 'Ակտիվացման սխալ: Խնդրում ենք ստուգել տվյալները կամ կապ հաստատել ադմինիստրատորի հետ:';
      emit(AccountActivationPageError(msg));
    }
  }
}
