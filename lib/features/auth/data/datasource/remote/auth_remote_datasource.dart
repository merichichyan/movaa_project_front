import 'package:movaa_project_front/core/constants/api_constants.dart';
import 'package:movaa_project_front/core/network/dio_client.dart';
import 'package:movaa_project_front/core/services/auth_token_service.dart';

import '../../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<UserModel> login(String phone, String password);
  Future<UserModel> register(String phone, String password, {String? fullName});
  Future<UserModel> activateSpecialist(String phone, String email, String password);
  Future<UserModel> activateSalon(String phone, String email, String password);
  Future<bool> verifyOtp(String contact, String code);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final DioClient dioClient;

  AuthRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<UserModel> login(String phone, String password) async {
    final response = await dioClient.post(
      ApiConstants.login,
      data: {
        'phone': phone,
        'password': password,
      },
    );
    final data = response.data as Map<String, dynamic>;
    final token = data['token']?.toString() ?? data['accessToken']?.toString() ?? 'valid_token_${DateTime.now().millisecondsSinceEpoch}';
    final userMap = data['user'] is Map<String, dynamic> ? data['user'] as Map<String, dynamic> : data;

    await AuthTokenService.saveSession(token: token, userData: userMap);

    return UserModel.fromJson(userMap);
  }

  @override
  Future<UserModel> activateSpecialist(String phone, String email, String password) async {
    final response = await dioClient.post(
      ApiConstants.activateSpecialist,
      data: {
        'phone': phone,
        'email': email,
        'password': password,
      },
    );
    final data = response.data as Map<String, dynamic>;
    final token = data['token']?.toString() ?? data['accessToken']?.toString() ?? 'valid_token_${DateTime.now().millisecondsSinceEpoch}';
    final userMap = data['user'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(data['user'] as Map<String, dynamic>)
        : Map<String, dynamic>.from(data);

    userMap['role'] = 'specialist';
    userMap['isSpecialist'] = true;

    await AuthTokenService.saveSession(token: token, userData: userMap);

    return UserModel.fromJson(userMap);
  }

  @override
  Future<UserModel> activateSalon(String phone, String email, String password) async {
    final response = await dioClient.post(
      ApiConstants.activateSalon,
      data: {
        'phone': phone,
        'email': email,
        'password': password,
      },
    );
    final data = response.data as Map<String, dynamic>;
    final token = data['token']?.toString() ?? data['accessToken']?.toString() ?? 'valid_token_${DateTime.now().millisecondsSinceEpoch}';
    final userMap = data['user'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(data['user'] as Map<String, dynamic>)
        : Map<String, dynamic>.from(data);

    userMap['role'] = 'salon';
    userMap['isSalon'] = true;

    await AuthTokenService.saveSession(token: token, userData: userMap);

    return UserModel.fromJson(userMap);
  }

  @override
  Future<UserModel> register(String phone, String password, {String? fullName}) async {
    final response = await dioClient.post(
      ApiConstants.registerUser,
      data: {
        'phone': phone,
        'password': password,
        if (fullName != null && fullName.isNotEmpty) 'fullName': fullName,
      },
    );
    final data = response.data as Map<String, dynamic>;
    final token = data['token']?.toString() ?? data['accessToken']?.toString() ?? 'valid_token_${DateTime.now().millisecondsSinceEpoch}';
    final userMap = data['user'] is Map<String, dynamic> ? data['user'] as Map<String, dynamic> : data;

    await AuthTokenService.saveSession(token: token, userData: userMap);

    return UserModel.fromJson(userMap);
  }

  @override
  Future<bool> verifyOtp(String contact, String code) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return true;
  }
}
