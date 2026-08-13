import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class SalonBranchesView extends StatefulWidget {
  final Map<String, dynamic> organizationData;

  const SalonBranchesView({
    super.key,
    required this.organizationData,
  });

  @override
  State<SalonBranchesView> createState() => _SalonBranchesViewState();
}

class _SalonBranchesViewState extends State<SalonBranchesView> {
  final List<Map<String, dynamic>> _branches = [
    {
      'id': 'b1',
      'name': 'Կոմիտաս մասնաճյուղ',
      'address': 'Կոմիտասի պող. 25, Երևան',
      'phone': '+374 10 252525',
      'workingHours': '09:00 - 20:00',
      'specialistsCount': 8,
      'resourcesCount': 5,
      'status': 'ACTIVE',
    },
    {
      'id': 'b2',
      'name': 'Արաբկիր մասնաճյուղ',
      'address': 'Գյուլբենկյան փոող. 12, Երևան',
      'phone': '+374 10 363636',
      'workingHours': '10:00 - 20:00',
      'specialistsCount': 6,
      'resourcesCount': 4,
      'status': 'ACTIVE',
    },
    {
      'id': 'b3',
      'name': 'Կենտրոն մասնաճյուղ',
      'address': 'Աբովյան փող. 8, Երևան',
      'phone': '+374 10 585858',
      'workingHours': '09:00 - 21:00',
      'specialistsCount': 5,
      'resourcesCount': 3,
      'status': 'ACTIVE',
    },
  ];

  void _openAddBranchDrawer() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const BranchFormDrawer(),
    );
  }

  void _duplicateBranch(Map<String, dynamic> sourceBranch) {
    setState(() {
      _branches.add({
        'id': 'b_${DateTime.now().millisecondsSinceEpoch}',
        'name': '${sourceBranch['name']} (Կրկնօրինակ)',
        'address': sourceBranch['address'],
        'phone': sourceBranch['phone'],
        'workingHours': sourceBranch['workingHours'],
        'specialistsCount': 0, // Specialists optional, historical data NOT copied
        'resourcesCount': sourceBranch['resourcesCount'],
        'status': 'ACTIVE',
      });
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${sourceBranch['name']} մասնաճյուղի կարգավորումները պատճենվել են:')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Մասնաճյուղեր',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Կառավարեք ձեր կազմակերպության մասնաճյուղերը',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: _openAddBranchDrawer,
                icon: const Icon(Icons.add_business_outlined, size: 18),
                label: const Text('+ Ավելացնել մասնաճյուղ'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Branch Cards Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth > 900 ? 3 : (constraints.maxWidth > 600 ? 2 : 1);
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _branches.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.25,
                ),
                itemBuilder: (context, index) {
                  final branch = _branches[index];
                  return _buildBranchCard(branch);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBranchCard(Map<String, dynamic> branch) {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.storefront_rounded, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      branch['name'],
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      branch['workingHours'],
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  branch['status'],
                  style: TextStyle(color: Colors.green.shade700, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 14, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  branch['address'],
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.phone_outlined, size: 14, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Text(
                branch['phone'],
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
            ],
          ),
          const Spacer(),
          Divider(color: Colors.grey.shade200),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${branch['specialistsCount']} Մասնագետ · ${branch['resourcesCount']} Ռեսուրս',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy_rounded, size: 18),
                tooltip: 'Կրկնօրինակել մասնաճյուղը',
                onPressed: () => _duplicateBranch(branch),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                tooltip: 'Խմբագրել',
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class BranchFormDrawer extends StatefulWidget {
  const BranchFormDrawer({super.key});

  @override
  State<BranchFormDrawer> createState() => _BranchFormDrawerState();
}

class _BranchFormDrawerState extends State<BranchFormDrawer> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Ավելացնել նոր մասնաճյուղ',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Մասնաճյուղի անվանում',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Հասցե',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Հեռախոսահամար',
                  border: OutlineInputBorder(),
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Պահպանել մասնաճյուղը'),
              ),
            ],
          ),
        );
      },
    );
  }
}
