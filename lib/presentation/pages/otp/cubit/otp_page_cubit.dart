import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../features/auth/domain/usecases/verify_otp_usecase.dart';
import 'otp_page_state.dart';

class OtpPageCubit extends Cubit<OtpPageState> {
  final VerifyOtpUseCase verifyOtpUseCase;

  OtpPageCubit({required this.verifyOtpUseCase}) : super(OtpPageInitial());

  Future<void> verifyOtp(String contact, String code) async {
    emit(OtpPageLoading());
    try {
      final success = await verifyOtpUseCase(contact, code);
      if (success) {
        emit(OtpPageSuccess());
      } else {
        emit(const OtpPageError('Անվավեր կոդ'));
      }
    } on Failure catch (f) {
      emit(OtpPageError(f.message));
    } catch (e) {
      emit(OtpPageError(e.toString()));
    }
  }
}
