import 'package:flutter/material.dart';
import '../../../../core/services/auth_token_service.dart';
import '../../../../core/services/favorites_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../bookings/my_bookings_page.dart';
import '../../profile/profile_page.dart';
import '../../profile/specialist_offers_page.dart';
import '../../specialists/specialist_services_page.dart';
import '../../splash/splash_page.dart';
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
    if (index == 9) {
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
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Color(0xFFEF4444)),
            SizedBox(width: 10),
            Text('Log out', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: const Text('Are you sure you want to log out of your salon account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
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

  String _getSectionTitle(int index) {
    switch (index) {
      case 0:
        return 'Overview';
      case 1:
        return 'Bookings';
      case 2:
        return 'Team';
      case 3:
        return 'Branches';
      case 4:
        return 'Services';
      case 5:
        return 'Categories';
      case 6:
        return 'Resources';
      case 7:
        return 'Offers';
      case 8:
        return 'Settings';
      default:
        return 'Overview';
    }
  }

  Widget _buildSectionContent() {
    switch (_selectedIndex) {
      case 0:
        return const SalonDashboardWidget();
      case 1:
        return const MyBookingsPage();
      case 2:
        return _buildGenericSection('Team', Icons.people_outline_rounded, 'Manage your salon team and specialists');
      case 3:
        return _buildGenericSection('Branches', Icons.location_on_outlined, 'Manage your salon locations and branches');
      case 4:
        return const SpecialistServicesPage();
      case 5:
        return _buildGenericSection('Categories', Icons.format_list_bulleted_rounded, 'Manage service categories and catalog');
      case 6:
        return _buildGenericSection('Resources', Icons.badge_outlined, 'Manage workplace resources and equipment');
      case 7:
        return const SpecialistOffersPage();
      case 8:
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
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: const Color(0xFFF8F9FD),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.menu_rounded, color: AppColors.textPrimary, size: 24),
              onPressed: () {
                _scaffoldKey.currentState?.openDrawer();
              },
            ),
            title: Text(
              _getSectionTitle(_selectedIndex),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            centerTitle: false,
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
        );
      },
    );
  }
}
