import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import 'salon_branch_context.dart';

class SalonDashboardView extends StatelessWidget {
  final Map<String, dynamic> organizationData;
  final VoidCallback onAddSpecialist;
  final VoidCallback onAddBranch;
  final VoidCallback onAddService;
  final VoidCallback onAddResource;
  final VoidCallback onCreateDiscount;

  const SalonDashboardView({
    super.key,
    required this.organizationData,
    required this.onAddSpecialist,
    required this.onAddBranch,
    required this.onAddService,
    required this.onAddResource,
    required this.onCreateDiscount,
  });

  @override
  Widget build(BuildContext context) {
    final branchCtx = SalonBranchContext();
    final isAll = branchCtx.isAllBranches;
    final currentBranchName = branchCtx.currentBranch.name;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting & Context
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Բարի գալուստ, ${organizationData['name'] ?? 'Սրահ'}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAll ? 'Կազմակերպության ընդհանուր ակնարկ' : 'Մասնաճյուղ՝ $currentBranchName',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Overview Stats Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth > 768;
              final crossAxisCount = isDesktop ? 4 : (constraints.maxWidth > 500 ? 2 : 1);
              return GridView.count(
                crossAxisCount: crossAxisCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: isDesktop ? 1.8 : 2.2,
                children: [
                  _buildStatCard(
                    title: 'Ամրագրումներ',
                    value: isAll ? '128' : '42',
                    subtitle: 'Այսօր',
                    icon: Icons.calendar_today_rounded,
                    color: Colors.blue.shade700,
                    bgColor: Colors.blue.shade50,
                  ),
                  _buildStatCard(
                    title: 'Հասույթ',
                    value: isAll ? '1,240,000 ֏' : '380,000 ֏',
                    subtitle: 'Այսօր',
                    icon: Icons.payments_rounded,
                    color: Colors.green.shade700,
                    bgColor: Colors.green.shade50,
                  ),
                  _buildStatCard(
                    title: 'Մասնագետներ',
                    value: isAll ? '24' : '8',
                    subtitle: 'Ակտիվ',
                    icon: Icons.people_outline_rounded,
                    color: Colors.purple.shade700,
                    bgColor: Colors.purple.shade50,
                  ),
                  _buildStatCard(
                    title: 'Հաճախորդներ',
                    value: isAll ? '96' : '32',
                    subtitle: 'Գրանցված',
                    icon: Icons.person_search_rounded,
                    color: Colors.orange.shade700,
                    bgColor: Colors.orange.shade50,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 28),

          // Quick Actions Bar
          Text(
            'Արագ գործողություններ',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildQuickActionButton(
                  label: '+ Ավելացնել մասնագետ',
                  icon: Icons.person_add_outlined,
                  onTap: onAddSpecialist,
                  isPrimary: true,
                ),
                const SizedBox(width: 10),
                _buildQuickActionButton(
                  label: '+ Ավելացնել մասնաճյուղ',
                  icon: Icons.storefront_outlined,
                  onTap: onAddBranch,
                ),
                const SizedBox(width: 10),
                _buildQuickActionButton(
                  label: '+ Ավելացնել ծառայություն',
                  icon: Icons.design_services_outlined,
                  onTap: onAddService,
                ),
                const SizedBox(width: 10),
                _buildQuickActionButton(
                  label: '+ Ավելացնել ռեսուրս',
                  icon: Icons.precision_manufacturing_outlined,
                  onTap: onAddResource,
                ),
                const SizedBox(width: 10),
                _buildQuickActionButton(
                  label: '+ Ստեղծել զեղչ',
                  icon: Icons.local_offer_outlined,
                  onTap: onCreateDiscount,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Branch Performance Breakdown (when All Branches active)
          if (isAll) ...[
            Text(
              'Մասնաճյուղերի աշխատանքի ցուցանիշներ',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            _buildBranchPerformanceCard('Կոմիտաս', 42, '380,000 ֏', 8),
            const SizedBox(height: 10),
            _buildBranchPerformanceCard('Արաբկիր', 31, '290,000 ֏', 6),
            const SizedBox(height: 10),
            _buildBranchPerformanceCard('Կենտրոն', 25, '210,000 ֏', 5),
            const SizedBox(height: 28),
          ],

          // Today's Bookings List
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Այսօրվա ամրագրումները',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: const Text('Տեսնել բոլորը'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildBookingItem('Աննա Հակոբյան', 'Մազերի ներկում', '10:00 - 11:30', '18,000 ֏', 'Կոմիտաս', 'Հաստատված'),
          const SizedBox(height: 8),
          _buildBookingItem('Մարիամ Գրիգորյան', 'Մանիկյուր', '12:00 - 13:00', '8,000 ֏', 'Կենտրոն', 'Ընթացքի մեջ'),
          const SizedBox(height: 8),
          _buildBookingItem('Լիլիթ Պետրոսյան', 'Դիմահարդարում', '14:30 - 15:30', '15,000 ֏', 'Արաբկիր', 'Սպասող'),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    return Material(
      color: isPrimary ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: isPrimary ? null : Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: isPrimary ? Colors.white : AppColors.primary),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isPrimary ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBranchPerformanceCard(String branchName, int bookings, String revenue, int specialists) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    branchName,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '$specialists մասնագետ',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ],
          ),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    revenue,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.green),
                  ),
                  Text(
                    '$bookings ամրագրում',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBookingItem(
    String clientName,
    String serviceName,
    String time,
    String price,
    String branch,
    String status,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primaryLight,
            radius: 20,
            child: Text(
              clientName.isNotEmpty ? clientName[0] : 'U',
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  clientName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                Text(
                  '$serviceName · $branch',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                time,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              Text(
                price,
                style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
