import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../features/auth/domain/usecases/login_usecase.dart';
import 'login_page_state.dart';

class LoginPageCubit extends Cubit<LoginPageState> {
  final LoginUseCase loginUseCase;

  LoginPageCubit({required this.loginUseCase}) : super(LoginPageInitial());

  Future<void> login(String emailOrPhone, String password) async {
    emit(LoginPageLoading());
    try {
      final user = await loginUseCase(emailOrPhone, password);
      emit(LoginPageSuccess(user));
    } on Failure catch (f) {
      emit(LoginPageError(f.message));
    } catch (e) {
      emit(LoginPageError(e.toString()));
    }
  }
}
