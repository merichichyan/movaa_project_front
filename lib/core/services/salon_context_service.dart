import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../network/dio_client.dart';
import 'auth_token_service.dart';

class SalonContextService extends ChangeNotifier {
  static const String _cacheKey = 'movaa_salon_context_cache';

  final DioClient dioClient;

  String _salonId = '';
  String _salonName = 'Արևիկ գեղեցկության սրահ';
  List<Map<String, dynamic>> _branches = [];
  List<Map<String, dynamic>> _specialists = [];
  bool _isLoading = false;
  bool _isInitialized = false;
  Future<void>? _initFuture;

  SalonContextService({required this.dioClient});

  String get salonId => _salonId;
  String get salonName => _salonName;
  List<Map<String, dynamic>> get branches => List.unmodifiable(_branches);
  List<Map<String, dynamic>> get specialists => List.unmodifiable(_specialists);
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;

  /// Main initialization - loads instantly from local cache, then updates from backend asynchronously
  Future<void> initContext({bool forceRefresh = false}) async {
    if (_isInitialized && !forceRefresh) return;
    if (_initFuture != null && !forceRefresh) return _initFuture;

    _initFuture = _doInitContext(forceRefresh: forceRefresh);
    try {
      await _initFuture;
    } finally {
      _initFuture = null;
    }
  }

  Future<void> _doInitContext({bool forceRefresh = false}) async {
    // 1. Instant load from local cache (0ms)
    await _loadFromLocalCache();

    // 2. Fetch fresh graph from backend in background
    await refreshFromBackend();

    _isInitialized = true;
  }

  /// Load cached JSON state from SharedPreferences
  Future<void> _loadFromLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedStr = prefs.getString(_cacheKey);
      if (cachedStr != null && cachedStr.isNotEmpty) {
        final data = jsonDecode(cachedStr) as Map<String, dynamic>;
        _salonId = (data['salonId'] ?? data['id'] ?? _salonId).toString();
        _salonName = (data['salonName'] ?? data['name'] ?? _salonName).toString();

        if (data['branches'] is List) {
          _branches = List<Map<String, dynamic>>.from(data['branches']);
        }
        if (data['specialists'] is List) {
          _specialists = _filterSpecialists(data['specialists'] as List);
        }
        notifyListeners();
      }
    } catch (e) {
      debugPrint('SalonContextService: Cache load error: $e');
    }
  }

  /// Persist current state to SharedPreferences
  Future<void> _saveToLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = {
        'salonId': _salonId,
        'salonName': _salonName,
        'branches': _branches,
        'specialists': _specialists,
        'updatedAt': DateTime.now().toIso8601String(),
      };
      await prefs.setString(_cacheKey, jsonEncode(data));
    } catch (e) {
      debugPrint('SalonContextService: Cache save error: $e');
    }
  }

  /// Fetch full graph from backend (Stale-While-Revalidate pattern)
  Future<void> refreshFromBackend() async {
    _isLoading = true;
    notifyListeners();

    try {
      final userData = await AuthTokenService.getUserData();
      if (userData != null) {
        final candidateId = (userData['salonId'] ?? userData['organizationId'] ?? userData['id'] ?? '').toString();
        if (candidateId.isNotEmpty) {
          _salonId = candidateId;
        }
        final candidateName = (userData['name'] ?? userData['fullName'] ?? userData['organizationName'] ?? '').toString();
        if (candidateName.isNotEmpty) {
          _salonName = candidateName;
        }
      }

      Options? options;
      final token = await AuthTokenService.getToken();
      if (token != null && token.isNotEmpty) {
        options = Options(headers: {'Authorization': 'Bearer $token'});
      }

      // Try unified context endpoint first
      if (_salonId.isNotEmpty) {
        try {
          final res = await dioClient.get('/organizations/$_salonId/context', options: options);
          if (res.statusCode == 200 && res.data is Map) {
            _parseAndPopulateContext(Map<String, dynamic>.from(res.data));
            await _saveToLocalCache();
            _isLoading = false;
            notifyListeners();
            return;
          }
        } catch (_) {}

        try {
          final res = await dioClient.get('/salons/$_salonId/context', options: options);
          if (res.statusCode == 200 && res.data is Map) {
            _parseAndPopulateContext(Map<String, dynamic>.from(res.data));
            await _saveToLocalCache();
            _isLoading = false;
            notifyListeners();
            return;
          }
        } catch (_) {}
      }

      // Fallback 1: Fetch branches & specialists separately
      List<Map<String, dynamic>> fetchedBranches = [];
      if (_salonId.isNotEmpty) {
        try {
          final res = await dioClient.get('/organizations/$_salonId/branches', options: options);
          if (res.statusCode == 200 && res.data is List && (res.data as List).isNotEmpty) {
            fetchedBranches = List<Map<String, dynamic>>.from(res.data);
          }
        } catch (_) {}

        if (fetchedBranches.isEmpty) {
          try {
            final res = await dioClient.get('/salons/$_salonId/branches', options: options);
            if (res.statusCode == 200 && res.data is List && (res.data as List).isNotEmpty) {
              fetchedBranches = List<Map<String, dynamic>>.from(res.data);
            }
          } catch (_) {}
        }

        if (fetchedBranches.isEmpty) {
          try {
            final res = await dioClient.get('/branches', queryParameters: {'organizationId': _salonId}, options: options);
            if (res.statusCode == 200 && res.data is List && (res.data as List).isNotEmpty) {
              fetchedBranches = List<Map<String, dynamic>>.from(res.data);
            }
          } catch (_) {}
        }

        if (fetchedBranches.isEmpty) {
          try {
            final res = await dioClient.get('/branches', queryParameters: {'salonId': _salonId}, options: options);
            if (res.statusCode == 200 && res.data is List && (res.data as List).isNotEmpty) {
              fetchedBranches = List<Map<String, dynamic>>.from(res.data);
            }
          } catch (_) {}
        }
      }

      if (fetchedBranches.isEmpty) {
        try {
          final res = await dioClient.get('/branches', options: options);
          if (res.statusCode == 200 && res.data is List && (res.data as List).isNotEmpty) {
            final all = List<Map<String, dynamic>>.from(res.data);
            if (_salonId.isNotEmpty) {
              final matching = all.where((b) {
                final orgId = (b['organizationId'] ?? b['salonId'] ?? b['OrganizationId'] ?? b['SalonId'] ?? '').toString();
                return orgId == _salonId;
              }).toList();
              fetchedBranches = matching.isNotEmpty ? matching : all;
            } else {
              fetchedBranches = all;
            }
          }
        } catch (_) {}
      }

      if (fetchedBranches.isNotEmpty) {
        _branches = fetchedBranches;
        final realOrgId = fetchedBranches.first['organizationId']?.toString() ?? fetchedBranches.first['salonId']?.toString();
        if (realOrgId != null && realOrgId.isNotEmpty) {
          _salonId = realOrgId;
        }
      }

      // Fetch specialists
      try {
        final queryParams = <String, dynamic>{'activeOnly': false};
        if (_salonId.isNotEmpty) queryParams['salonId'] = _salonId;
        if (_salonName.isNotEmpty) queryParams['salonName'] = _salonName;

        final res = await dioClient.get('/specialists', queryParameters: queryParams, options: options);
        if (res.statusCode == 200 && res.data is List) {
          _specialists = _filterSpecialists(res.data as List);
        }
      } catch (_) {}

      await _saveToLocalCache();
    } catch (e) {
      debugPrint('SalonContextService: refreshFromBackend error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _parseAndPopulateContext(Map<String, dynamic> data) {
    if (data['salon'] is Map) {
      final s = Map<String, dynamic>.from(data['salon']);
      _salonId = (s['id'] ?? s['organizationId'] ?? _salonId).toString();
      _salonName = (s['name'] ?? _salonName).toString();
    }

    if (data['branches'] is List) {
      _branches = List<Map<String, dynamic>>.from(data['branches']);
    }

    if (data['specialists'] is List) {
      _specialists = _filterSpecialists(data['specialists'] as List);
    }
  }

  List<Map<String, dynamic>> _filterSpecialists(List<dynamic> rawList) {
    final list = rawList.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    return list.where((sp) => _belongsToCurrentSalon(sp)).toList();
  }

  bool _belongsToCurrentSalon(Map<String, dynamic> sp) {
    final spRole = (sp['role'] ?? sp['Role'] ?? '').toString().toLowerCase();
    final isSalonFlag = (sp['isSalon'] ?? sp['IsSalon'] ?? false) == true || spRole == 'salon' || spRole == 'organization';
    final spId = (sp['id'] ?? sp['Id'] ?? '').toString();

    // Exclude ONLY if explicitly flagged as salon/organization account
    if (isSalonFlag) return false;
    if (_salonId.isNotEmpty && isSalonFlag && spId == _salonId) return false;

    // Collect all associated IDs and Names (salons, organizations, branches, workplaces)
    final Set<String> associatedIds = {};
    final Set<String> associatedNames = {};

    void addInfo(dynamic id, dynamic name) {
      if (id != null && id.toString().isNotEmpty) {
        associatedIds.add(id.toString());
      }
      if (name != null && name.toString().isNotEmpty) {
        final str = name.toString();
        if (str.contains(',')) {
          for (final part in str.split(',')) {
            final trimmed = part.trim();
            if (trimmed.isNotEmpty) associatedNames.add(trimmed.toLowerCase());
          }
        } else {
          associatedNames.add(str.toLowerCase());
        }
      }
    }

    // Direct salon & branch fields
    addInfo(
      sp['salonId'] ?? sp['SalonId'] ?? sp['organizationId'] ?? sp['OrganizationId'],
      sp['salonName'] ?? sp['SalonName'] ?? sp['salon'] ?? sp['organizationName'],
    );
    addInfo(
      sp['branchId'] ?? sp['BranchId'] ?? sp['SalonBranchId'],
      sp['branchName'] ?? sp['BranchName'],
    );

    // List of salonIds, organizationIds, branchIds
    final rawIds = sp['salonIds'] ?? sp['SalonIds'] ?? sp['branchIds'] ?? sp['BranchIds'] ?? sp['organizationIds'];
    if (rawIds is List) {
      for (final id in rawIds) {
        if (id != null && id.toString().isNotEmpty) associatedIds.add(id.toString());
      }
    }

    // List of salonNames / branchNames
    final rawNames = sp['salonNames'] ?? sp['SalonNames'] ?? sp['branchNames'] ?? sp['BranchNames'];
    if (rawNames is List) {
      for (final n in rawNames) {
        if (n != null && n.toString().isNotEmpty) associatedNames.add(n.toString().toLowerCase());
      }
    }

    // Workplaces / Salons / Branches list or JSON string
    dynamic workplaces = sp['workplaces'] ?? sp['Workplaces'] ?? sp['salons'] ?? sp['Salons'] ?? sp['branches'] ?? sp['Branches'];
    if (workplaces is String && workplaces.isNotEmpty && workplaces != '[]') {
      try {
        workplaces = jsonDecode(workplaces);
      } catch (_) {}
    }
    if (workplaces is List) {
      for (final wp in workplaces) {
        if (wp is Map) {
          addInfo(
            wp['salonId'] ?? wp['SalonId'] ?? wp['organizationId'] ?? wp['branchId'] ?? wp['id'],
            wp['salonName'] ?? wp['SalonName'] ?? wp['organizationName'] ?? wp['branchName'] ?? wp['name'],
          );
        } else if (wp is String) {
          associatedNames.add(wp.toLowerCase());
        }
      }
    }

    // Always include any non-salon specialist returned for this salon context
    return true;
  }

  /// Get Specialists assigned to a specific branch
  List<Map<String, dynamic>> getSpecialistsForBranch(String branchId) {
    if (branchId == 'all' || branchId.isEmpty) {
      return _specialists;
    }
    return _specialists.where((s) {
      final bId = s['branchId']?.toString();
      final bIds = (s['branchIds'] as List?)?.map((e) => e.toString()).toList() ?? [];
      return bId == branchId || bIds.contains(branchId);
    }).toList();
  }

  /// Add a new branch and sync local state + persistent cache
  Future<Map<String, dynamic>?> addBranch(Map<String, dynamic> payload) async {
    Options? options;
    final token = await AuthTokenService.getToken();
    if (token != null && token.isNotEmpty) {
      options = Options(headers: {'Authorization': 'Bearer $token'});
    }

    String targetId = _salonId;
    if (targetId.isEmpty && _branches.isNotEmpty) {
      targetId = _branches.first['organizationId']?.toString() ?? '';
    }

    Map<String, dynamic>? created;
    List<Future<Response> Function()> postAttempts = [];
    if (targetId.isNotEmpty) {
      postAttempts.add(() => dioClient.post('/organizations/$targetId/branches', data: payload, options: options));
      postAttempts.add(() => dioClient.post('/salons/$targetId/branches', data: payload, options: options));
      postAttempts.add(() => dioClient.post('/branches', queryParameters: {'organizationId': targetId}, data: payload, options: options));
    }
    postAttempts.add(() => dioClient.post('/branches', data: payload, options: options));

    for (final attempt in postAttempts) {
      try {
        final res = await attempt();
        if ((res.statusCode == 200 || res.statusCode == 201) && res.data != null) {
          if (res.data is Map) {
            created = Map<String, dynamic>.from(res.data);
          } else if (res.data is List && (res.data as List).isNotEmpty) {
            created = Map<String, dynamic>.from(res.data[0]);
          }
          if (created != null) break;
        }
      } catch (e) {
        debugPrint('addBranch attempt error: $e');
      }
    }

    if (created != null) {
      final isMain = created['isMain'] == true;
      if (isMain) {
        for (var b in _branches) {
          b['isMain'] = false;
        }
      }
      _branches.insert(0, created);
      await _saveToLocalCache();
      notifyListeners();
    }

    return created;
  }

  /// Update an existing branch and sync local state + persistent cache
  Future<Map<String, dynamic>?> updateBranch(String branchId, Map<String, dynamic> payload) async {
    Options? options;
    final token = await AuthTokenService.getToken();
    if (token != null && token.isNotEmpty) {
      options = Options(headers: {'Authorization': 'Bearer $token'});
    }

    Map<String, dynamic>? updated;
    List<String> endpoints = [];
    if (_salonId.isNotEmpty) {
      endpoints.add('/organizations/$_salonId/branches/$branchId');
      endpoints.add('/salons/$_salonId/branches/$branchId');
    }
    endpoints.add('/branches/$branchId');

    for (final endpoint in endpoints) {
      try {
        final res = await dioClient.put(endpoint, data: payload, options: options);
        if (res.statusCode == 200 && res.data != null && res.data is Map) {
          updated = Map<String, dynamic>.from(res.data);
          break;
        }
      } catch (e) {
        debugPrint('updateBranch endpoint error: $e');
      }
    }

    if (updated != null) {
      final idx = _branches.indexWhere((b) => b['id']?.toString() == branchId);
      if (idx != -1) {
        _branches[idx] = updated;
        await _saveToLocalCache();
        notifyListeners();
      }
    }

    return updated;
  }

  /// Delete a branch and sync local state + persistent cache
  Future<bool> deleteBranch(String branchId) async {
    Options? options;
    final token = await AuthTokenService.getToken();
    if (token != null && token.isNotEmpty) {
      options = Options(headers: {'Authorization': 'Bearer $token'});
    }

    bool success = false;
    List<String> endpoints = [];
    if (_salonId.isNotEmpty) {
      endpoints.add('/organizations/$_salonId/branches/$branchId');
      endpoints.add('/salons/$_salonId/branches/$branchId');
    }
    endpoints.add('/branches/$branchId');

    for (final endpoint in endpoints) {
      try {
        final res = await dioClient.delete(endpoint, options: options);
        if (res.statusCode == 200 || res.statusCode == 204) {
          success = true;
          break;
        }
      } catch (e) {
        debugPrint('deleteBranch endpoint error: $e');
      }
    }

    if (success) {
      _branches.removeWhere((b) => b['id']?.toString() == branchId);
      await _saveToLocalCache();
      notifyListeners();
    }

    return success;
  }
}
