import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/auth_token_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../features/home/data/datasources/home_remote_datasource.dart';
import '../../../features/home/data/models/specialist_model.dart';

class SpecialistServicesPage extends StatefulWidget {
  const SpecialistServicesPage({super.key});

  @override
  State<SpecialistServicesPage> createState() => _SpecialistServicesPageState();
}

class _SpecialistServicesPageState extends State<SpecialistServicesPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  SpecialistModel? _currentSpecialist;
  List<Map<String, dynamic>> _services = [];
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    LanguageController.instance.addListener(_onLanguageChanged);
    _loadSpecialistData();
  }

  @override
  void dispose() {
    LanguageController.instance.removeListener(_onLanguageChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  String _tr(String hy, String en, String ru) {
    final lang = LanguageController.instance.currentLanguageCode;
    if (lang == 'en') return en;
    if (lang == 'ru') return ru;
    return hy;
  }

  Future<void> _loadSpecialistData() async {
    setState(() => _isLoading = true);
    try {
      final userData = await AuthTokenService.getUserData();
      if (userData != null) {
        final userId = (userData['specialistId'] ?? userData['id'] ?? userData['userId'] ?? '').toString().trim().toLowerCase();
        final phone = (userData['phone'] ?? '').toString();
        final email = (userData['email'] ?? '').toString().trim().toLowerCase();
        final userPhoneClean = phone.replaceAll(RegExp(r'\D'), '');

        var specialists = await sl<HomeRemoteDataSource>().getSpecialists(forceRefresh: true);
        if (specialists.isEmpty) {
          try {
            final res = await sl<DioClient>().instance.get('/specialists', queryParameters: {'activeOnly': false});
            if (res.data is List) {
              specialists = (res.data as List).map((i) => SpecialistModel.fromJson(i as Map<String, dynamic>)).toList();
            }
          } catch (_) {}
        }

        SpecialistModel? match;
        for (final sp in specialists) {
          final spId = sp.id.toString().trim().toLowerCase();
          final spPhoneClean = (sp.phone ?? '').replaceAll(RegExp(r'\D'), '');
          final spEmailClean = (sp.rawJson['email'] ?? '').toString().trim().toLowerCase();
          final spUserId = (sp.rawJson['userId'] ?? '').toString().trim().toLowerCase();

          final bool idMatch = userId.isNotEmpty && (spId == userId || spUserId == userId);
          final bool emailMatch = email.isNotEmpty && spEmailClean == email;
          final bool phoneMatch = userPhoneClean.isNotEmpty && spPhoneClean.isNotEmpty &&
              (spPhoneClean.contains(userPhoneClean) || userPhoneClean.contains(spPhoneClean) ||
               (userPhoneClean.length >= 8 && spPhoneClean.length >= 8 &&
                userPhoneClean.substring(userPhoneClean.length - 8) == spPhoneClean.substring(spPhoneClean.length - 8)));

          if (idMatch || emailMatch || phoneMatch) {
            match = sp;
            break;
          }
        }

        if (match != null) {
          _currentSpecialist = match;
        } else {
          final fallbackId = userId.isNotEmpty ? userId : 'temp_${DateTime.now().millisecondsSinceEpoch}';
          _currentSpecialist = SpecialistModel(
            id: fallbackId,
            name: (userData['name'] ?? userData['fullName'] ?? userData['email']?.toString().split('@').first ?? 'Մասնագետ').toString(),
            category: (userData['category'] ?? 'Վարսահարդարում').toString(),
            phone: phone,
            jobTitle: (userData['jobTitle'] ?? userData['category'] ?? 'Մասնագետ').toString(),
            rating: 5.0,
            reviewCount: 0,
            avatarUrl: (userData['avatarUrl'] ?? '').toString(),
            salonName: (userData['salonName'] ?? '').toString(),
            bio: (userData['bio'] ?? '').toString(),
            experienceYears: int.tryParse(userData['experienceYears']?.toString() ?? '0') ?? 0,
            workingHours: (userData['workingHours'] ?? '').toString(),
            rawJson: userData,
          );
        }

        if (_currentSpecialist != null) {
          final jsonStr = _currentSpecialist!.rawJson['servicesJson'] ?? _currentSpecialist!.rawJson['ServicesJson'];
          if (jsonStr != null && jsonStr.toString().trim().isNotEmpty && jsonStr.toString() != '[]') {
            try {
              _services = List<Map<String, dynamic>>.from(jsonDecode(jsonStr.toString()));
            } catch (_) {
              _services = [];
            }
          } else {
            _services = [];
          }

          await _loadOffers();
        }
      }
    } catch (e) {
      debugPrint('Failed to load specialist services: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadOffers() async {
    if (_currentSpecialist == null) return;
    try {
      final specId = _currentSpecialist!.id;
      final response = await sl<DioClient>().instance.get(
        '/offers',
        queryParameters: {
          'activeOnly': false,
          if (!specId.startsWith('temp_')) 'specialistId': specId,
        },
      );
      if (response.data is List) {
        setState(() {
        });
      }
    } catch (e) {
      debugPrint('Failed to load offers: $e');
    }
  }

  String _formatErrorMessage(dynamic error) {
    if (error is DioException) {
      if (error.response?.statusCode == 404) {
        return 'Մասնագետի գրանցումը չի գտնվել սերվերում (404)';
      }
      if (error.response?.statusCode == 401) {
        return 'Նույնականացման սխալ: Խնդրում ենք կրկին մուտք գործել';
      }
      if (error.response?.data is Map) {
        final msg = error.response?.data['message']?.toString();
        if (msg != null && msg.isNotEmpty) return msg;
      }
      return 'Սերվերի սխալ (${error.response?.statusCode ?? "Network"})';
    }
    final rawMsg = error.toString();
    return rawMsg.replaceAll(RegExp(r'DioException.*?: '), '').trim();
  }

  Future<bool> _saveServices(List<Map<String, dynamic>> updatedServices) async {
    if (_currentSpecialist == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Մասնագետի տվյալները չեն գտնվել: Խնդրում ենք կրկին մուտք գործել:'), backgroundColor: Colors.red),
        );
      }
      return false;
    }

    setState(() => _isSaving = true);
    final jsonStr = jsonEncode(updatedServices);
    try {
      final specId = _currentSpecialist!.id;
      final payload = {
        'name': _currentSpecialist!.name,
        'category': _currentSpecialist!.category,
        'phone': _currentSpecialist!.phone,
        'jobTitle': _currentSpecialist!.jobTitle,
        'email': _currentSpecialist!.rawJson['email'] ?? '',
        'salonId': _currentSpecialist!.rawJson['salonId'],
        'salonName': _currentSpecialist!.salonName,
        'avatarUrl': _currentSpecialist!.avatarUrl,
        'bio': _currentSpecialist!.bio,
        'experienceYears': _currentSpecialist!.experienceYears,
        'workingHours': _currentSpecialist!.workingHours,
        'servicesJson': jsonStr,
        'workplacesJson': _currentSpecialist!.rawJson['workplacesJson'] ?? '[]',
      };

      bool success = false;
      if (!specId.startsWith('temp_')) {
        try {
          await sl<DioClient>().instance.put('/specialists/$specId', data: payload);
          success = true;
        } on DioException catch (dioErr) {
          if (dioErr.response?.statusCode == 404) {
            // Specialist ID wasn't found in DB -> Create specialist record via POST
            final res = await sl<DioClient>().instance.post('/specialists', data: payload);
            if (res.data is Map && res.data['id'] != null) {
              final newId = res.data['id'].toString();
              _currentSpecialist = SpecialistModel(
                id: newId,
                name: _currentSpecialist!.name,
                jobTitle: _currentSpecialist!.jobTitle,
                category: _currentSpecialist!.category,
                phone: _currentSpecialist!.phone,
                rating: _currentSpecialist!.rating,
                reviewCount: _currentSpecialist!.reviewCount,
                avatarUrl: _currentSpecialist!.avatarUrl,
                salonName: _currentSpecialist!.salonName,
                bio: _currentSpecialist!.bio,
                experienceYears: _currentSpecialist!.experienceYears,
                workingHours: _currentSpecialist!.workingHours,
                rawJson: res.data as Map<String, dynamic>,
              );
            }
            success = true;
          } else {
            rethrow;
          }
        }
      } else {
        final res = await sl<DioClient>().instance.post('/specialists', data: payload);
        if (res.data is Map && res.data['id'] != null) {
          final newId = res.data['id'].toString();
          _currentSpecialist = SpecialistModel(
            id: newId,
            name: _currentSpecialist!.name,
            jobTitle: _currentSpecialist!.jobTitle,
            category: _currentSpecialist!.category,
            phone: _currentSpecialist!.phone,
            rating: _currentSpecialist!.rating,
            reviewCount: _currentSpecialist!.reviewCount,
            avatarUrl: _currentSpecialist!.avatarUrl,
            salonName: _currentSpecialist!.salonName,
            bio: _currentSpecialist!.bio,
            experienceYears: _currentSpecialist!.experienceYears,
            workingHours: _currentSpecialist!.workingHours,
            rawJson: res.data as Map<String, dynamic>,
          );
        }
        success = true;
      }

      if (success) {
        setState(() {
          _services = updatedServices;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Ծառայությունները հաջողությամբ պահպանվեցին'), backgroundColor: Colors.green),
          );
        }
        return true;
      }
      return false;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_formatErrorMessage(e)), backgroundColor: Colors.red),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showAddEditServiceModal([Map<String, dynamic>? existingService, int? index]) {
    final initialHy = existingService?['titleHy'] ?? existingService?['title'] ?? '';
    var initialEn = existingService?['titleEn'] ?? '';
    var initialRu = existingService?['titleRu'] ?? '';



    final titleHyController = TextEditingController(text: initialHy);
    final titleEnController = TextEditingController(text: initialEn);
    final titleRuController = TextEditingController(text: initialRu);
    final durationController = TextEditingController(
      text: existingService?['duration']?.toString().replaceAll(RegExp(r'\D'), '') ?? '30',
    );
    final priceController = TextEditingController(
      text: existingService?['price']?.toString().replaceAll(RegExp(r'\D'), '') ?? '3000',
    );

    bool isTranslating = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          Future<void> autoTranslate() async {
            final hyText = titleHyController.text.trim();
            if (hyText.isEmpty) return;

            setModalState(() => isTranslating = true);



            try {
              final translationDio = Dio();
              final response = await translationDio.get(
                'https://translate.googleapis.com/translate_a/single',
                queryParameters: {
                  'client': 'gtx',
                  'sl': 'hy',
                  'tl': 'en',
                  'dt': 't',
                  'q': hyText,
                },
              );
              final ruResponse = await translationDio.get(
                'https://translate.googleapis.com/translate_a/single',
                queryParameters: {
                  'client': 'gtx',
                  'sl': 'hy',
                  'tl': 'ru',
                  'dt': 't',
                  'q': hyText,
                },
              );

              if (response.data is List && (response.data as List).isNotEmpty) {
                final enResult = response.data[0][0][0]?.toString();
                if (enResult != null) titleEnController.text = enResult;
              }
              if (ruResponse.data is List && (ruResponse.data as List).isNotEmpty) {
                final ruResult = ruResponse.data[0][0][0]?.toString();
                if (ruResult != null) titleRuController.text = ruResult;
              }
            } catch (e) {
              debugPrint('Auto-translation failed: $e');
            } finally {
              setModalState(() => isTranslating = false);
            }
          }

          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFF1E2337), // Dark theme modal matching screenshot design
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            existingService == null ? _tr('Ավելացնել Նոր Ծառայություն', 'Add New Service', 'Добавить Новую Услугу') : _tr('Փոփոխել Ծառայությունը', 'Edit Service', 'Редактировать Услугу'),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: autoTranslate,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isTranslating)
                                  const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                else
                                  const Icon(Icons.auto_awesome, color: Colors.amber, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  _tr('⚡ Ավտո-Թարգմանել', '⚡ Auto-Translate', '⚡ Авто-Перевод'),
                                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Title Armenian
                    TextField(
                      controller: titleHyController,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: _tr('Անվանում (🇦🇲 Հայերեն) *', 'Title (🇦🇲 Armenian) *', 'Название (🇦🇲 Армянский) *'),
                        labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
                        filled: true,
                        fillColor: const Color(0xFF131728),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Title English
                    TextField(
                      controller: titleEnController,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: _tr('Անվանում (🇬🇧 Անգլերեն)', 'Title (🇬🇧 English)', 'Название (🇬🇧 Английский)'),
                        labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
                        filled: true,
                        fillColor: const Color(0xFF131728),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Title Russian
                    TextField(
                      controller: titleRuController,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: _tr('Անվանում (🇷🇺 Ռուսերեն)', 'Title (🇷🇺 Russian)', 'Название (🇷🇺 Русский)'),
                        labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
                        filled: true,
                        fillColor: const Color(0xFF131728),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Price & Duration
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: priceController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            decoration: InputDecoration(
                              labelText: _tr('Գին (օր. AMD 8,000) *', 'Price (e.g. AMD 8,000) *', 'Цена (напр. AMD 8,000) *'),
                              labelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
                              filled: true,
                              fillColor: const Color(0xFF131728),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: durationController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            decoration: InputDecoration(
                              labelText: _tr('Տևողություն (օր. 60 min)', 'Duration (e.g. 60 min)', 'Длительность (напр. 60 min)'),
                              labelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
                              filled: true,
                              fillColor: const Color(0xFF131728),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Action buttons
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(_tr('ՉԵՂԱՐԿԵԼ', 'CANCEL', 'ОТМЕНԱ'), style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isSaving
                                ? null
                                : () async {
                                    final hyTitle = titleHyController.text.trim();
                                    if (hyTitle.isEmpty) return;

                                    setModalState(() {});
                                    try {
                                      var enTitle = titleEnController.text.trim();
                                      var ruTitle = titleRuController.text.trim();
                                      if (enTitle.isEmpty) enTitle = hyTitle;
                                      if (ruTitle.isEmpty) ruTitle = hyTitle;

                                      final newService = {
                                        'id': existingService?['id'] ?? 'serv_${DateTime.now().millisecondsSinceEpoch}',
                                        'titleHy': hyTitle,
                                        'titleEn': enTitle,
                                        'titleRu': ruTitle,
                                        'title': hyTitle,
                                        'category': existingService?['category'] ?? '',
                                        'duration': '${durationController.text.trim()} min',
                                        'durationMinutes': int.tryParse(durationController.text.trim()) ?? 30,
                                        'price': '${priceController.text.trim()} AMD',
                                        'priceValue': double.tryParse(priceController.text.trim()) ?? 3000.0,
                                        'imageUrl': existingService?['imageUrl'] ?? '',
                                        'isActive': existingService?['isActive'] ?? true,
                                      };

                                      final updatedList = List<Map<String, dynamic>>.from(_services);
                                      if (existingService != null && index != null) {
                                        updatedList[index] = newService;
                                      } else {
                                        updatedList.add(newService);
                                      }

                                      final ok = await _saveServices(updatedList);
                                      if (ok && mounted) {
                                        Navigator.pop(ctx);
                                      }
                                    } catch (_) {}
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6366F1),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                                  )
                                : Text(
                                    _tr('ՊԱՀՊԱՆԵԼ', 'SAVE', 'СОХРАНИТЬ'),
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _toggleServiceActive(int index) async {
    final updatedList = List<Map<String, dynamic>>.from(_services);
    final currentStatus = updatedList[index]['isActive'] ?? true;
    updatedList[index]['isActive'] = !currentStatus;
    await _saveServices(updatedList);
  }

  void _deleteService(int index) async {
    final updatedList = List<Map<String, dynamic>>.from(_services);
    updatedList.removeAt(index);
    await _saveServices(updatedList);
  }

  @override
  Widget build(BuildContext context) {
    final activeServices = _services.where((s) => (s['isActive'] ?? true) == true).toList();
    final inactiveServices = _services.where((s) => (s['isActive'] ?? true) == false).toList();

    return Stack(
      children: [
        Scaffold(
          backgroundColor: const Color(0xFFF7F8FC),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
            title: Text(
              _tr('Ծառայություններ', 'Services', 'Услуги'),
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                onPressed: _isSaving ? null : () => _showAddEditServiceModal(),
                icon: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFFF2D55), width: 1.5),
                  ),
                  child: const Icon(Icons.add_rounded, color: Color(0xFFFF2D55), size: 18),
                ),
              ),
              const SizedBox(width: 8),
            ],
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: const Color(0xFFFF2D55),
              indicatorWeight: 3,
              labelColor: const Color(0xFFFF2D55),
              unselectedLabelColor: const Color(0xFF8E8E9F),
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              tabs: [
                Tab(text: '${_tr('Ակտիվ', 'Active', 'Активные')} (${activeServices.length})'),
                Tab(text: '${_tr('Ոչ ակտիվ', 'Inactive', 'Неактивные')} (${inactiveServices.length})'),
              ],
            ),
          ),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildServicesList(activeServices, true),
                    _buildServicesList(inactiveServices, false),
                  ],
                ),
        ),
        if (_isSaving)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.35),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2337),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFFFF2D55)),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        _tr('Պահպանում...', 'Saving...', 'Сохранение...'),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }





  IconData _getServiceIcon(String title, String category) {
    final lowerTitle = title.toLowerCase();
    final lowerCategory = category.toLowerCase();

    if (lowerTitle.contains('եղունգ') || lowerTitle.contains('մատնահարդար') || lowerTitle.contains('ոտնահարդար') || lowerTitle.contains('nail') || lowerTitle.contains('mani') || lowerTitle.contains('pedi') || lowerCategory.contains('nail')) {
      return Icons.back_hand_outlined; // Nails / Manicure icon
    }
    if (lowerTitle.contains('մազ') || lowerTitle.contains('կտրվածք') || lowerTitle.contains('հարդարում') || lowerTitle.contains('hair') || lowerTitle.contains('barber') || lowerCategory.contains('hair')) {
      return Icons.content_cut_rounded; // Scissors / Haircut icon
    }
    if (lowerTitle.contains('դիմահարդար') || lowerTitle.contains('մակիյաժ') || lowerTitle.contains('makeup') || lowerTitle.contains('beauty') || lowerCategory.contains('beauty')) {
      return Icons.face_retouching_natural_rounded; // Makeup / Beauty icon
    }
    if (lowerTitle.contains('մերսում') || lowerTitle.contains('massage') || lowerTitle.contains('spa')) {
      return Icons.spa_rounded; // Massage / Spa icon
    }
    return Icons.auto_awesome_rounded;
  }

  Widget _buildServicesList(List<Map<String, dynamic>> list, bool isActiveTab) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.design_services_outlined, size: 60, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              isActiveTab ? _tr('Ակտիվ ծառայություններ չկան', 'No active services', 'Нет активных услуг') : _tr('Ոչ ակտիվ ծառայություններ չկան', 'No inactive services', 'Нет неактивных услуг'),
              style: const TextStyle(color: Color(0xFF8E8E9F), fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final service = list[i];
        final originalIndex = _services.indexOf(service);
        final lang = LanguageController.instance.currentLanguageCode;

        final hyName = (service['titleHy'] ?? service['title'] ?? '').toString();
        var enName = (service['titleEn'] ?? '').toString();
        var ruName = (service['titleRu'] ?? '').toString();



        String title;
        if (lang == 'en' && enName.isNotEmpty) {
          title = enName;
        } else if (lang == 'ru' && ruName.isNotEmpty) {
          title = ruName;
        } else if (hyName.isNotEmpty) {
          title = hyName;
        } else {
          title = _tr('Ծառայություն', 'Service', 'Услуга');
        }
        final category = service['category'] ?? service['categoryHy'] ?? '';
        final duration = service['duration'] ?? '30 min';
        final price = service['price'] ?? '3000 AMD';
        final imageUrl = service['imageUrl']?.toString();

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF0EFF5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // SERVICE IMAGE / THUMBNAIL
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 64,
                    height: 64,
                    color: const Color(0xFFF4F4F8),
                    child: (imageUrl != null && imageUrl.isNotEmpty)
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(_getServiceIcon(title, category), color: AppColors.primary, size: 28),
                          )
                        : Icon(_getServiceIcon(title, category), color: AppColors.primary, size: 28),
                  ),
                ),
                const SizedBox(width: 14),

                // SERVICE DETAILS
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      if (category.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          category,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E9F), fontWeight: FontWeight.w500),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded, size: 13, color: const Color(0xFFFF2D55).withValues(alpha: 0.8)),
                          const SizedBox(width: 4),
                          Text(
                            duration,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF6E6E85)),
                          ),
                          const SizedBox(width: 12),
                          const Icon(Icons.account_balance_wallet_outlined, size: 13, color: Color(0xFFFF2D55)),
                          const SizedBox(width: 4),
                          Text(
                            price,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // OPTIONS POPUP MENU (EDIT, TOGGLE ACTIVE, DELETE)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF8E8E9F)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onSelected: (val) {
                    if (val == 'edit') {
                      _showAddEditServiceModal(service, originalIndex);
                    } else if (val == 'toggle') {
                      _toggleServiceActive(originalIndex);
                    } else if (val == 'delete') {
                      _deleteService(originalIndex);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                          SizedBox(width: 10),
                          Text('Փոփոխել', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Row(
                        children: [
                          Icon(
                            isActiveTab ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            size: 18,
                            color: Colors.orange,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            isActiveTab ? 'Դարձնել ոչ ակտիվ' : 'Դարձնել ակտիվ',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
                          SizedBox(width: 10),
                          Text('Ջնջել', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
