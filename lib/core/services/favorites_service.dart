import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import 'auth_token_service.dart';
import '../di/injection_container.dart';
import '../network/dio_client.dart';

class FavoritesService extends ChangeNotifier {
  static final FavoritesService instance = FavoritesService._internal();

  factory FavoritesService() {
    return instance;
  }

  FavoritesService._internal();

  SharedPreferences? _prefs;
  final Set<String> _favoriteSalonIds = {};
  final Set<String> _favoriteSpecialistIds = {};

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await loadUserFavorites();
  }

  Future<void> loadUserFavorites() async {
    _prefs ??= await SharedPreferences.getInstance();
    
    _favoriteSalonIds.clear();
    _favoriteSpecialistIds.clear();

    final userData = await AuthTokenService.getUserData();
    if (userData != null) {
      final role = (userData['role'] ?? '').toString().toLowerCase();
      if (role == 'salon' || role == 'organization' || role == 'specialist' || userData['isSalon'] == true || userData['isSpecialist'] == true) {
        notifyListeners();
        return;
      }
    }

    final userId = userData?['id']?.toString() ?? userData?['userId']?.toString() ?? '';

    final String salonKey = userId.isNotEmpty ? 'favorite_salon_ids_$userId' : 'favorite_salon_ids';
    final String specialistKey = userId.isNotEmpty ? 'favorite_specialist_ids_$userId' : 'favorite_specialist_ids';

    // 1. Load from local cache first for instant feedback
    final salonIds = _prefs?.getStringList(salonKey) ?? [];
    _favoriteSalonIds.addAll(salonIds);

    final specialistIds = _prefs?.getStringList(specialistKey) ?? [];
    _favoriteSpecialistIds.addAll(specialistIds);

    notifyListeners();

    // 2. If logged in, fetch from remote database & update cache
    final token = await AuthTokenService.getToken();
    if (token != null && token.isNotEmpty && userId.isNotEmpty) {
      try {
        final response = await sl<DioClient>().get(
          '/favorites',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
        if (response.statusCode == 200 && response.data != null) {
          final data = response.data as Map<String, dynamic>;
          final remoteSalons = (data['salons'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [];
          final remoteSpecialists = (data['specialists'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [];

          _favoriteSalonIds.clear();
          _favoriteSalonIds.addAll(remoteSalons);
          await _prefs?.setStringList(salonKey, remoteSalons);

          _favoriteSpecialistIds.clear();
          _favoriteSpecialistIds.addAll(remoteSpecialists);
          await _prefs?.setStringList(specialistKey, remoteSpecialists);

          notifyListeners();
        }
      } catch (e) {
        // Fall back silently to local cache on network error
        debugPrint('Failed to sync favorites from remote db: $e');
      }
    }
  }

  bool isSalonFavorite(String id) {
    return _favoriteSalonIds.contains(id);
  }

  bool isSpecialistFavorite(String id) {
    return _favoriteSpecialistIds.contains(id);
  }

  Future<void> toggleSalonFavorite(String id) async {
    _prefs ??= await SharedPreferences.getInstance();
    final userData = await AuthTokenService.getUserData();
    final userId = userData?['id']?.toString() ?? userData?['userId']?.toString() ?? '';
    final String salonKey = userId.isNotEmpty ? 'favorite_salon_ids_$userId' : 'favorite_salon_ids';

    // 1. Update local cache immediately
    if (_favoriteSalonIds.contains(id)) {
      _favoriteSalonIds.remove(id);
    } else {
      _favoriteSalonIds.add(id);
    }
    notifyListeners();
    await _prefs?.setStringList(salonKey, _favoriteSalonIds.toList());

    // 2. Sync to remote DB in background
    final token = await AuthTokenService.getToken();
    if (token != null && token.isNotEmpty && userId.isNotEmpty) {
      try {
        await sl<DioClient>().post(
          '/favorites/toggle',
          data: {'targetId': id, 'type': 'salon'},
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
      } catch (e) {
        debugPrint('Failed to sync toggleSalonFavorite to remote db: $e');
      }
    }
  }

  Future<void> toggleSpecialistFavorite(String id) async {
    _prefs ??= await SharedPreferences.getInstance();
    final userData = await AuthTokenService.getUserData();
    final userId = userData?['id']?.toString() ?? userData?['userId']?.toString() ?? '';
    final String specialistKey = userId.isNotEmpty ? 'favorite_specialist_ids_$userId' : 'favorite_specialist_ids';

    // 1. Update local cache immediately
    if (_favoriteSpecialistIds.contains(id)) {
      _favoriteSpecialistIds.remove(id);
    } else {
      _favoriteSpecialistIds.add(id);
    }
    notifyListeners();
    await _prefs?.setStringList(specialistKey, _favoriteSpecialistIds.toList());

    // 2. Sync to remote DB in background
    final token = await AuthTokenService.getToken();
    if (token != null && token.isNotEmpty && userId.isNotEmpty) {
      try {
        await sl<DioClient>().post(
          '/favorites/toggle',
          data: {'targetId': id, 'type': 'specialist'},
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
      } catch (e) {
        debugPrint('Failed to sync toggleSpecialistFavorite to remote db: $e');
      }
    }
  }

  Future<void> clearFavorites(String userId) async {
    _prefs ??= await SharedPreferences.getInstance();

    final String salonKey = userId.isNotEmpty ? 'favorite_salon_ids_$userId' : 'favorite_salon_ids';
    final String specialistKey = userId.isNotEmpty ? 'favorite_specialist_ids_$userId' : 'favorite_specialist_ids';

    await _prefs?.remove(salonKey);
    await _prefs?.remove(specialistKey);

    _favoriteSalonIds.clear();
    _favoriteSpecialistIds.clear();
    notifyListeners();
  }

  Set<String> get favoriteSalonIds => _favoriteSalonIds;
  Set<String> get favoriteSpecialistIds => _favoriteSpecialistIds;
}
