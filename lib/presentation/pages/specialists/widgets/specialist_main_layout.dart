import 'package:flutter/material.dart';
import '../../../../core/l10n/language_controller.dart';
import '../../../../core/services/auth_token_service.dart';
import '../../../../core/services/favorites_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../bookings/my_bookings_page.dart';
import '../../profile/profile_page.dart';
import '../../profile/specialist_offers_page.dart';
import '../../splash/splash_page.dart';
import 'specialist_dashboard_widget.dart';

class SpecialistMainLayout extends StatefulWidget {
  const SpecialistMainLayout({super.key});

  @override
  State<SpecialistMainLayout> createState() => _SpecialistMainLayoutState();
}

class _SpecialistMainLayoutState extends State<SpecialistMainLayout> {
  int _selectedIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _specialistName = 'Մասնագետ';

  @override
  void initState() {
    super.initState();
    _loadSpecialistData();
  }

  Future<void> _loadSpecialistData() async {
    try {
      final userData = await AuthTokenService.getUserData();
      if (userData != null && mounted) {
        setState(() {
          _specialistName = userData['name'] ?? userData['fullName'] ?? userData['email']?.toString().split('@').first ?? 'Մասնագետ';
        });
      }
    } catch (_) {}
  }

  void _onMenuItemSelected(int index) {
    if (index == 4) {
      _showLogoutConfirmation();
      return;
    }
    setState(() {
      _selectedIndex = index;
    });
    if (_scaffoldKey.currentState?.isDrawerOpen == true) {
      Navigator.pop(context);
    }
  }

  Future<void> _showLogoutConfirmation() async {
    final result = await AppConfirmDialog.show(
      context: context,
      title: 'Ելք համակարգից',
      message: 'Վստա՞հ եք, որ ցանկանում եք դուրս գալ Ձեր մասնագետի հաշվից:',
      confirmText: 'Դուրս գալ',
      cancelText: 'Չեղարկել',
      isDanger: true,
      icon: Icons.logout_rounded,
    );

    if (result == true && mounted) {
      await AuthTokenService.clearSession();
      await FavoritesService.instance.clearFavorites('');
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const SplashPage()),
          (route) => false,
        );
      }
    }
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return const SpecialistDashboardWidget();
      case 1:
        return const MyBookingsPage();
      case 2:
        return const SpecialistOffersPage();
      case 3:
        return const ProfilePage();
      default:
        return const SpecialistDashboardWidget();
    }
  }

  String _tr(String hy, String en, String ru) {
    final lang = LanguageController.instance.currentLanguageCode;
    if (lang == 'en') return en;
    if (lang == 'ru') return ru;
    return hy;
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 1024;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: AppColors.textPrimary, size: 26),
          tooltip: _tr('Մենյու', 'Menu', 'Меню'),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Text(
          _tr('Մասնագետի Էջ', 'Specialist Portal', 'Портал специалиста'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined, color: AppColors.primary, size: 26),
            tooltip: _tr('Իմ Էջը', 'Profile', 'Профиль'),
            onPressed: () {
              setState(() => _selectedIndex = 3);
            },
          ),
        ],
      ),
      drawer: Drawer(
        width: 270,
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF6E4AFF), Color(0xFF906BFF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.white24,
                      child: Icon(Icons.person_rounded, color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _specialistName,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _tr('Մասնագետ', 'Specialist', 'Специалист'),
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // Menu items
              ListTile(
                leading: Icon(Icons.grid_view_rounded, color: _selectedIndex == 0 ? AppColors.primary : Colors.grey),
                title: Text(_tr('Գլխավոր (Վիճակագրություն)', 'Overview', 'Обзор'), style: TextStyle(fontWeight: _selectedIndex == 0 ? FontWeight.bold : FontWeight.normal)),
                selected: _selectedIndex == 0,
                selectedTileColor: AppColors.primary.withValues(alpha: 0.1),
                onTap: () => _onMenuItemSelected(0),
              ),
              ListTile(
                leading: Icon(Icons.calendar_month_rounded, color: _selectedIndex == 1 ? AppColors.primary : Colors.grey),
                title: Text(_tr('Ամրագրումներ', 'Bookings', 'Бронирования'), style: TextStyle(fontWeight: _selectedIndex == 1 ? FontWeight.bold : FontWeight.normal)),
                selected: _selectedIndex == 1,
                selectedTileColor: AppColors.primary.withValues(alpha: 0.1),
                onTap: () => _onMenuItemSelected(1),
              ),
              ListTile(
                leading: Icon(Icons.local_offer_rounded, color: _selectedIndex == 2 ? AppColors.primary : Colors.grey),
                title: Text(_tr('Զեղչեր և Առաջարկներ', 'Discounts & Offers', 'Скидки и Акции'), style: TextStyle(fontWeight: _selectedIndex == 2 ? FontWeight.bold : FontWeight.normal)),
                selected: _selectedIndex == 2,
                selectedTileColor: AppColors.primary.withValues(alpha: 0.1),
                onTap: () => _onMenuItemSelected(2),
              ),
              ListTile(
                leading: Icon(Icons.person_rounded, color: _selectedIndex == 3 ? AppColors.primary : Colors.grey),
                title: Text(_tr('Իմ Էջը / Պրոֆիլ', 'Profile', 'Профиль'), style: TextStyle(fontWeight: _selectedIndex == 3 ? FontWeight.bold : FontWeight.normal)),
                selected: _selectedIndex == 3,
                selectedTileColor: AppColors.primary.withValues(alpha: 0.1),
                onTap: () => _onMenuItemSelected(3),
              ),
              const Spacer(),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                title: Text(_tr('Ելք', 'Log out', 'Выйти'), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                onTap: () => _onMenuItemSelected(4),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
      bottomNavigationBar: isMobile
          ? BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: (index) => setState(() => _selectedIndex = index),
              selectedItemColor: AppColors.primary,
              unselectedItemColor: Colors.grey,
              type: BottomNavigationBarType.fixed,
              items: [
                BottomNavigationBarItem(icon: const Icon(Icons.grid_view_rounded), label: _tr('Գլխավոր', 'Home', 'Главная')),
                BottomNavigationBarItem(icon: const Icon(Icons.calendar_month_rounded), label: _tr('Ժամադրումներ', 'Bookings', 'Записи')),
                BottomNavigationBarItem(icon: const Icon(Icons.local_offer_rounded), label: _tr('Զեղչեր', 'Offers', 'Скидки')),
                BottomNavigationBarItem(icon: const Icon(Icons.person_outline_rounded), label: _tr('Պրոֆիլ', 'Profile', 'Профиль')),
              ],
            )
          : null,
    );
  }
}
