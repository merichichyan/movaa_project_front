import 'package:flutter/material.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../core/services/auth_token_service.dart';
import '../../../../core/services/favorites_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../bookings/my_bookings_page.dart';
import '../../profile/profile_page.dart';
import '../../profile/specialist_offers_page.dart';
import '../../splash/splash_page.dart';
import '../salon_branches_page.dart';
import '../salon_resources_page.dart';
import '../salon_team_page.dart';
import 'salon_dashboard_widget.dart';
import 'salon_side_menu_drawer.dart';

class SalonMainLayout extends StatefulWidget {
  const SalonMainLayout({super.key});

  @override
  State<SalonMainLayout> createState() => _SalonMainLayoutState();
}

class _SalonMainLayoutState extends State<SalonMainLayout> {
  int _selectedIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _onMenuItemSelected(int index) {
    if (index == 8) {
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
      message: 'Վստա՞հ եք, որ ցանկանում եք դուրս գալ Ձեր սրահի հաշվից:',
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


  Widget _buildSectionContent() {
    switch (_selectedIndex) {
      case 0:
        return const SalonDashboardWidget();
      case 1:
        return const MyBookingsPage();
      case 2:
        return const SalonTeamPage();
      case 3:
        return const SalonBranchesPage();
      case 4:
        return _buildGenericSection('Services', Icons.design_services_outlined, 'Manage salon services');
      case 5:
        return const SalonResourcesPage();
      case 6:
        return const SpecialistOffersPage();
      case 7:
        return const ProfilePage();
      default:
        return const SalonDashboardWidget();
    }
  }

  Widget _buildGenericSection(String title, IconData icon, String subtitle) {
    return Container(
      color: const Color(0xFFF8F9FD),
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F0FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 28, color: const Color(0xFF6E4AFF)),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFF1F5F9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 64, color: const Color(0xFFC4B5FD)),
                  const SizedBox(height: 16),
                  Text(
                    '$title Management',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Full $title features and details are active.',
                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1024;

        if (isDesktop) {
          return Scaffold(
            backgroundColor: const Color(0xFFF8F9FD),
            body: Row(
              children: [
                // Persistent Sidebar on Desktop
                SalonSideMenuDrawer(
                  selectedIndex: _selectedIndex,
                  onItemSelected: _onMenuItemSelected,
                  onLogout: _showLogoutConfirmation,
                  isHeaderVisible: true,
                ),
                const VerticalDivider(width: 1, color: Color(0xFFF1F5F9)),
                // Main Section Content
                Expanded(
                  child: _buildSectionContent(),
                ),
              ],
            ),
          );
        }

        // Mobile / Tablet Drawer Layout (360px to 1023px)
        int currentBottomNavIndex = 0;
        if (_selectedIndex == 1) {
          currentBottomNavIndex = 1;
        } else if (_selectedIndex == 2) {
          currentBottomNavIndex = 2;
        } else if (_selectedIndex == 3) {
          currentBottomNavIndex = 3;
        } else if (_selectedIndex == 7) {
          currentBottomNavIndex = 4;
        }

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: const Color(0xFFF8F9FD),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0.5,
            leading: IconButton(
              icon: const Icon(Icons.menu_rounded, color: AppColors.textPrimary, size: 26),
              tooltip: 'Մենյու',
              onPressed: () {
                _scaffoldKey.currentState?.openDrawer();
              },
            ),
            title: const Text(
              'Սրահի Էջ',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          drawer: Drawer(
            width: 260,
            child: SalonSideMenuDrawer(
              selectedIndex: _selectedIndex,
              onItemSelected: _onMenuItemSelected,
              onLogout: _showLogoutConfirmation,
              isHeaderVisible: true,
            ),
          ),
          body: SafeArea(
            child: _buildSectionContent(),
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: currentBottomNavIndex,
            onTap: (index) {
              int targetIndex = 0;
              if (index == 1) {
                targetIndex = 1;
              } else if (index == 2) {
                targetIndex = 2;
              } else if (index == 3) {
                targetIndex = 3;
              } else if (index == 4) {
                targetIndex = 7;
              }
              setState(() {
                _selectedIndex = targetIndex;
              });
            },
            selectedItemColor: const Color(0xFF6E4AFF),
            unselectedItemColor: Colors.grey,
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.grid_view_rounded), label: 'Գլխավոր'),
              BottomNavigationBarItem(icon: Icon(Icons.calendar_month_rounded), label: 'Ամրագրումներ'),
              BottomNavigationBarItem(icon: Icon(Icons.people_alt_rounded), label: 'Աշխատակազմ'),
              BottomNavigationBarItem(icon: Icon(Icons.location_on_rounded), label: 'Մասնաճյուղեր'),
              BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), label: 'Պրոֆիլ'),
            ],
          ),
        );
      },
    );
  }
}
