import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:movaa_project_front/features/home/data/datasources/booking_remote_datasource.dart';
import 'package:movaa_project_front/features/home/data/models/booking_model.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/l10n/language_model.dart';
import '../../../core/services/auth_token_service.dart';
import '../../../core/services/favorites_service.dart';
import '../../../core/theme/app_colors.dart';
import '../login/login_page.dart';
import '../profile/profile_page.dart';
import '../salons/salon_details_page.dart';
import '../salons/salons_list_page.dart';
import '../specialists/specialist_details_page.dart';
import '../specialists/specialists_list_page.dart';
import 'cubit/home_page_cubit.dart';
import 'cubit/home_page_state.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HomePageCubit>(
      create: (_) => sl<HomePageCubit>()..fetchHomeData(),
      child: const _HomePageContent(),
    );
  }
}

class _HomePageContent extends StatefulWidget {
  const _HomePageContent();

  @override
  State<_HomePageContent> createState() => _HomePageContentState();
}

class _HomePageContentState extends State<_HomePageContent> {
  String? _userName;
  List<BookingModel> _userBookings = [];
  bool _isLoadingUserBookings = false;

  @override
  void initState() {
    super.initState();
    LanguageController.instance.addListener(_onLanguageChanged);
    _loadUserData();
  }

  Future<void> _loadUserBookings() async {
    final userData = await AuthTokenService.getUserData();
    final userId = userData?['id']?.toString() ?? userData?['userId']?.toString() ?? '';
    if (userId.isEmpty) {
      setState(() {
        _userBookings = [];
        _isLoadingUserBookings = false;
      });
      return;
    }

    setState(() => _isLoadingUserBookings = true);
    try {
      final bookings = await sl<BookingRemoteDataSource>().getUserBookings();
      if (mounted) {
        setState(() {
          _userBookings = bookings;
          _isLoadingUserBookings = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingUserBookings = false);
      }
      debugPrint('Failed to load user bookings: $e');
    }
  }

  void _loadUserData() async {
    await FavoritesService.instance.loadUserFavorites();
    final userData = await AuthTokenService.getUserData();
    if (mounted && userData != null) {
      final name = userData['fullName'] ?? userData['name'] ?? userData['phone'];
      if (name != null && name.toString().trim().isNotEmpty) {
        setState(() {
          _userName = name.toString();
        });
      }
    }
  }

  @override
  void dispose() {
    LanguageController.instance.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }


  String get _currentLang => LanguageController.instance.value.languageCode;

  // CLEAN ARCHITECTURE TRILINGUAL LOCALIZATION DICTIONARY
  String _t(String key) {
    return AppDictionary.translate(key, _currentLang);
  }

  String _getLocalizedCategory(String? rawCat, [List<dynamic>? remoteCategories]) {
    if (rawCat == null || rawCat.trim().isEmpty) return '';
    final lang = _currentLang;
    final catTrim = rawCat.trim().toLowerCase();

    if (remoteCategories != null) {
      for (final c in remoteCategories) {
        final hy = (c['nameHy'] ?? c['NameHy'] ?? '').toString().trim().toLowerCase();
        final en = (c['nameEn'] ?? c['NameEn'] ?? '').toString().trim().toLowerCase();
        final ru = (c['nameRu'] ?? c['NameRu'] ?? '').toString().trim().toLowerCase();
        final defaultName = (c['name'] ?? c['Name'] ?? '').toString().trim().toLowerCase();

        if (catTrim == hy || catTrim == en || catTrim == ru || catTrim == defaultName) {
          if (lang == 'en') return (c['nameEn'] ?? c['NameEn'] ?? c['nameHy'] ?? c['NameHy'] ?? rawCat).toString();
          if (lang == 'ru') return (c['nameRu'] ?? c['NameRu'] ?? c['nameHy'] ?? c['NameHy'] ?? rawCat).toString();
          return (c['nameHy'] ?? c['NameHy'] ?? rawCat).toString();
        }
      }
    }

    return _t(rawCat);
  }

  String _autoLocalizeText(String text, [List<dynamic>? remoteCategories]) {
    if (text.trim().isEmpty) return '';
    return _getLocalizedCategory(text, remoteCategories);
  }

  bool _containsArmenian(String text) {
    for (int i = 0; i < text.length; i++) {
      final code = text.codeUnitAt(i);
      if (code >= 0x0530 && code <= 0x058F) return true;
    }
    return false;
  }

  String _getLocalizedField(Map<String, dynamic> item, String field) {
    final lang = _currentLang;
    final fieldCap = field.isEmpty ? field : '${field[0].toUpperCase()}${field.substring(1)}';

    String? getVal(String key) {
      final v = item[key]?.toString();
      return (v != null && v.trim().isNotEmpty) ? v : null;
    }

    String? val;
    if (lang == 'en') {
      val = getVal('${field}En') ?? getVal('${fieldCap}En');
    } else if (lang == 'ru') {
      val = getVal('${field}Ru') ?? getVal('${fieldCap}Ru');
    } else if (lang == 'hy') {
      val = getVal('${field}Hy') ?? getVal('${fieldCap}Hy');
    }

    val ??= getVal(field) ??
        getVal(fieldCap) ??
        getVal('${field}Hy') ??
        getVal('${fieldCap}Hy') ??
        getVal('${field}En') ??
        getVal('${fieldCap}En') ??
        getVal('${field}Ru') ??
        getVal('${fieldCap}Ru') ??
        '';

    return val;
  }

  IconData _getIconData(String? iconName) {
    switch (iconName) {
      case 'content_cut_rounded':
        return Icons.content_cut_rounded;
      case 'auto_fix_high_rounded':
        return Icons.auto_fix_high_rounded;
      case 'face_retouching_natural_rounded':
        return Icons.face_retouching_natural_rounded;
      case 'content_cut_outlined':
        return Icons.content_cut_outlined;
      case 'spa_rounded':
        return Icons.spa_rounded;
      case 'health_and_safety_rounded':
        return Icons.health_and_safety_rounded;
      default:
        return Icons.grid_view_rounded;
    }
  }

  List<Map<String, dynamic>> _getCategories(List<dynamic> remoteCategories) {
    final lang = _currentLang;
    final allLabel = {'hy': 'Բոլորը', 'en': 'All', 'ru': 'Все'}[lang]!;

    final list = <Map<String, dynamic>>[
      {
        'label': allLabel,
        'filter': 'All',
        'icon': Icons.grid_view_rounded,
        'raw': null,
      }
    ];

    for (final c in remoteCategories) {
      if (c['isActive'] == false || c['IsActive'] == false) continue;
      String name;
      if (lang == 'en') {
        name = (c['nameEn'] ?? c['NameEn'] ?? c['nameHy'] ?? c['NameHy'] ?? c['name'] ?? c['Name'] ?? '').toString();
      } else if (lang == 'ru') {
        name = (c['nameRu'] ?? c['NameRu'] ?? c['nameHy'] ?? c['NameHy'] ?? c['name'] ?? c['Name'] ?? '').toString();
      } else {
        name = (c['nameHy'] ?? c['NameHy'] ?? c['name'] ?? c['Name'] ?? '').toString();
      }
      if (name.trim().isEmpty) continue;

      list.add({
        'label': name,
        'filter': (c['nameHy'] ?? name).toString(),
        'icon': _getIconData(c['iconName']?.toString()),
        'raw': c,
      });
    }

    return list;
  }

  List<dynamic> _getFilteredSalons(
    List<dynamic> salons,
    List<Map<String, dynamic>> categories,
    int selectedCategoryIndex,
    String searchQuery,
  ) {
    return salons.where((s) {
      final name = (s['name'] ?? '').toString().toLowerCase();
      final query = searchQuery.trim().toLowerCase();
      final matchesQuery = query.isEmpty || name.contains(query);

      if (selectedCategoryIndex == 0 || selectedCategoryIndex >= categories.length) {
        return matchesQuery;
      }

      final selectedCategoryObj = categories[selectedCategoryIndex];
      final rawCat = selectedCategoryObj['raw'] as Map<String, dynamic>?;
      final selectedFilter = selectedCategoryObj['filter'].toString().toLowerCase();

      final category = (s['category'] ?? s['description'] ?? '').toString().toLowerCase();

      bool matchesCategory = category.contains(selectedFilter);
      if (!matchesCategory && rawCat != null) {
        final hy = (rawCat['nameHy'] ?? '').toString().toLowerCase();
        final en = (rawCat['nameEn'] ?? '').toString().toLowerCase();
        final ru = (rawCat['nameRu'] ?? '').toString().toLowerCase();
        matchesCategory = (hy.isNotEmpty && category.contains(hy)) ||
            (en.isNotEmpty && category.contains(en)) ||
            (ru.isNotEmpty && category.contains(ru));
      }

      return matchesQuery && matchesCategory;
    }).toList();
  }

  List<dynamic> _getFilteredSpecialists(
    List<dynamic> specialists,
    List<Map<String, dynamic>> categories,
    int selectedCategoryIndex,
    String searchQuery,
  ) {
    return specialists.where((sp) {
      final name = (sp['name'] ?? '').toString().toLowerCase();
      final query = searchQuery.trim().toLowerCase();
      final matchesQuery = query.isEmpty || name.contains(query);

      if (selectedCategoryIndex == 0 || selectedCategoryIndex >= categories.length) {
        return matchesQuery;
      }

      final selectedCategoryObj = categories[selectedCategoryIndex];
      final rawCat = selectedCategoryObj['raw'] as Map<String, dynamic>?;
      final selectedFilter = selectedCategoryObj['filter'].toString().toLowerCase();

      final category = (sp['category'] ?? '').toString().toLowerCase();

      bool matchesCategory = category.contains(selectedFilter);
      if (!matchesCategory && rawCat != null) {
        final hy = (rawCat['nameHy'] ?? '').toString().toLowerCase();
        final en = (rawCat['nameEn'] ?? '').toString().toLowerCase();
        final ru = (rawCat['nameRu'] ?? '').toString().toLowerCase();
        matchesCategory = (hy.isNotEmpty && category.contains(hy)) ||
            (en.isNotEmpty && category.contains(en)) ||
            (ru.isNotEmpty && category.contains(ru));
      }

      return matchesQuery && matchesCategory;
    }).toList();
  }

  void _showSalonDetails(Map<String, dynamic> salon) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SalonDetailsPage(salon: salon),
      ),
    );
  }

  void _showSpecialistDetails(Map<String, dynamic> sp) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SpecialistDetailsPage(specialist: sp),
      ),
    );
  }

  Widget _buildSpecialOfferBanner(HomePageLoaded loadedState, bool isDesktop) {
    final offers = loadedState.offers.where((e) => e.isActive).map((e) => e.rawJson).toList();

    if (offers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: EdgeInsets.all(isDesktop ? 20 : 16),
          decoration: BoxDecoration(
            color: const Color(0xFFFF6B6B),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        '70% ԶԵՂՉ',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 0.8),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _t('promoTitle'),
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: isDesktop ? 20 : 16),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFF6B6B), size: 22),
              ),
            ],
          ),
        ),
      );
    }

    final salons = loadedState.salons.map((e) => e.rawJson).toList();
    final specialists = loadedState.specialists.map((e) => e.rawJson).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SizedBox(
        height: isDesktop ? 175 : 155,
        child: PageView.builder(
          itemCount: offers.length,
          itemBuilder: (ctx, i) {
            final offer = offers[i];
            String title = _getLocalizedField(offer, 'title');
            if (title.isEmpty) title = offer['title']?.toString() ?? _t('promoTitle');

            final validUntilRaw = (offer['validUntil'] ?? offer['ValidUntil'] ?? offer['expiresAt'] ?? offer['ExpiresAt'] ?? offer['endDate'] ?? offer['EndDate'])?.toString().trim();

            String displaySubtitle = '';
            final rawSubtitle = _getLocalizedField(offer, 'subtitle');
            final defaultSub = (offer['subtitle'] ?? offer['Subtitle'])?.toString().trim() ?? '';

            if (validUntilRaw != null && validUntilRaw.isNotEmpty) {
              final lang = _currentLang;
              if (lang == 'en') {
                displaySubtitle = 'Valid until $validUntilRaw';
              } else if (lang == 'ru') {
                displaySubtitle = 'Действителен до $validUntilRaw';
              } else {
                displaySubtitle = 'Կգործի մինչև $validUntilRaw';
              }
            } else if (rawSubtitle.isNotEmpty && !rawSubtitle.contains('promoSubtitle')) {
              displaySubtitle = rawSubtitle;
            } else if (defaultSub.isNotEmpty && !defaultSub.contains('promoSubtitle')) {
              displaySubtitle = defaultSub;
            }

            String badge = _getLocalizedField(offer, 'badgeText');
            if (badge.isEmpty) badge = offer['badgeText']?.toString() ?? 'SPECIAL OFFER';

            final salonId = offer['salonId']?.toString() ?? offer['SalonId']?.toString();
            final specialistId = offer['specialistId']?.toString() ?? offer['SpecialistId']?.toString();

            final foundSalon = (salonId != null && salonId.isNotEmpty)
                ? salons.cast<Map<String, dynamic>?>().firstWhere((s) => (s?['id'] ?? s?['Id'])?.toString() == salonId, orElse: () => null)
                : null;
            final foundSpecialist = (specialistId != null && specialistId.isNotEmpty)
                ? specialists.cast<Map<String, dynamic>?>().firstWhere((sp) => (sp?['id'] ?? sp?['Id'])?.toString() == specialistId, orElse: () => null)
                : null;

            final salonName = foundSalon != null ? _getLocalizedField(foundSalon, 'name') : (offer['salonName'] ?? offer['SalonName'])?.toString();
            final specialistName = foundSpecialist != null ? _getLocalizedField(foundSpecialist, 'name') : (offer['specialistName'] ?? offer['SpecialistName'])?.toString();

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: () {
                  if (foundSalon != null) {
                    _showSalonDetails(foundSalon);
                  } else if (foundSpecialist != null) {
                    _showSpecialistDetails(foundSpecialist);
                  }
                },
                child: Container(
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: isDesktop ? 16 : 12),
                  decoration: BoxDecoration(
                    color: i % 2 == 0 ? const Color(0xFFFF6B6B) : const Color(0xFF6C5CE7),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.25),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                badge.toUpperCase(),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 9, letterSpacing: 0.8),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              title,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: isDesktop ? 18 : 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (displaySubtitle.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                displaySubtitle,
                                style: const TextStyle(color: Colors.white70, fontSize: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            if ((salonName != null && salonName.isNotEmpty) || (specialistName != null && specialistName.isNotEmpty)) ...[
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  if (salonName != null && salonName.isNotEmpty)
                                    _buildOfferTargetPill('${_t('salonLabel')}՝ $salonName', Icons.storefront_rounded),
                                  if (specialistName != null && specialistName.isNotEmpty)
                                    _buildOfferTargetPill('${_t('specialistLabel')}՝ $specialistName', Icons.badge_rounded),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: Icon(Icons.auto_awesome_rounded, color: i % 2 == 0 ? const Color(0xFFFF6B6B) : const Color(0xFF6C5CE7), size: 22),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildOfferTargetPill(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.25),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 11),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 10),
          ),
        ],
      ),
    );
  }

  void _showBookingSuccess(String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$name - ${_t('book')}'),
        backgroundColor: Colors.green[700],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 10),
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage(String? urlOrBase64, {required double width, required double height, required IconData icon}) {
    if (urlOrBase64 == null || urlOrBase64.trim().isEmpty) {
      return Container(
        width: width,
        height: height,
        color: AppColors.primaryLight,
        child: Icon(icon, color: AppColors.primary, size: width * 0.4),
      );
    }
    if (urlOrBase64.startsWith('data:image/')) {
      try {
        final base64Bytes = base64Decode(urlOrBase64.split(',').last);
        return Image.memory(base64Bytes, width: width, height: height, fit: BoxFit.cover);
      } catch (_) {
        return Container(width: width, height: height, color: Colors.grey[200], child: Icon(icon, color: Colors.grey));
      }
    }
    return Image.network(
      urlOrBase64,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(width: width, height: height, color: Colors.grey[200], child: Icon(icon, color: Colors.grey)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeLanguage = LanguageController.instance.currentLanguage;

    return BlocBuilder<HomePageCubit, HomePageState>(
      builder: (context, state) {
        if (state is HomePageLoading || state is HomePageInitial) {
          return const Scaffold(
            backgroundColor: Color(0xFFF7F8FC),
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        if (state is HomePageError) {
          return Scaffold(
            backgroundColor: const Color(0xFFF7F8FC),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(state.message, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<HomePageCubit>().fetchHomeData(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final loadedState = state as HomePageLoaded;
        final salons = loadedState.salons.map((e) => e.rawJson).toList();
        final specialists = loadedState.specialists.map((e) => e.rawJson).toList();
        final remoteCategories = loadedState.categories.map((e) => e.rawJson).toList();

        final categories = _getCategories(remoteCategories);
        final filteredSalons = _getFilteredSalons(salons, categories, loadedState.selectedCategoryIndex, loadedState.searchQuery);
        final filteredSpecialists = _getFilteredSpecialists(specialists, categories, loadedState.selectedCategoryIndex, loadedState.searchQuery);

        return AnimatedBuilder(
          animation: FavoritesService.instance,
          builder: (context, _) {
            return Scaffold(
              backgroundColor: const Color(0xFFFAFAFC),
              body: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final isMobile = width < 600;
                  final isTablet = width >= 600 && width < 1024;
                  final isDesktop = width >= 1024;

                  Widget bodyWidget;
                  if (loadedState.currentNavIndex == 0) {
                    bodyWidget = RefreshIndicator(
                      onRefresh: () => context.read<HomePageCubit>().fetchHomeData(),
                      color: AppColors.primary,
                      child: CustomScrollView(
                        slivers: [
                          // FULL WIDTH PURPLE HEADER WITH SUBTITLE, TITLE, AND EMBEDDED SEARCH INPUT
                          SliverToBoxAdapter(
                            child: Container(
                              width: double.infinity,
                              decoration: const BoxDecoration(
                                color: Color(0xFF5337B7),
                                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                              ),
                              padding: EdgeInsets.fromLTRB(
                                isDesktop ? 36 : 20,
                                isDesktop ? 20 : 16,
                                isDesktop ? 36 : 20,
                                24,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Top Bar: Language Switcher
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'movaa',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.6,
                                        ),
                                      ),

                                      // Language Switcher Button
                                      ValueListenableBuilder<Locale>(
                                        valueListenable: LanguageController.instance,
                                        builder: (context, currentLocale, _) {
                                          final currentLang = LanguageModel.fromCode(currentLocale.languageCode);
                                          return PopupMenuButton<String>(
                                            onSelected: (code) {
                                              LanguageController.instance.changeLanguage(code);
                                            },
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                            offset: const Offset(0, 44),
                                            itemBuilder: (context) => LanguageModel.supportedLanguages.map((lang) {
                                              final isSelected = lang.code == currentLang.code;
                                              return PopupMenuItem<String>(
                                                value: lang.code,
                                                child: Row(
                                                  children: [
                                                    Text(lang.flag, style: const TextStyle(fontSize: 18)),
                                                    const SizedBox(width: 10),
                                                    Text(
                                                      lang.nativeName,
                                                      style: TextStyle(
                                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                                        color: isSelected ? AppColors.primary : AppColors.textPrimary,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                    if (isSelected) ...[
                                                      const Spacer(),
                                                      const Icon(Icons.check_rounded, color: AppColors.primary, size: 16),
                                                    ],
                                                  ],
                                                ),
                                              );
                                            }).toList(),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withOpacity(0.2),
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(currentLang.flag, style: const TextStyle(fontSize: 15)),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    currentLang.code.toUpperCase(),
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 12,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 2),
                                                  const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Colors.white70),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 16),

                                  // Subtitle & Title
                                  Text(
                                    _t('headerSubtitle'),
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _t('headerTitle'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: -0.4,
                                    ),
                                  ),

                                  const SizedBox(height: 18),

                                  // EMBEDDED WHITE SEARCH INPUT WITH FILTER BUTTON PILL
                                  Container(
                                    width: double.infinity,
                                    height: 48,
                                    padding: const EdgeInsets.only(left: 16, right: 5),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(24),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.08),
                                          blurRadius: 16,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.search_rounded, color: Colors.grey[400], size: 20),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: TextField(
                                            onChanged: (val) => context.read<HomePageCubit>().updateSearchQuery(val),
                                            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w400),
                                            decoration: InputDecoration(
                                              hintText: _t('searchHint'),
                                              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 12),
                                              border: InputBorder.none,
                                              enabledBorder: InputBorder.none,
                                              focusedBorder: InputBorder.none,
                                              disabledBorder: InputBorder.none,
                                              errorBorder: InputBorder.none,
                                              focusedErrorBorder: InputBorder.none,
                                              isDense: true,
                                              contentPadding: EdgeInsets.zero,
                                            ),
                                          ),
                                        ),
                                        if (loadedState.searchQuery.isNotEmpty)
                                          GestureDetector(
                                            onTap: () => context.read<HomePageCubit>().updateSearchQuery(''),
                                            child: const Padding(
                                              padding: EdgeInsets.only(right: 8.0),
                                              child: Icon(Icons.cancel_rounded, color: Colors.grey, size: 18),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // DYNAMIC SPECIAL OFFER BANNER
                          SliverToBoxAdapter(
                            child: _buildSpecialOfferBanner(loadedState, isDesktop),
                          ),

                          // CATEGORY HORIZONTAL PILL CHIPS ROW
                          SliverToBoxAdapter(
                            child: Container(
                              color: const Color(0xFFFAFAFC),
                              padding: const EdgeInsets.symmetric(vertical: 16.0),
                              child: SizedBox(
                                height: 44,
                                width: double.infinity,
                                child: ListView.separated(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  scrollDirection: Axis.horizontal,
                                  itemCount: categories.length,
                                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                                  itemBuilder: (ctx, i) {
                                    final isSelected = loadedState.selectedCategoryIndex == i;
                                    final cat = categories[i];

                                    final activeBg = const Color(0xFF6E4AFF);
                                    final activeText = Colors.white;

                                    return InkWell(
                                      onTap: () => context.read<HomePageCubit>().selectCategory(i),
                                      borderRadius: BorderRadius.circular(22),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                        decoration: BoxDecoration(
                                          color: isSelected ? activeBg : Colors.white,
                                          borderRadius: BorderRadius.circular(22),
                                          border: isSelected ? null : Border.all(color: const Color(0xFFF0EFF5)),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              cat['icon'] as IconData,
                                              size: 18,
                                              color: isSelected ? Colors.white : const Color(0xFF6E4AFF),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              cat['label'],
                                              style: TextStyle(
                                                color: isSelected ? activeText : const Color(0xFF1A1A1A),
                                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),

                          // SECTION 1: NEARBY / TOP SALONS
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _t('topSalons'),
                                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => SalonsListPage(
                                            salons: salons,
                                            categories: categories,
                                          ),
                                        ),
                                      );
                                    },
                                    style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                    child: Text(_t('seeAll'), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11)),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          SliverToBoxAdapter(
                            child: loadedState.isLoadingSalons
                                ? const SizedBox(
                                    height: 180,
                                    child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                                  )
                                : filteredSalons.isEmpty
                                    ? Container(
                                        height: 100,
                                        margin: const EdgeInsets.symmetric(horizontal: 16),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Center(
                                          child: Text(_t('noSalons'), style: const TextStyle(color: Colors.grey, fontSize: 13)),
                                        ),
                                      )
                                    : SizedBox(
                                        height: 205,
                                        child: ListView.separated(
                                          padding: const EdgeInsets.symmetric(horizontal: 16),
                                          scrollDirection: Axis.horizontal,
                                          itemCount: filteredSalons.length > 5 ? 5 : filteredSalons.length,
                                          separatorBuilder: (_, __) => const SizedBox(width: 14),
                                          itemBuilder: (ctx, i) => _buildSalonCard(filteredSalons[i], width: 260),
                                        ),
                                      ),
                          ),

                          // SECTION 2: TOP SPECIALISTS
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _t('topSpecialists'),
                                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => SpecialistsListPage(
                                            specialists: specialists,
                                            categories: categories,
                                          ),
                                        ),
                                      );
                                    },
                                    style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                    child: Text(_t('seeAll'), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11)),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          SliverToBoxAdapter(
                            child: loadedState.isLoadingSpecialists
                                ? const SizedBox(
                                    height: 180,
                                    child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                                  )
                                : filteredSpecialists.isEmpty
                                    ? Container(
                                        height: 100,
                                        margin: const EdgeInsets.symmetric(horizontal: 16),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Center(
                                          child: Text(_t('noSpecialists'), style: const TextStyle(color: Colors.grey, fontSize: 13)),
                                        ),
                                      )
                                    : SizedBox(
                                        height: 115,
                                        child: ListView.separated(
                                          padding: const EdgeInsets.symmetric(horizontal: 16),
                                          scrollDirection: Axis.horizontal,
                                          itemCount: filteredSpecialists.length > 5 ? 5 : filteredSpecialists.length,
                                          separatorBuilder: (_, __) => const SizedBox(width: 16),
                                          itemBuilder: (ctx, i) => _buildSpecialistListItem(filteredSpecialists[i]),
                                        ),
                                      ),
                          ),

                          const SliverToBoxAdapter(child: SizedBox(height: 40)),
                        ],
                      ),
                    );
                  } else if (loadedState.currentNavIndex == 1) {
                    bodyWidget = _buildBookingsTab();
                  } else if (loadedState.currentNavIndex == 2) {
                    bodyWidget = _buildFavoritesTab(salons, specialists, remoteCategories);
                  } else if (loadedState.currentNavIndex == 3) {
                    bodyWidget = const ProfilePage();
                  } else {
                    bodyWidget = const SizedBox();
                  }

                  return SafeArea(
                    child: bodyWidget,
                  );
                },
              ),
              bottomNavigationBar: MediaQuery.of(context).size.width < 1024
                  ? BottomNavigationBar(
                      currentIndex: loadedState.currentNavIndex > 3 ? 0 : loadedState.currentNavIndex,
                      onTap: (index) {
                        if (index == 1 && _userBookings.isEmpty && !_isLoadingUserBookings) {
                          _loadUserBookings();
                        }
                        context.read<HomePageCubit>().changeNavIndex(index);
                      },
                      selectedItemColor: AppColors.primary,
                      unselectedItemColor: const Color(0xFF9A9AB0),
                      type: BottomNavigationBarType.fixed,
                      selectedFontSize: 10,
                      unselectedFontSize: 10,
                      items: [
                        BottomNavigationBarItem(icon: const Icon(Icons.home_rounded), label: _t('navHome')),
                        BottomNavigationBarItem(icon: const Icon(Icons.calendar_today_rounded), label: _t('navBookings')),
                        BottomNavigationBarItem(icon: const Icon(Icons.favorite_border_rounded), label: _t('favorites')),
                        BottomNavigationBarItem(icon: const Icon(Icons.person_outline_rounded), label: _t('navProfile')),
                      ],
                    )
                  : null,
            );
          },
        );
      },
    );
  }

  void _showProfileModal() async {
    final userData = await AuthTokenService.getUserData();
    final name = userData?['fullName'] ?? userData?['phone'] ?? 'Օգտատեր';
    final phone = userData?['phone'] ?? '—';

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            const CircleAvatar(
              radius: 32,
              backgroundColor: AppColors.primaryLight,
              child: Icon(Icons.person_rounded, color: AppColors.primary, size: 36),
            ),
            const SizedBox(height: 12),
            Text(
              name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              phone,
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await AuthTokenService.clearSession();
                  await FavoritesService.instance.loadUserFavorites();
                  if (mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                      (route) => false,
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.logout_rounded, color: Colors.red, size: 20),
                label: const Text(
                  'ԴՈՒՐՍ ԳԱԼ (LOGOUT)',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _desktopNavLink(String title, int index, [int currentNavIndex = 0]) {
    final isSelected = currentNavIndex == index;
    return InkWell(
      onTap: () => context.read<HomePageCubit>().changeNavIndex(index),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildSalonCard(Map<String, dynamic> salon, {double? width}) {
    String name = _getLocalizedField(salon, 'name');
    if (name.isEmpty) name = salon['name']?.toString() ?? 'Salon';

    String address = _getLocalizedField(salon, 'address');
    if (address.isEmpty) address = salon['address']?.toString() ?? 'Yerevan';

    final cardWidth = width ?? 160.0;

    return GestureDetector(
      onTap: () => _showSalonDetails(salon),
      child: Container(
        width: cardWidth,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                width: cardWidth,
                height: 115,
                child: _buildImage(salon['logoUrl'], width: cardWidth, height: 115, icon: Icons.storefront_rounded),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                      const SizedBox(width: 3),
                      Text(
                        '${salon['rating'] ?? 4.9}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, color: AppColors.primary, size: 13),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.grey[600], fontSize: 10, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatBookingDate(DateTime date) {
    final lang = _currentLang;
    if (lang == 'hy') {
      const hyMonths = ['Հնվ', 'Փտր', 'Մրտ', 'Ապր', 'Մյս', 'Հնս', 'Հլս', 'Օգս', 'Սպտ', 'Հոկ', 'Նոյ', 'Դեկ'];
      return '${hyMonths[date.month - 1]} ${date.day}, ${date.year}';
    } else if (lang == 'ru') {
      const ruMonths = ['Янв', 'Фев', 'Мар', 'Апр', 'Май', 'Июн', 'Июл', 'Авг', 'Сен', 'Окт', 'Ноя', 'Дек'];
      return '${date.day} ${ruMonths[date.month - 1]}, ${date.year}';
    }
    const enMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${enMonths[date.month - 1]} ${date.day}, ${date.year}';
  }

  Widget _buildSpecialistListItem(Map<String, dynamic> sp, [List<dynamic>? remoteCategories]) {
    String name = _getLocalizedField(sp, 'name');
    if (name.isEmpty) name = sp['name']?.toString() ?? 'Specialist';

    String jobTitleStr = _getLocalizedField(sp, 'jobTitle');
    if (jobTitleStr.isEmpty) jobTitleStr = sp['jobTitle']?.toString() ?? 'Hair stylist';

    final specId = sp['id']?.toString() ?? '';
    final initialLetter = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'S';

    String priceStr = '';
    if (sp['services'] is List && (sp['services'] as List).isNotEmpty) {
      final s0 = (sp['services'] as List).first;
      if (s0 is Map && s0['price'] != null) {
        priceStr = s0['price'].toString();
      }
    }
    if (priceStr.isEmpty && sp['price'] != null) {
      priceStr = sp['price'].toString();
    }
    if (priceStr.isEmpty) priceStr = '\$50';
    if (!priceStr.startsWith('\$') && !priceStr.toLowerCase().contains('amd')) {
      priceStr = '\$$priceStr';
    }

    final circleColors = [
      const Color(0xFFFDE8EF),
      const Color(0xFFFFF0E6),
      const Color(0xFFF3E8FF),
      const Color(0xFFE8F5E9),
    ];
    final textColors = [
      const Color(0xFFD81B60),
      const Color(0xFFE65100),
      const Color(0xFF7B1FA2),
      const Color(0xFF2E7D32),
    ];
    final colorIdx = (specId.hashCode.abs()) % circleColors.length;

    return GestureDetector(
      onTap: () => _showSpecialistDetails(sp),
      child: Container(
        width: 210,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFF0EFF5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipOval(
              child: SizedBox(
                width: 52,
                height: 52,
                child: (sp['avatarUrl'] != null && sp['avatarUrl'].toString().trim().isNotEmpty)
                    ? _buildImage(sp['avatarUrl'], width: 52, height: 52, icon: Icons.person_rounded)
                    : Container(
                        color: circleColors[colorIdx],
                        child: Center(
                          child: Text(
                            initialLetter,
                            style: TextStyle(
                              color: textColors[colorIdx],
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    jobTitleStr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey[500], fontSize: 11, fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    priceStr,
                    style: const TextStyle(
                      color: Color(0xFFD81B60),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            AnimatedBuilder(
              animation: FavoritesService.instance,
              builder: (context, _) {
                final isFav = FavoritesService.instance.isSpecialistFavorite(specId);
                return GestureDetector(
                  onTap: () => FavoritesService.instance.toggleSpecialistFavorite(specId),
                  child: Icon(
                    isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: isFav ? Colors.red : Colors.grey[400],
                    size: 20,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingCard(BookingModel booking) {
    final formattedDate = _formatBookingDate(booking.bookingDate);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF0EFF5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  booking.specialistName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: booking.isNoShow ? Colors.grey[200] : const Color(0xFFFDE8EF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  booking.isNoShow ? 'Չներկայացած' : 'Հաստատված',
                  style: TextStyle(
                    color: booking.isNoShow ? Colors.grey[700] : const Color(0xFFD81B60),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          Text(
            booking.serviceName,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Builder(
            builder: (context) {
              final hasSalon = booking.salonName != null &&
                  booking.salonName!.trim().isNotEmpty &&
                  booking.salonName!.trim().toLowerCase() != 'null';
              final badgeText = hasSalon ? booking.salonName!.trim() : _t('independentBooking');
              final badgeIcon = hasSalon ? Icons.storefront_outlined : Icons.person_outline_rounded;
              return Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFEBEBEF)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(badgeIcon, size: 12, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          badgeText,
                          style: TextStyle(color: Colors.grey[700], fontSize: 11, fontWeight: FontWeight.w500),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: Color(0xFFF0EFF5), height: 1),
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 15, color: Colors.grey[600]),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            formattedDate,
                            style: TextStyle(color: Colors.grey[700], fontSize: 13, fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Icon(Icons.access_time_rounded, size: 15, color: Colors.grey[600]),
                        const SizedBox(width: 6),
                        Text(
                          booking.timeSlot,
                          style: TextStyle(color: Colors.grey[700], fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.timer_outlined, size: 15, color: Colors.grey[600]),
                        const SizedBox(width: 6),
                        Text(
                          '${booking.durationMinutes} րոպե',
                          style: TextStyle(color: Colors.grey[700], fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '\$${booking.price.toInt()}',
                style: const TextStyle(
                  color: Color(0xFFD81B60),
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: Color(0xFFF0EFF5), height: 1),
          ),

          GestureDetector(
            onTap: () => _confirmCancelBooking(booking.id),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: const [
                Icon(Icons.cancel_outlined, color: Colors.red, size: 18),
                SizedBox(width: 6),
                Text(
                  'Չեղարկել ամրագրումը',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmCancelBooking(String bookingId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Չեղարկել ամրագրումը', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: const Text('Վստա՞հ եք, որ ցանկանում եք չեղարկել այս ամրագրումը։'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Ոչ', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await sl<BookingRemoteDataSource>().cancelBooking(bookingId);
                _loadUserBookings();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ամրագրումը չեղարկվեց')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Չեղարկումը ձախողվեց: $e')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Այո, չեղարկել', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(width: 36),
              Text(
                _t('navBookings'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFF0EFF5)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2)),
                  ],
                ),
                child: const Center(
                  child: Text('🇦🇲', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoadingUserBookings
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : _userBookings.isEmpty
                  ? RefreshIndicator(
                      onRefresh: _loadUserBookings,
                      color: AppColors.primary,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(vertical: 80.0),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.calendar_today_rounded, size: 64, color: Colors.grey),
                              const SizedBox(height: 12),
                              Text(
                                _t('noBookings') ?? 'Ամրագրումներ չեն գտնվել',
                                style: const TextStyle(color: Colors.grey, fontSize: 15, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadUserBookings,
                      color: AppColors.primary,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                        itemCount: _userBookings.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (ctx, i) => _buildBookingCard(_userBookings[i]),
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 56, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildFavSalonsList(List<dynamic> favSalons) {
    if (favSalons.isEmpty) {
      return _buildEmptyState(_t('noSalons'), Icons.storefront_rounded);
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      itemCount: favSalons.length,
      itemBuilder: (context, index) {
        final salon = favSalons[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildSalonRowItem(salon),
        );
      },
    );
  }

  Widget _buildFavSpecialistsList(List<dynamic> favSpecialists) {
    if (favSpecialists.isEmpty) {
      return _buildEmptyState(_t('noSpecialists'), Icons.people_outline_rounded);
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      itemCount: favSpecialists.length,
      itemBuilder: (context, index) {
        final sp = favSpecialists[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildSpecialistRowItem(sp),
        );
      },
    );
  }

  Widget _buildFavoritesTab(
    List<dynamic> salons,
    List<dynamic> specialists,
    List<dynamic> remoteCategories,
  ) {
    final favoritesService = FavoritesService.instance;
    final favSalons = salons.where((s) => favoritesService.isSalonFavorite(s['id'].toString())).toList();
    final favSpecialists = specialists.where((sp) => favoritesService.isSpecialistFavorite(sp['id'].toString())).toList();

    if (favSalons.isEmpty && favSpecialists.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.favorite_outline_rounded, size: 64, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              _t('noFavorites'),
              style: const TextStyle(color: Colors.grey, fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
            child: Text(
              _t('favorites'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
          ),
          // TabBar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TabBar(
              labelColor: AppColors.primary,
              unselectedLabelColor: const Color(0xFF888899),
              indicatorColor: AppColors.primary,
              indicatorWeight: 3,
              indicatorSize: TabBarIndicatorSize.label,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              tabs: [
                Tab(text: _t('tabSalons')),
                Tab(text: _t('tabStaff')),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // TabBarView
          Expanded(
            child: TabBarView(
              children: [
                _buildFavSalonsList(favSalons),
                _buildFavSpecialistsList(favSpecialists),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSalonRowItem(Map<String, dynamic> salon) {
    String name = _getLocalizedField(salon, 'name');
    if (name.isEmpty) name = salon['name']?.toString() ?? 'Salon';
    String address = _getLocalizedField(salon, 'address');
    if (address.isEmpty) address = salon['address']?.toString() ?? 'Yerevan';

    return GestureDetector(
      onTap: () => _showSalonDetails(salon),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF0EFF5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 60,
                height: 60,
                child: _buildImage(salon['logoUrl'], width: 60, height: 60, icon: Icons.storefront_rounded),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, color: AppColors.primary, size: 13),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.grey[600], fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecialistRowItem(Map<String, dynamic> sp) {
    String name = _getLocalizedField(sp, 'name');
    if (name.isEmpty) name = sp['name']?.toString() ?? 'Specialist';
    String jobTitleStr = _getLocalizedField(sp, 'jobTitle');
    if (jobTitleStr.isEmpty) jobTitleStr = sp['jobTitle']?.toString() ?? 'Hair stylist';

    return GestureDetector(
      onTap: () => _showSpecialistDetails(sp),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF0EFF5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: SizedBox(
                width: 60,
                height: 60,
                child: _buildImage(sp['avatarUrl'], width: 60, height: 60, icon: Icons.person_rounded),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    jobTitleStr,
                    style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
