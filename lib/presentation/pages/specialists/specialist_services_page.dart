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
  List<Map<String, dynamic>> _myOffers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
        final phone = userData['phone'] ?? '';
        final email = userData['email'] ?? '';
        final userPhoneClean = phone.toString().replaceAll(RegExp(r'\D'), '');
        final userEmailClean = email.toString().trim().toLowerCase();

        final specialists = await sl<HomeRemoteDataSource>().getSpecialists(forceRefresh: true);
        SpecialistModel? match;
        for (final sp in specialists) {
          final spPhoneClean = (sp.phone ?? '').replaceAll(RegExp(r'\D'), '');
          final spEmailClean = (sp.rawJson['email'] ?? '').toString().trim().toLowerCase();
          if ((userPhoneClean.isNotEmpty && spPhoneClean.contains(userPhoneClean)) ||
              (userEmailClean.isNotEmpty && spEmailClean == userEmailClean)) {
            match = sp;
            break;
          }
        }

        if (match != null) {
          _currentSpecialist = match;
          final jsonStr = match.rawJson['servicesJson'] ?? match.rawJson['ServicesJson'];
          if (jsonStr != null && jsonStr.toString().trim().isNotEmpty && jsonStr.toString() != '[]') {
            try {
              _services = List<Map<String, dynamic>>.from(jsonDecode(jsonStr.toString()));
            } catch (_) {
              _services = [];
            }
          } else {
            _services = [];
          }

          // Load discount offers created by/for this specialist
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
      final response = await sl<DioClient>().instance.get('/offers?activeOnly=false');
      if (response.data is List) {
        final allOffers = List<Map<String, dynamic>>.from(response.data);
        setState(() {
          _myOffers = allOffers.where((o) {
            final spId = (o['specialistId'] ?? o['SpecialistId'])?.toString();
            return spId == _currentSpecialist!.id;
          }).toList();
        });
      }
    } catch (e) {
      debugPrint('Failed to load offers: $e');
    }
  }

  Future<void> _saveServices(List<Map<String, dynamic>> updatedServices) async {
    if (_currentSpecialist == null) return;
    final jsonStr = jsonEncode(updatedServices);
    try {
      await sl<DioClient>().instance.put(
        '/specialists/${_currentSpecialist!.id}',
        data: {
          'name': _currentSpecialist!.name,
          'category': _currentSpecialist!.category,
          'phone': _currentSpecialist!.phone,
          'jobTitle': _currentSpecialist!.jobTitle,
          'email': _currentSpecialist!.rawJson['email'],
          'salonId': _currentSpecialist!.rawJson['salonId'],
          'salonName': _currentSpecialist!.salonName,
          'avatarUrl': _currentSpecialist!.avatarUrl,
          'bio': _currentSpecialist!.bio,
          'experienceYears': _currentSpecialist!.experienceYears,
          'workingHours': _currentSpecialist!.workingHours,
          'servicesJson': jsonStr,
          'workplacesJson': _currentSpecialist!.rawJson['workplacesJson'] ?? '[]',
        },
      );
      setState(() {
        _services = updatedServices;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Պահպանումը ձախողվեց: $e'), backgroundColor: Colors.red),
        );
      }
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
                            child: Text(_tr('ՉԵՂԱՐԿԵԼ', 'CANCEL', 'ОТМЕНА'), style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              final hyTitle = titleHyController.text.trim();
                              if (hyTitle.isEmpty) return;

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

                              Navigator.pop(ctx);
                              await _saveServices(updatedList);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6366F1),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: Text(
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

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          _tr('Ծառայություններ և Զեղչեր', 'Services & Discounts', 'Услуги и Скидки'),
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: () {
              if (_tabController.index == 2) {
                _showAddEditOfferModal();
              } else {
                _showAddEditServiceModal();
              }
            },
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
            Tab(text: '${_tr('Զեղչեր', 'Discounts', 'Скидки')} (${_myOffers.length})'),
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
                _buildOffersList(_myOffers),
              ],
            ),
    );
  }

  void _showAddEditOfferModal([Map<String, dynamic>? existingOffer, int? index]) {
    final isEditing = existingOffer != null;
    final titleHyController = TextEditingController(text: existingOffer?['titleHy'] ?? existingOffer?['title'] ?? '');
    final titleEnController = TextEditingController(text: existingOffer?['titleEn'] ?? '');
    final titleRuController = TextEditingController(text: existingOffer?['titleRu'] ?? '');

    final subtitleHyController = TextEditingController(text: existingOffer?['subtitleHy'] ?? existingOffer?['subtitle'] ?? '');
    final subtitleEnController = TextEditingController(text: existingOffer?['subtitleEn'] ?? '');
    final subtitleRuController = TextEditingController(text: existingOffer?['subtitleRu'] ?? '');

    final discountController = TextEditingController(text: existingOffer?['discountPercent']?.toString() ?? '20');
    final validUntilController = TextEditingController(text: existingOffer?['validUntil']?.toString() ?? '31/12/2026');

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
                queryParameters: {'client': 'gtx', 'sl': 'hy', 'tl': 'en', 'dt': 't', 'q': hyText},
              );
              final ruResponse = await translationDio.get(
                'https://translate.googleapis.com/translate_a/single',
                queryParameters: {'client': 'gtx', 'sl': 'hy', 'tl': 'ru', 'dt': 't', 'q': hyText},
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
                color: Color(0xFF1E2337),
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
                            isEditing ? _tr('Փոփոխել Զեղչը', 'Edit Discount', 'Редактировать Скидку') : _tr('Ավելացնել Նոր Զեղչ / Առաջարկ', 'Add New Discount / Offer', 'Добавить Скидку / Акцию'),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                        InkWell(
                          onTap: autoTranslate,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)]),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isTranslating)
                                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                else
                                  const Icon(Icons.auto_awesome, color: Colors.amber, size: 14),
                                const SizedBox(width: 4),
                                Text(_tr('⚡ Ավտո-Թարգմանել', '⚡ Auto-Translate', '⚡ Авто-Перевод'), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Armenian Title
                    TextField(
                      controller: titleHyController,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: _tr('Զեղչի Անվանում (🇦🇲 Հայերեն) *', 'Title (🇦🇲 Armenian) *', 'Название (🇦🇲 Армянский) *'),
                        labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
                        filled: true,
                        fillColor: const Color(0xFF131728),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // English Title
                    TextField(
                      controller: titleEnController,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: _tr('Title (🇬🇧 English)', 'Title (🇬🇧 English)', 'Название (🇬🇧 Английский)'),
                        labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
                        filled: true,
                        fillColor: const Color(0xFF131728),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Russian Title
                    TextField(
                      controller: titleRuController,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: _tr('Заголовок (🇷🇺 Русский)', 'Title (🇷🇺 Russian)', 'Название (🇷🇺 Русский)'),
                        labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
                        filled: true,
                        fillColor: const Color(0xFF131728),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Subtitle / Description
                    TextField(
                      controller: subtitleHyController,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: _tr('Նկարագրություն / Ենթավերնագիր', 'Subtitle / Description', 'Описание / Подзаголовок'),
                        labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
                        filled: true,
                        fillColor: const Color(0xFF131728),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Discount % & Expiration Date
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: discountController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            decoration: InputDecoration(
                              labelText: _tr('Զեղչի % (օր. 20) *', 'Discount % (e.g. 20) *', 'Скидка % (напр. 20) *'),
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
                            controller: validUntilController,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            decoration: InputDecoration(
                              labelText: _tr('Վերջնաժամկետ (օր. 31/12)', 'Valid until (e.g. 31/12)', 'Срок (напр. 31/12)'),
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
                            child: Text(_tr('ՉԵՂԱՐԿԵԼ', 'CANCEL', 'ОТМЕНА'), style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              final hyTitle = titleHyController.text.trim();
                              if (hyTitle.isEmpty) return;
                              final disc = double.tryParse(discountController.text.trim()) ?? 20.0;

                              var enTitle = titleEnController.text.trim();
                              var ruTitle = titleRuController.text.trim();
                              if (enTitle.isEmpty) enTitle = hyTitle;
                              if (ruTitle.isEmpty) ruTitle = hyTitle;

                              final payload = {
                                'title': hyTitle,
                                'titleHy': hyTitle,
                                'titleEn': enTitle,
                                'titleRu': ruTitle,
                                'subtitle': subtitleHyController.text.trim(),
                                'subtitleHy': subtitleHyController.text.trim(),
                                'subtitleEn': subtitleEnController.text.trim(),
                                'subtitleRu': subtitleRuController.text.trim(),
                                'badgeText': '-${disc.toInt()}%',
                                'badgeTextHy': '-${disc.toInt()}%',
                                'badgeTextEn': '-${disc.toInt()}%',
                                'badgeTextRu': '-${disc.toInt()}%',
                                'discountPercent': disc,
                                'specialistId': _currentSpecialist!.id,
                                'specialistName': _currentSpecialist!.name,
                                'salonId': _currentSpecialist!.rawJson['salonId'],
                                'salonName': _currentSpecialist!.salonName,
                                'validUntil': validUntilController.text.trim(),
                                'isActive': true,
                              };

                              try {
                                if (isEditing && existingOffer['id'] != null) {
                                  await sl<DioClient>().instance.put('/offers/${existingOffer['id']}', data: payload);
                                } else {
                                  await sl<DioClient>().instance.post('/offers', data: payload);
                                }
                                Navigator.pop(ctx);
                                await _loadOffers();
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Պահպանումը ձախողվեց: $e'), backgroundColor: Colors.red),
                                  );
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6366F1),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: Text(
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

  Future<void> _toggleOfferActive(Map<String, dynamic> offer) async {
    try {
      final id = offer['id'] ?? offer['Id'];
      final currentActive = offer['isActive'] ?? offer['IsActive'] ?? true;
      await sl<DioClient>().instance.post(
        '/offers/$id/toggle',
        data: {'isBlocked': currentActive},
      );
      await _loadOffers();
    } catch (e) {
      debugPrint('Error toggling offer: $e');
    }
  }

  Future<void> _deleteOffer(Map<String, dynamic> offer) async {
    try {
      final id = offer['id'] ?? offer['Id'];
      await sl<DioClient>().instance.delete('/offers/$id');
      await _loadOffers();
    } catch (e) {
      debugPrint('Error deleting offer: $e');
    }
  }

  Widget _buildOffersList(List<Map<String, dynamic>> list) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_offer_outlined, size: 60, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              _tr('Դուք դեռ զեղչեր չեք ավելացրել', 'You have not added any discounts yet', 'Вы еще не добавили скидки'),
              style: const TextStyle(color: Color(0xFF8E8E9F), fontSize: 14),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _showAddEditOfferModal(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(_tr('Ավելացնել Զեղչ', 'Add Discount', 'Добавить Скидку')),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF2D55),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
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
        final offer = list[i];
        final title = (offer['titleHy'] ?? offer['title'] ?? '').toString();
        final subtitle = (offer['subtitleHy'] ?? offer['subtitle'] ?? '').toString();
        final discountPercent = offer['discountPercent'] ?? offer['DiscountPercent'] ?? 20;
        final validUntil = (offer['validUntil'] ?? offer['ValidUntil'] ?? '').toString();
        final isActive = offer['isActive'] ?? offer['IsActive'] ?? true;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: isActive ? const Color(0xFFFF2D55).withValues(alpha: 0.3) : const Color(0xFFF0EFF5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Discount Badge Circle
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: isActive ? const Color(0xFFFFEAEA) : const Color(0xFFF2F3F8),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '-${discountPercent.toInt()}%',
                      style: TextStyle(
                        color: isActive ? const Color(0xFFFF2D55) : Colors.grey,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Offer details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E9F)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (validUntil.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.event_available_rounded, size: 13, color: Color(0xFFFF2D55)),
                            const SizedBox(width: 4),
                            Text(
                              '${_tr('Մինչև', 'Until', 'До')}: $validUntil',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFFF2D55)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // Popup Options Menu
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF8E8E9F)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onSelected: (val) {
                    if (val == 'edit') {
                      _showAddEditOfferModal(offer, i);
                    } else if (val == 'toggle') {
                      _toggleOfferActive(offer);
                    } else if (val == 'delete') {
                      _deleteOffer(offer);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: const [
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
                            isActive ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            size: 18,
                            color: Colors.orange,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            isActive ? 'Դարձնել ոչ ակտիվ' : 'Դարձնել ակտիվ',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: const [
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
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: const [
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
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: const [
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
