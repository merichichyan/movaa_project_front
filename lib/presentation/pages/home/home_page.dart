import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/l10n/language_model.dart';
import '../../../core/services/auth_token_service.dart';
import '../../../core/theme/app_colors.dart';
import '../login/login_page.dart';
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

  @override
  void initState() {
    super.initState();
    LanguageController.instance.addListener(_onLanguageChanged);
    _loadUserData();
  }

  void _loadUserData() async {
    final userData = await AuthTokenService.getUserData();
    if (mounted && userData != null) {
      final name = userData['fullName'] ?? userData['name'] ?? userData['phone'];
      if (name != null && name.toString().trim().isNotEmpty) {
        setState(() {
          _userName = name.toString().trim();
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
    String name = _getLocalizedField(salon, 'name');
    if (name.isEmpty) name = salon['name']?.toString() ?? 'Salon';

    String address = _getLocalizedField(salon, 'address');
    if (address.isEmpty) address = salon['address']?.toString() ?? '—';

    String ownerName = _getLocalizedField(salon, 'ownerName');
    if (ownerName.isEmpty) ownerName = salon['ownerName']?.toString() ?? salon['ownerFullName']?.toString() ?? '—';

    String description = _getLocalizedField(salon, 'description');
    if (description.isEmpty) description = salon['description']?.toString() ?? '—';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _buildImage(salon['logoUrl'], width: 60, height: 60, icon: Icons.storefront_rounded),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${salon['rating'] ?? 5.0}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '(${salon['reviewCount'] ?? 0})',
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 10),
            _infoRow(Icons.location_on_outlined, _t('address'), address),
            _infoRow(Icons.phone_outlined, _t('phone'), salon['phone'] ?? '—'),
            _infoRow(Icons.email_outlined, _t('email'), salon['email'] ?? '—'),
            _infoRow(Icons.person_outline, _t('owner'), ownerName),
            _infoRow(Icons.description_outlined, _t('description'), description),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _showBookingSuccess(name);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 2,
                ),
                child: Text(
                  _t('bookSalonBtn'),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSpecialistDetails(Map<String, dynamic> sp) {
    String name = _getLocalizedField(sp, 'name');
    if (name.isEmpty) name = sp['name']?.toString() ?? 'Specialist';

    String jobTitleStr = _getLocalizedField(sp, 'jobTitle');
    if (jobTitleStr.isEmpty) jobTitleStr = sp['jobTitle']?.toString() ?? '';

    String categoryStr = _getLocalizedCategory(sp['category']?.toString());
    if (categoryStr.isEmpty) categoryStr = '—';

    String bioStr = _getLocalizedField(sp, 'bio');
    if (bioStr.isEmpty) bioStr = sp['bio']?.toString() ?? '—';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: _buildImage(sp['avatarUrl'], width: 60, height: 60, icon: Icons.person_rounded),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      if (jobTitleStr.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          jobTitleStr,
                          style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${sp['rating'] ?? 5.0}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '(${sp['reviewCount'] ?? 0})',
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 10),
            _infoRow(Icons.category_outlined, _t('category'), categoryStr),
            _infoRow(Icons.storefront_outlined, _t('salon'), sp['salonName'] ?? _t('independent')),
            _infoRow(Icons.phone_outlined, _t('phone'), sp['phone'] ?? '—'),
            _infoRow(Icons.timeline_rounded, _t('experience'), '${sp['experienceYears'] ?? 0} ${_t('years')}'),
            _infoRow(Icons.access_time_rounded, _t('workingHours'), AppDictionary.localizeWorkingHours(sp['workingHours']?.toString(), _currentLang)),
            _infoRow(Icons.description_outlined, _t('description'), bioStr),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _showBookingSuccess(name);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 2,
                ),
                child: Text(
                  _t('bookSpecialistBtn'),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecialOfferBanner(HomePageLoaded loadedState, bool isDesktop) {
    final offers = loadedState.offers.where((e) => e.isActive).map((e) => e.rawJson).toList();

    if (offers.isEmpty) {
      return const SizedBox.shrink();
    }

    final salons = loadedState.salons.map((e) => e.rawJson).toList();
    final specialists = loadedState.specialists.map((e) => e.rawJson).toList();

    if (offers.length == 1) {
      final offer = offers.first;
      String title = _getLocalizedField(offer, 'title');
      if (title.isEmpty) title = offer['title']?.toString() ?? _t('promoTitle');

      String subtitle = _getLocalizedField(offer, 'subtitle');
      if (subtitle.isEmpty) subtitle = offer['subtitle']?.toString() ?? _t('promoSubtitle');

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

      return Padding(
        padding: const EdgeInsets.only(top: 16),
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
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: EdgeInsets.all(isDesktop ? 20 : 16),
            decoration: BoxDecoration(
              color: const Color(0xFFFF6B6B),
              gradient: const LinearGradient(
                colors: [Color(0xFFFF6B6B), Color(0xFFFF8E53)],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [],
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
                        child: Text(
                          badge.toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 9, letterSpacing: 0.8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: isDesktop ? 20 : 15,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if ((salonName != null && salonName.isNotEmpty) || (specialistName != null && specialistName.isNotEmpty)) ...[
                        const SizedBox(height: 8),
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
                  child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFF6B6B), size: 22),
                ),
              ],
            ),
          ),
        ),
      );
    }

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

            String subtitle = _getLocalizedField(offer, 'subtitle');
            if (subtitle.isEmpty) subtitle = offer['subtitle']?.toString() ?? _t('promoSubtitle');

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
              margin: const EdgeInsets.symmetric(horizontal: 14),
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
                    gradient: LinearGradient(
                      colors: i % 2 == 0
                          ? const [Color(0xFFFF6B6B), Color(0xFFFF8E53)]
                          : const [Color(0xFF6C5CE7), Color(0xFFA55EEA)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [],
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
                                fontSize: isDesktop ? 18 : 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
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
                        child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFF6B6B), size: 20),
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

        return Scaffold(
          backgroundColor: Colors.white,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final isMobile = width < 600;
              final isTablet = width >= 600 && width < 1024;
              final isDesktop = width >= 1024;

              return SafeArea(
                child: RefreshIndicator(
                  onRefresh: () => context.read<HomePageCubit>().fetchHomeData(),
                  color: AppColors.primary,
                  child: CustomScrollView(
                    slivers: [
                      // FULL WIDTH HEADER (100% WIDTH, NO CONSTRAINTS)
                      SliverToBoxAdapter(
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            horizontal: isDesktop ? 36 : 14,
                            vertical: isDesktop ? 28 : 16,
                          ),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF6C5CE7),
                                AppColors.primary,
                                Color(0xFF4834D4),
                              ],
                            ),
                            borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top Bar Header Row
                              Row(
                                children: [
                                  // User Greeting & Logo Pill
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.18),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: Colors.white.withOpacity(0.25)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.person_pin_rounded, color: Colors.white, size: 15),
                                        const SizedBox(width: 6),
                                        Text(
                                          (_userName != null && _userName!.isNotEmpty)
                                              ? '${_t('hello')}, $_userName'
                                              : 'MOVAA Beauty',
                                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),

                                  // Desktop Nav Links
                                  if (isDesktop) ...[
                                    _desktopNavLink(_t('navHome'), 0, loadedState.currentNavIndex),
                                    _desktopNavLink(_t('navBookings'), 1, loadedState.currentNavIndex),
                                    const SizedBox(width: 16),
                                  ],

                                  // Trilingual Selector Popup Button
                                  PopupMenuButton<String>(
                                    initialValue: activeLanguage.code,
                                    onSelected: (code) => LanguageController.instance.changeLanguage(code),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    icon: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.18),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: Colors.white.withOpacity(0.25)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(activeLanguage.flag, style: const TextStyle(fontSize: 14)),
                                          const SizedBox(width: 4),
                                          Text(
                                            activeLanguage.code.toUpperCase(),
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                                          ),
                                          const SizedBox(width: 2),
                                          const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 14),
                                        ],
                                      ),
                                    ),
                                    itemBuilder: (context) => LanguageModel.supportedLanguages.map((lang) {
                                      return PopupMenuItem<String>(
                                        value: lang.code,
                                        child: Row(
                                          children: [
                                            Text(lang.flag, style: const TextStyle(fontSize: 16)),
                                            const SizedBox(width: 10),
                                            Text(lang.nativeName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 18),
                              Text(
                                _t('headerSubtitle'),
                                style: const TextStyle(color: Colors.white70, fontSize: 13, letterSpacing: 0.3),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _t('headerTitle'),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isDesktop ? 28 : (isTablet ? 24 : 20),
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 16),

                              // SEARCH INPUT
                              Container(
                                width: double.infinity,
                                height: 48,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.06),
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
                                        child: const Icon(Icons.cancel_rounded, color: Colors.grey, size: 18),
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

                      // CATEGORY QUICK FILTER CHIPS
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16.0),
                          child: SizedBox(
                            height: 40,
                            width: double.infinity,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              scrollDirection: Axis.horizontal,
                              itemCount: categories.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                              itemBuilder: (ctx, i) {
                                final isSelected = loadedState.selectedCategoryIndex == i;
                                final cat = categories[i];
                                return InkWell(
                                  onTap: () => context.read<HomePageCubit>().selectCategory(i),
                                  borderRadius: BorderRadius.circular(20),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isSelected ? AppColors.primary : Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: isSelected ? AppColors.primary : Colors.grey[200]!,
                                      ),
                                      boxShadow: isSelected
                                          ? [
                                              BoxShadow(
                                                color: AppColors.primary.withOpacity(0.25),
                                                blurRadius: 8,
                                                offset: const Offset(0, 3),
                                              )
                                            ]
                                          : [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.02),
                                                blurRadius: 4,
                                                offset: const Offset(0, 2),
                                              )
                                            ],
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          cat['icon'] as IconData,
                                          size: 15,
                                          color: isSelected ? Colors.white : AppColors.primary,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          cat['label'],
                                          style: TextStyle(
                                            color: isSelected ? Colors.white : AppColors.textPrimary,
                                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                            fontSize: 12,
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

                      // SECTION 1: TOP SALONS
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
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
                                onPressed: () {},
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
                                    margin: const EdgeInsets.symmetric(horizontal: 14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Center(
                                      child: Text(_t('noSalons'), style: const TextStyle(color: Colors.grey, fontSize: 13)),
                                    ),
                                  )
                                : isMobile
                                    ? SizedBox(
                                        height: 215,
                                        child: ListView.separated(
                                          padding: const EdgeInsets.symmetric(horizontal: 14),
                                          scrollDirection: Axis.horizontal,
                                          itemCount: filteredSalons.length,
                                          separatorBuilder: (_, __) => const SizedBox(width: 12),
                                          itemBuilder: (ctx, i) => _buildSalonCard(filteredSalons[i], width: 210),
                                        ),
                                      )
                                    : GridView.builder(
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                        shrinkWrap: true,
                                        physics: const NeverScrollableScrollPhysics(),
                                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: isDesktop ? 4 : 2,
                                          crossAxisSpacing: 14,
                                          mainAxisSpacing: 14,
                                          childAspectRatio: 1.1,
                                        ),
                                        itemCount: filteredSalons.length,
                                        itemBuilder: (ctx, i) => _buildSalonCard(filteredSalons[i]),
                                      ),
                      ),

                      // SECTION 2: TOP SPECIALISTS
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 24, 14, 12),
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
                                onPressed: () {},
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
                                    margin: const EdgeInsets.symmetric(horizontal: 14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Center(
                                      child: Text(_t('noSpecialists'), style: const TextStyle(color: Colors.grey, fontSize: 13)),
                                    ),
                                  )
                                : isMobile
                                    ? ListView.separated(
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                        shrinkWrap: true,
                                        physics: const NeverScrollableScrollPhysics(),
                                        itemCount: filteredSpecialists.length,
                                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                                        itemBuilder: (ctx, i) => _buildSpecialistListItem(filteredSpecialists[i]),
                                      )
                                    : GridView.builder(
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                        shrinkWrap: true,
                                        physics: const NeverScrollableScrollPhysics(),
                                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: isDesktop ? 3 : 2,
                                          crossAxisSpacing: 14,
                                          mainAxisSpacing: 14,
                                          childAspectRatio: 2.4,
                                        ),
                                        itemCount: filteredSpecialists.length,
                                        itemBuilder: (ctx, i) => _buildSpecialistListItem(filteredSpecialists[i]),
                                      ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 40)),
                    ],
                  ),
                ),
              );
            },
          ),
          bottomNavigationBar: MediaQuery.of(context).size.width < 1024
              ? BottomNavigationBar(
                  currentIndex: loadedState.currentNavIndex > 2 ? 0 : loadedState.currentNavIndex,
                  onTap: (index) {
                    if (index == 2) {
                      _showProfileModal();
                    } else {
                      context.read<HomePageCubit>().changeNavIndex(index);
                    }
                  },
                  selectedItemColor: AppColors.primary,
                  unselectedItemColor: Colors.grey,
                  type: BottomNavigationBarType.fixed,
                  selectedFontSize: 10,
                  unselectedFontSize: 10,
                  items: [
                    BottomNavigationBarItem(icon: const Icon(Icons.home_rounded), label: _t('navHome')),
                    BottomNavigationBarItem(icon: const Icon(Icons.event_available_rounded), label: _t('navBookings')),
                    BottomNavigationBarItem(icon: const Icon(Icons.person_rounded), label: _t('navProfile')),
                  ],
                )
              : null,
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

    return GestureDetector(
      onTap: () => _showSalonDetails(salon),
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  child: _buildImage(salon['logoUrl'], width: width ?? double.infinity, height: 105, icon: Icons.storefront_rounded),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.65),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star_rounded, color: Colors.amber, size: 13),
                        const SizedBox(width: 3),
                        Text(
                          '${salon['rating'] ?? 5.0}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, color: Colors.grey, size: 13),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.grey, fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _t('book'),
                          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 10),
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

  Widget _buildSpecialistListItem(Map<String, dynamic> sp, [List<dynamic>? remoteCategories]) {
    String name = _getLocalizedField(sp, 'name');
    if (name.isEmpty) name = _t(sp['name']?.toString() ?? 'Specialist');

    String categoryStr = _getLocalizedCategory(sp['category']?.toString(), remoteCategories);
    if (categoryStr.isEmpty) categoryStr = _t('independent');

    String jobTitleStr = _getLocalizedField(sp, 'jobTitle');
    if (jobTitleStr.isEmpty) jobTitleStr = _t(sp['jobTitle']?.toString() ?? '');

    String rawSalonName = sp['salonName']?.toString() ?? '';
    String salonNameStr = (rawSalonName.isEmpty || rawSalonName.contains('Անկախ') || rawSalonName.contains('Freelance') || rawSalonName.contains('Частный'))
        ? _t('independent')
        : _getLocalizedField(sp, 'salonName');
    if (salonNameStr.isEmpty) salonNameStr = _t(rawSalonName);

    return GestureDetector(
      onTap: () => _showSpecialistDetails(sp),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: _buildImage(sp['avatarUrl'], width: 50, height: 50, icon: Icons.person_rounded),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                          const SizedBox(width: 2),
                          Text(
                            '${sp['rating'] ?? 5.0}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$categoryStr • $salonNameStr',
                    style: const TextStyle(color: Colors.grey, fontSize: 10),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          jobTitleStr.isNotEmpty
                              ? jobTitleStr
                              : '${sp['experienceYears'] ?? 0} ${_t('years')}',
                          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 9),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 15),
            ),
          ],
        ),
      ),
    );
  }
}
