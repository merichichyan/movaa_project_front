import '../repositories/auth_repository.dart';

class VerifyOtpUseCase {
  final AuthRepository repository;

  VerifyOtpUseCase(this.repository);

  Future<bool> call(String contact, String code) {
    return repository.verifyOtp(contact, code);
  }
}
