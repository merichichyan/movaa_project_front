import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/services/auth_token_service.dart';
import '../../../core/services/favorites_service.dart';
import '../../../core/theme/app_colors.dart';
import '../bookings/my_bookings_page.dart';
import '../profile/profile_page.dart';
import '../salons/salon_details_page.dart';
import '../salons/widgets/salon_main_layout.dart';
import '../specialists/specialist_details_page.dart';
import '../specialists/specialist_services_page.dart';
import '../specialists/specialists_list_page.dart';
import '../specialists/widgets/specialist_dashboard_widget.dart';
import 'cubit/home_page_cubit.dart';
import 'cubit/home_page_state.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _isLoadingRole = true;
  bool _isSalon = false;
  bool _isSpecialist = false;

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  Future<void> _checkUserRole() async {
    final userData = await AuthTokenService.getUserData();
    if (mounted) {
      if (userData != null) {
        final role = (userData['role'] ?? '').toString().toLowerCase();
        final isSalonFlag = role == 'salon' || role == 'organization' || userData['isSalon'] == true;
        final isSpecFlag = (role == 'specialist' || userData['isSpecialist'] == true) && !isSalonFlag;
        setState(() {
          _isSalon = isSalonFlag;
          _isSpecialist = isSpecFlag;
          _isLoadingRole = false;
        });
      } else {
        setState(() {
          _isLoadingRole = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingRole) {
      return const Scaffold(
        backgroundColor: Color(0xFFFAFAFC),
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_isSalon) {
      return const SalonMainLayout();
    }

    if (_isSpecialist) {
      return const SpecialistDashboardWidget();
    }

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
  final TextEditingController _searchController = TextEditingController();
  bool _isSalon = false;
  bool _isSpecialist = false;

  @override
  void initState() {
    super.initState();
    LanguageController.instance.addListener(_onLanguageChanged);
    _loadUserData();
  }

  void _loadUserData() async {
    await FavoritesService.instance.loadUserFavorites();
    final userData = await AuthTokenService.getUserData();
    if (mounted && userData != null) {
      final role = (userData['role'] ?? '').toString().toLowerCase();
      final isSalonFlag = role == 'salon' || role == 'organization' || userData['isSalon'] == true;
      final isSpecFlag = (role == 'specialist' || userData['isSpecialist'] == true) && !isSalonFlag;
      setState(() {
        _isSalon = isSalonFlag;
        _isSpecialist = isSpecFlag;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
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

  void _showSpecialistDetails(Map<String, dynamic> sp) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SpecialistDetailsPage(specialist: sp),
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

        return AnimatedBuilder(
          animation: FavoritesService.instance,
          builder: (context, _) {
            return Scaffold(
              backgroundColor: const Color(0xFFFAFAFC),
              body: LayoutBuilder(
                builder: (context, constraints) {
                  Widget bodyWidget;
                  if (loadedState.currentNavIndex == 0) {
                    bodyWidget = _buildHomeTab(
                      context,
                      loadedState,
                      salons,
                      specialists,
                      categories,
                      remoteCategories,
                    );
                  } else if (loadedState.currentNavIndex == 1) {
                    bodyWidget = const MyBookingsPage();
                  } else if (loadedState.currentNavIndex == 2) {
                    bodyWidget = _buildFavoritesTab(salons, specialists, remoteCategories);
                  } else if (loadedState.currentNavIndex == 3) {
                    bodyWidget = const ProfilePage();
                  } else if (loadedState.currentNavIndex == 4) {
                    bodyWidget = const SpecialistServicesPage();
                  } else {
                    bodyWidget = const SizedBox();
                  }

                  return SafeArea(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1200),
                        child: bodyWidget,
                      ),
                    ),
                  );
                },
              ),
              bottomNavigationBar: (MediaQuery.of(context).size.width < 1024 && !_isSalon)
                  ? () {
                      final List<BottomNavigationBarItem> items;
                      if (_isSalon) {
                        items = [
                          BottomNavigationBarItem(icon: const Icon(Icons.home_rounded), label: _t('navHome')),
                          BottomNavigationBarItem(icon: const Icon(Icons.person_outline_rounded), label: _t('navProfile')),
                        ];
                      } else {
                        items = [
                          BottomNavigationBarItem(icon: const Icon(Icons.home_rounded), label: _t('navHome')),
                          BottomNavigationBarItem(icon: const Icon(Icons.calendar_today_rounded), label: _t('navBookings')),
                          if (!_isSpecialist)
                            BottomNavigationBarItem(icon: const Icon(Icons.favorite_border_rounded), label: _t('favorites'))
                          else
                            BottomNavigationBarItem(icon: const Icon(Icons.design_services_rounded), label: _t('tabServices')),
                          BottomNavigationBarItem(icon: const Icon(Icons.person_outline_rounded), label: _t('navProfile')),
                        ];
                      }

                      int displayIndex = loadedState.currentNavIndex;
                      if (_isSalon) {
                        displayIndex = (displayIndex == 3) ? 1 : 0;
                      } else if (_isSpecialist) {
                        if (displayIndex == 1) {
                          displayIndex = 1;
                        } else if (displayIndex == 4) {
                          displayIndex = 2;
                        } else if (displayIndex == 3) {
                          displayIndex = 3;
                        } else {
                          displayIndex = 0;
                        }
                      } else if (displayIndex > 3) {
                        displayIndex = 0;
                      }

                      return BottomNavigationBar(
                        currentIndex: displayIndex,
                        onTap: (index) {
                          int targetIndex = index;
                          if (_isSalon) {
                            targetIndex = (index == 1) ? 3 : 0;
                          } else if (_isSpecialist) {
                            if (index == 1) {
                              targetIndex = 1;
                            } else if (index == 2) {
                              targetIndex = 4;
                            } else if (index == 3) {
                              targetIndex = 3;
                            } else {
                              targetIndex = 0;
                            }
                          }
                          context.read<HomePageCubit>().changeNavIndex(targetIndex);
                        },
                        selectedItemColor: AppColors.primary,
                        unselectedItemColor: const Color(0xFF9A9AB0),
                        type: BottomNavigationBarType.fixed,
                        selectedFontSize: 10,
                        unselectedFontSize: 10,
                        items: items,
                      );
                    }()
                  : null,
            );
          },
        );
      },
    );
  }

  Widget _buildHomeTab(
    BuildContext context,
    HomePageLoaded loadedState,
    List<dynamic> salons,
    List<dynamic> specialists,
    List<Map<String, dynamic>> categories,
    List<dynamic> remoteCategories,
  ) {
    final filteredSalons = _getFilteredSalons(
      salons,
      categories,
      loadedState.selectedCategoryIndex,
      loadedState.searchQuery,
    );
    final filteredSpecialists = _getFilteredSpecialists(
      specialists,
      categories,
      loadedState.selectedCategoryIndex,
      loadedState.searchQuery,
    );

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHomeHeader(context, loadedState, categories),
          const SizedBox(height: 16),
          if (loadedState.offers.isNotEmpty) ...[
            _buildOffersCarousel(loadedState.offers),
            const SizedBox(height: 16),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              _t('tabSalons'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (filteredSalons.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                _t('noSalons'),
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),
            )
          else
            SizedBox(
              height: 200,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: filteredSalons.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (ctx, i) => _buildSalonCard(filteredSalons[i]),
              ),
            ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _t('tabStaff'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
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
                  child: Text(
                    _t('seeAll'),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          if (filteredSpecialists.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                _t('noSpecialists'),
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: filteredSpecialists.length > 5 ? 5 : filteredSpecialists.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (ctx, i) => _buildSpecialistRowItem(filteredSpecialists[i]),
            ),
        ],
      ),
    );
  }

  Widget _buildHomeHeader(
    BuildContext context,
    HomePageLoaded loadedState,
    List<Map<String, dynamic>> categories,
  ) {
    if (_searchController.text != loadedState.searchQuery) {
      _searchController.text = loadedState.searchQuery;
      _searchController.selection = TextSelection.fromPosition(
        TextPosition(offset: _searchController.text.length),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Movaa',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(23),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.search_rounded, color: Colors.grey, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      context.read<HomePageCubit>().updateSearchQuery(val);
                    },
                    style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: _t('searchHint'),
                      hintStyle: const TextStyle(color: Colors.grey, fontSize: 12),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (loadedState.searchQuery.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      context.read<HomePageCubit>().updateSearchQuery('');
                    },
                    child: const Icon(Icons.cancel_rounded, color: Colors.grey, size: 18),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final isSelected = loadedState.selectedCategoryIndex == i;
                final cat = categories[i];
                return InkWell(
                  onTap: () {
                    context.read<HomePageCubit>().selectCategory(i);
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          cat['icon'] as IconData,
                          size: 14,
                          color: isSelected ? AppColors.primary : Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          cat['label'],
                          style: TextStyle(
                            color: isSelected ? AppColors.primary : Colors.white,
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
        ],
      ),
    );
  }

  Widget _buildSalonCard(Map<String, dynamic> salon) {
    final String name = _getLocalizedField(salon, 'name');
    final String salonName = name.isNotEmpty ? name : (salon['name']?.toString() ?? 'Salon');
    final String address = salon['address']?.toString() ?? salon['location']?.toString() ?? '';
    final String category = salon['category']?.toString() ?? '';
    final String image = salon['logoUrl']?.toString() ?? salon['imageUrl']?.toString() ?? salon['image']?.toString() ?? '';
    final String salonId = salon['id']?.toString() ?? '';
    final bool isFav = FavoritesService.instance.isSalonFavorite(salonId);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SalonDetailsPage(salon: salon),
          ),
        );
      },
      child: Container(
        width: 170,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF0EFF5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                  child: SizedBox(
                    width: 170,
                    height: 100,
                    child: _buildImage(image, width: 170, height: 100, icon: Icons.store_rounded),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () {
                      if (salonId.isNotEmpty) {
                        FavoritesService.instance.toggleSalonFavorite(salonId);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        size: 16,
                        color: isFav ? Colors.red : Colors.grey,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    salonName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  if (category.isNotEmpty)
                    Text(
                      category,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 13),
                      const SizedBox(width: 3),
                      Text(
                        '${salon['rating'] ?? 5.0}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                      ),
                      if (address.isNotEmpty) ...[
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '• $address',
                            style: const TextStyle(color: Colors.grey, fontSize: 10),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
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

  Widget _buildOffersCarousel(List<dynamic> offers) {
    return SizedBox(
      height: 120,
      child: PageView.builder(
        controller: PageController(viewportFraction: 0.92),
        itemCount: offers.length,
        itemBuilder: (context, index) {
          final offer = offers[index];
          final title = offer is Map ? (offer['title'] ?? offer['name'] ?? '').toString() : offer.toString();
          final desc = offer is Map ? (offer['description'] ?? offer['subtitle'] ?? '').toString() : '';
          final imageUrl = offer is Map ? (offer['imageUrl'] ?? offer['image'] ?? '').toString() : '';

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF8B5CF6), Color(0xFF6366F1)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.indigo.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title.isNotEmpty ? title : 'Special Offer',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (desc.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          desc,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (imageUrl.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 65,
                      height: 65,
                      child: _buildImage(imageUrl, width: 65, height: 65, icon: Icons.local_offer_rounded),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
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
      return _buildEmptyState(_t('noSalons'), Icons.store_outlined);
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
            child: Text(
              _t('favorites'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
          ),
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
    final String name = _getLocalizedField(salon, 'name');
    final String salonName = name.isNotEmpty ? name : (salon['name']?.toString() ?? 'Salon');
    final String address = salon['address']?.toString() ?? salon['location']?.toString() ?? '';
    final String category = salon['category']?.toString() ?? '';
    final String image = salon['logoUrl']?.toString() ?? salon['imageUrl']?.toString() ?? salon['image']?.toString() ?? '';
    final String salonId = salon['id']?.toString() ?? '';

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SalonDetailsPage(salon: salon),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF0EFF5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 60,
                height: 60,
                child: _buildImage(image, width: 60, height: 60, icon: Icons.store_rounded),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    salonName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  if (category.isNotEmpty)
                    Text(
                      category,
                      style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  if (address.isNotEmpty)
                    Text(
                      address,
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () {
                if (salonId.isNotEmpty) {
                  FavoritesService.instance.toggleSalonFavorite(salonId);
                }
              },
              child: const Padding(
                padding: EdgeInsets.all(4.0),
                child: Icon(
                  Icons.favorite_rounded,
                  color: Colors.red,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 4),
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
    final String spId = sp['id']?.toString() ?? '';
    final bool isFav = FavoritesService.instance.isSpecialistFavorite(spId);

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
              color: Colors.black.withValues(alpha: 0.02),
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
            GestureDetector(
              onTap: () {
                if (spId.isNotEmpty) {
                  FavoritesService.instance.toggleSpecialistFavorite(spId);
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: isFav ? Colors.red : Colors.grey,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

