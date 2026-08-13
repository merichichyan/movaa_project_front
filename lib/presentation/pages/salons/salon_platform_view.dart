import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import 'salon_branch_context.dart';
import 'salon_dashboard_view.dart';
import 'salon_team_view.dart';
import 'salon_branches_view.dart';
import 'salon_services_view.dart';
import 'salon_resources_view.dart';
import 'salon_discounts_view.dart';
import 'salon_settings_view.dart';

class SalonPlatformView extends StatefulWidget {
  final Map<String, dynamic> organizationData;

  const SalonPlatformView({
    super.key,
    required this.organizationData,
  });

  @override
  State<SalonPlatformView> createState() => _SalonPlatformViewState();
}

class _SalonPlatformViewState extends State<SalonPlatformView> {
  int _activeTabIndex = 0;
  final SalonBranchContext _branchContext = SalonBranchContext();

  @override
  void initState() {
    super.initState();
    _branchContext.setBranches([
      {'id': 'b1', 'name': 'Կոմիտաս'},
      {'id': 'b2', 'name': 'Արաբկիր'},
      {'id': 'b3', 'name': 'Կենտրոն'},
    ]);
    _branchContext.addListener(_onBranchContextChanged);
  }

  @override
  void dispose() {
    _branchContext.removeListener(_onBranchContextChanged);
    super.dispose();
  }

  void _onBranchContextChanged() {
    if (mounted) setState(() {});
  }

  void _selectTab(int index) {
    setState(() => _activeTabIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final orgName = widget.organizationData['name'] ?? widget.organizationData['fullName'] ?? 'Beauty House';

    return Scaffold(
      backgroundColor: const Color(0xFFAFAFAF).withValues(alpha: 0.06),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  // Org Logo & Name
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.storefront_rounded, color: AppColors.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        orgName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),

                  // Global Branch Context Header Dropdown
                  PopupMenuButton<BranchContextOption>(
                    initialValue: _branchContext.currentBranch,
                    onSelected: (branch) {
                      _branchContext.selectBranch(branch);
                    },
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    itemBuilder: (context) {
                      return [
                        ..._branchContext.availableBranches.map((b) {
                          return PopupMenuItem<BranchContextOption>(
                            value: b,
                            child: Row(
                              children: [
                                Icon(
                                  b.isAllBranches ? Icons.grid_view_rounded : Icons.storefront_outlined,
                                  size: 18,
                                  color: b.id == _branchContext.currentBranch.id ? AppColors.primary : Colors.grey,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  b.name,
                                  style: TextStyle(
                                    fontWeight: b.id == _branchContext.currentBranch.id ? FontWeight.bold : FontWeight.normal,
                                    color: b.id == _branchContext.currentBranch.id ? AppColors.primary : AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ];
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _branchContext.isAllBranches ? Icons.grid_view_rounded : Icons.storefront_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _branchContext.currentBranch.name,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_drop_down_rounded, color: AppColors.primary, size: 20),
                        ],
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Quick User Info Badge
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primaryLight,
                    child: Text(
                      orgName.isNotEmpty ? orgName[0].toUpperCase() : 'S',
                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 768;

          return Column(
            children: [
              // Desktop Tab Header
              if (isDesktop)
                Container(
                  color: Colors.white,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _buildNavTab(0, 'Գլխավոր (Dashboard)', Icons.dashboard_outlined),
                        _buildNavTab(1, 'Թիմ (Team)', Icons.people_outline_rounded),
                        _buildNavTab(2, 'Մասնաճյուղեր', Icons.storefront_outlined),
                        _buildNavTab(3, 'Ծառայություններ', Icons.design_services_outlined),
                        _buildNavTab(4, 'Ռեսուրսներ', Icons.precision_manufacturing_outlined),
                        _buildNavTab(5, 'Զեղչեր', Icons.local_offer_outlined),
                        _buildNavTab(6, 'Կարգավորումներ', Icons.settings_outlined),
                      ],
                    ),
                  ),
                ),

              // Active Tab Content View
              Expanded(
                child: IndexedStack(
                  index: _activeTabIndex,
                  children: [
                    SalonDashboardView(
                      organizationData: widget.organizationData,
                      onAddSpecialist: () => _selectTab(1),
                      onAddBranch: () => _selectTab(2),
                      onAddService: () => _selectTab(3),
                      onAddResource: () => _selectTab(4),
                      onCreateDiscount: () => _selectTab(5),
                    ),
                    SalonTeamView(organizationData: widget.organizationData),
                    SalonBranchesView(organizationData: widget.organizationData),
                    SalonServicesView(organizationData: widget.organizationData),
                    SalonResourcesView(organizationData: widget.organizationData),
                    SalonDiscountsView(organizationData: widget.organizationData),
                    SalonSettingsView(organizationData: widget.organizationData),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      // Mobile Bottom Navigation Bar (< 768px)
      bottomNavigationBar: MediaQuery.of(context).size.width < 768
          ? BottomNavigationBar(
              currentIndex: _activeTabIndex > 3 ? 3 : _activeTabIndex,
              onTap: (idx) {
                if (idx == 3) {
                  _showMobileMoreMenu(context);
                } else {
                  _selectTab(idx);
                }
              },
              selectedItemColor: AppColors.primary,
              unselectedItemColor: Colors.grey,
              type: BottomNavigationBarType.fixed,
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), label: 'Գլխավոր'),
                BottomNavigationBarItem(icon: Icon(Icons.people_outline_rounded), label: 'Թիմ'),
                BottomNavigationBarItem(icon: Icon(Icons.storefront_outlined), label: 'Մասնաճյուղեր'),
                BottomNavigationBarItem(icon: Icon(Icons.more_horiz_rounded), label: 'Ավելին'),
              ],
            )
          : null,
    );
  }

  Widget _buildNavTab(int index, String label, IconData icon) {
    final isSelected = _activeTabIndex == index;

    return InkWell(
      onTap: () => _selectTab(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? AppColors.primary : Colors.grey.shade600,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMobileMoreMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.design_services_outlined, color: AppColors.primary),
                title: const Text('Ծառայություններ'),
                onTap: () {
                  Navigator.pop(context);
                  _selectTab(3);
                },
              ),
              ListTile(
                leading: const Icon(Icons.precision_manufacturing_outlined, color: AppColors.primary),
                title: const Text('Ռեսուրսներ'),
                onTap: () {
                  Navigator.pop(context);
                  _selectTab(4);
                },
              ),
              ListTile(
                leading: const Icon(Icons.local_offer_outlined, color: AppColors.primary),
                title: const Text('Զեղչեր'),
                onTap: () {
                  Navigator.pop(context);
                  _selectTab(5);
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined, color: AppColors.primary),
                title: const Text('Կարգավորումներ'),
                onTap: () {
                  Navigator.pop(context);
                  _selectTab(6);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
