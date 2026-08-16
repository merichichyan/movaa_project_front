import 'package:flutter/material.dart';
import '../../../../core/l10n/language_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/auth_token_service.dart';

class SalonMenuItemData {
  final String titleEn;
  final String titleHy;
  final String titleRu;
  final IconData icon;
  final int index;
  final String? badgeText;

  const SalonMenuItemData({
    required this.titleEn,
    required this.titleHy,
    required this.titleRu,
    required this.icon,
    required this.index,
    this.badgeText,
  });

  String getTitle(String langCode) {
    if (langCode == 'hy') return titleHy;
    if (langCode == 'ru') return titleRu;
    return titleEn;
  }
}

class SalonSideMenuDrawer extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final VoidCallback? onLogout;
  final bool isHeaderVisible;

  const SalonSideMenuDrawer({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
    this.onLogout,
    this.isHeaderVisible = true,
  });

  @override
  State<SalonSideMenuDrawer> createState() => _SalonSideMenuDrawerState();
}

class _SalonSideMenuDrawerState extends State<SalonSideMenuDrawer> {
  String _salonName = 'Արևիկ գեղեցկության սրահ';

  @override
  void initState() {
    super.initState();
    _loadSalonData();
  }

  Future<void> _loadSalonData() async {
    try {
      final userData = await AuthTokenService.getUserData();
      if (userData != null) {
        final name = userData['name'] ?? userData['fullName'] ?? userData['organizationName'];
        if (name != null && name.toString().isNotEmpty) {
          if (mounted) {
            setState(() {
              _salonName = name.toString();
            });
          }
        }
      }
    } catch (_) {}
  }

  // Group 1: Overview & Activity
  static const List<SalonMenuItemData> overviewItems = [
    SalonMenuItemData(
      titleEn: 'Overview',
      titleHy: 'Գլխավոր',
      titleRu: 'Обзор',
      icon: Icons.grid_view_rounded,
      index: 0,
    ),
    SalonMenuItemData(
      titleEn: 'Bookings',
      titleHy: 'Ամրագրումներ',
      titleRu: 'Бронирования',
      icon: Icons.calendar_month_rounded,
      index: 1,
    ),
  ];

  // Group 2: Business & Team Management
  static const List<SalonMenuItemData> managementItems = [
    SalonMenuItemData(
      titleEn: 'Team',
      titleHy: 'Աշխատակազմ',
      titleRu: 'Команда',
      icon: Icons.people_alt_rounded,
      index: 2,
    ),
    SalonMenuItemData(
      titleEn: 'Branches',
      titleHy: 'Մասնաճյուղեր',
      titleRu: 'Филиалы',
      icon: Icons.location_on_rounded,
      index: 3,
    ),
    SalonMenuItemData(
      titleEn: 'Services',
      titleHy: 'Ծառայություններ',
      titleRu: 'Услуги',
      icon: Icons.design_services_rounded,
      index: 4,
    ),
    SalonMenuItemData(
      titleEn: 'Categories',
      titleHy: 'Կատեգորիաներ',
      titleRu: 'Категории',
      icon: Icons.category_rounded,
      index: 5,
    ),
    SalonMenuItemData(
      titleEn: 'Resources',
      titleHy: 'Ռեսուրսներ',
      titleRu: 'Ресурсы',
      icon: Icons.inventory_2_rounded,
      index: 6,
    ),
    SalonMenuItemData(
      titleEn: 'Discounts & Offers',
      titleHy: 'Զեղչեր',
      titleRu: 'Скидки',
      icon: Icons.local_offer_rounded,
      index: 7,
    ),
  ];

  // Group 3: System & Account
  static const List<SalonMenuItemData> systemItems = [
    SalonMenuItemData(
      titleEn: 'Settings',
      titleHy: 'Կարգավորումներ',
      titleRu: 'Настройки',
      icon: Icons.settings_rounded,
      index: 8,
    ),
    SalonMenuItemData(
      titleEn: 'Log out',
      titleHy: 'Ելք',
      titleRu: 'Выйти',
      icon: Icons.logout_rounded,
      index: 9,
    ),
  ];

  String _getSectionHeader(String section, String langCode) {
    if (section == 'overview') {
      if (langCode == 'hy') return 'ԳԼԽԱՎՈՐ';
      if (langCode == 'ru') return 'ГЛАВНАЯ';
      return 'MAIN MENU';
    } else if (section == 'management') {
      if (langCode == 'hy') return 'ԿԱՌԱՎԱՐՈՒՄ';
      if (langCode == 'ru') return 'УПРАВЛЕНИЕ';
      return 'MANAGEMENT';
    } else {
      if (langCode == 'hy') return 'ՀԱՄԱԿԱՐԳ';
      if (langCode == 'ru') return 'СИСТЕМА';
      return 'SYSTEM';
    }
  }

  @override
  Widget build(BuildContext context) {
    final langCode = LanguageController.instance.value.languageCode;

    return Container(
      width: 260,
      height: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Color(0xFFF1F5F9), width: 1)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // ── Header Section ──
            if (widget.isHeaderVisible) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6E4AFF), Color(0xFF906BFF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF6E4AFF).withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Movaa',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    if (Scaffold.maybeOf(context)?.isDrawerOpen == true)
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B), size: 22),
                        tooltip: 'Close Menu',
                        onPressed: () {
                          Scaffold.of(context).closeDrawer();
                        },
                      ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              const SizedBox(height: 12),
            ],

            // ── Nav Items List ──
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle(_getSectionHeader('overview', langCode)),
                    const SizedBox(height: 6),
                    ...overviewItems.map((item) => _buildMenuItem(item, langCode)),

                    const SizedBox(height: 18),
                    _buildSectionTitle(_getSectionHeader('management', langCode)),
                    const SizedBox(height: 6),
                    ...managementItems.map((item) => _buildMenuItem(item, langCode)),

                    const SizedBox(height: 18),
                    _buildSectionTitle(_getSectionHeader('system', langCode)),
                    const SizedBox(height: 6),
                    ...systemItems.map((item) => _buildMenuItem(item, langCode)),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // ── Footer Profile Card ──
            Padding(
              padding: const EdgeInsets.all(14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF8F9FD), Color(0xFFF3F0FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFEDE8FF)),
                ),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFF6E4AFF).withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.person_rounded, color: Color(0xFF6E4AFF), size: 20),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 1.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _salonName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Text(
                            'Online Partner',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF10B981),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 4, top: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Color(0xFF94A3B8),
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildMenuItem(SalonMenuItemData item, String langCode) {
    final isSelected = widget.selectedIndex == item.index;
    final isLogout = item.index == 9;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (isLogout && widget.onLogout != null) {
              widget.onLogout!();
            } else {
              widget.onItemSelected(item.index);
            }
          },
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              gradient: isSelected
                  ? const LinearGradient(
                      colors: [Color(0xFFF3F0FF), Color(0xFFFAF8FF)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    )
                  : null,
              color: isSelected ? null : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: isSelected
                  ? Border.all(color: Color(0xFF6E4AFF).withValues(alpha: 0.2), width: 1)
                  : Border.all(color: Colors.transparent, width: 1),
            ),
            child: Row(
              children: [
                // Active Vertical Indicator Strip
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: isSelected ? 4 : 0,
                  height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6E4AFF),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                SizedBox(width: isSelected ? 10 : 4),
                Icon(
                  item.icon,
                  size: 20,
                  color: isSelected
                      ? const Color(0xFF6E4AFF)
                      : (isLogout ? const Color(0xFFEF4444) : const Color(0xFF64748B)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.getTitle(langCode),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? const Color(0xFF6E4AFF)
                          : (isLogout ? const Color(0xFFEF4444) : const Color(0xFF334155)),
                      letterSpacing: -0.1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (item.badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6E4AFF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      item.badgeText!,
                      style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

