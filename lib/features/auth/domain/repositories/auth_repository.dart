import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<UserEntity> login(String phone, String password);
  Future<UserEntity> register(String phone, String password, {String? fullName});
  Future<bool> verifyOtp(String contact, String code);
}
