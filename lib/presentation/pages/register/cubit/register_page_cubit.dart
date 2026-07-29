import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../features/auth/domain/usecases/register_usecase.dart';
import 'register_page_state.dart';

class RegisterPageCubit extends Cubit<RegisterPageState> {
  final RegisterUseCase registerUseCase;

  RegisterPageCubit({required this.registerUseCase})
      : super(RegisterPageInitial());

  Future<void> register(String phone, String password, {String? fullName}) async {
    emit(RegisterPageLoading());
    try {
      final user = await registerUseCase(phone, password, fullName: fullName);
      emit(RegisterPageSuccess(user));
    } on Failure catch (f) {
      emit(RegisterPageError(f.message));
    } catch (e) {
      emit(RegisterPageError(e.toString()));
    }
  }
}
