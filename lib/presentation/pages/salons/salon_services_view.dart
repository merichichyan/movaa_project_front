import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class SalonServicesView extends StatefulWidget {
  final Map<String, dynamic> organizationData;

  const SalonServicesView({
    super.key,
    required this.organizationData,
  });

  @override
  State<SalonServicesView> createState() => _SalonServicesViewState();
}

class _SalonServicesViewState extends State<SalonServicesView> {
  final List<Map<String, dynamic>> _services = [
    {
      'id': 's1',
      'name': 'Մազերի ներկում',
      'category': 'Վարսահարդարում',
      'basePrice': '18,000 ֏',
      'baseDuration': '90 րոպե',
      'specialistsCount': 8,
      'branchesCount': 3,
      'status': 'ACTIVE',
    },
    {
      'id': 's2',
      'name': 'Մանիկյուր + Գել լաք',
      'category': 'Եղունգների սպասարկում',
      'basePrice': '8,000 ֏',
      'baseDuration': '60 րոպե',
      'specialistsCount': 5,
      'branchesCount': 3,
      'status': 'ACTIVE',
    },
    {
      'id': 's3',
      'name': 'Երեկոյան Դիմահարդարում',
      'category': 'Դիմահարդարում',
      'basePrice': '15,000 ֏',
      'baseDuration': '60 րոպե',
      'specialistsCount': 4,
      'branchesCount': 2,
      'status': 'ACTIVE',
    },
    {
      'id': 's4',
      'name': 'Լազերային մազահեռացում (Ամբողջ մարմին)',
      'category': 'Կոսմետոլոգիա',
      'basePrice': '25,000 ֏',
      'baseDuration': '120 րոպե',
      'specialistsCount': 3,
      'branchesCount': 2,
      'status': 'ACTIVE',
    },
  ];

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
                    'Ծառայություններ',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Կառավարեք ծառայությունները, գները և մասնագետների վերասահմանումները',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('+ Ավելացնել ծառայություն'),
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

          // Services Hybrid Cards/List
          LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth > 768;
              if (isDesktop) {
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: DataTable(
                    columnSpacing: 24,
                    columns: const [
                      DataColumn(label: Text('Ծառայություն', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Կատեգորիա', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Հիմնական գին', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Տևողություն', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Մասնագետներ', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Գործողություններ', style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                    rows: _services.map((s) {
                      return DataRow(
                        cells: [
                          DataCell(Text(s['name'], style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(Text(s['category'])),
                          DataCell(Text(s['basePrice'], style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold))),
                          DataCell(Text(s['baseDuration'])),
                          DataCell(Text('${s['specialistsCount']} մասնագետ')),
                          DataCell(
                            Row(
                              children: [
                                TextButton(
                                  onPressed: () => _openOverridesModal(context, s),
                                  child: const Text('Գնային Overrides'),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  onPressed: () {},
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                );
              }

              // Mobile Layout (360px+) -> Responsive Cards List
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _services.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final s = _services[index];
                  return _buildMobileServiceCard(s);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMobileServiceCard(Map<String, dynamic> s) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  s['name'],
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
              Text(
                s['basePrice'],
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${s['category']} · ${s['baseDuration']}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${s['specialistsCount']} մասնագետ · ${s['branchesCount']} մասնաճյուղ',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
              OutlinedButton(
                onPressed: () => _openOverridesModal(context, s),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                child: const Text('Overrides', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openOverridesModal(BuildContext context, Map<String, dynamic> service) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${service['name']} - Գնային Overrides'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Inheritance Rules:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 6),
            Text('• Global: ${service['basePrice']}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
            Text('• Կոմիտաս մասնաճյուղ: 20,000 ֏ (Override)', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
            Text('• Աննա Հակոբյան (Մասնագետ): 22,000 ֏ (Override)', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Փակել'),
          ),
        ],
      ),
    );
  }
}
