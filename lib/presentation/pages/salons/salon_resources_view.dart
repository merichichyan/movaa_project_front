import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class SalonResourcesView extends StatefulWidget {
  final Map<String, dynamic> organizationData;

  const SalonResourcesView({
    super.key,
    required this.organizationData,
  });

  @override
  State<SalonResourcesView> createState() => _SalonResourcesViewState();
}

class _SalonResourcesViewState extends State<SalonResourcesView> {
  final List<Map<String, dynamic>> _resources = [
    {
      'id': 'r1',
      'name': 'Լազերային սարք #1 (Candela GentleLase)',
      'branch': 'Կոմիտաս',
      'quantity': 1,
      'status': 'AVAILABLE', // AVAILABLE, MAINTENANCE, UNAVAILABLE
      'usedBy': 'Լազերային մազահեռացում',
    },
    {
      'id': 'r2',
      'name': 'Լազերային սարք #2 (Soprano Ice)',
      'branch': 'Արաբկիր',
      'quantity': 1,
      'status': 'AVAILABLE',
      'usedBy': 'Լազերային մազահեռացում',
    },
    {
      'id': 'r3',
      'name': 'Պեդիկյուրի աթոռ #1',
      'branch': 'Կոմիտաս',
      'quantity': 2,
      'status': 'AVAILABLE',
      'usedBy': 'Պեդիկյուր',
    },
    {
      'id': 'r4',
      'name': 'Կոսմետոլոգիական մահճակալ #3',
      'branch': 'Կենտրոն',
      'quantity': 1,
      'status': 'MAINTENANCE',
      'usedBy': 'Դեմքի մաքրում',
    },
  ];

  Color _getStatusColor(String status) {
    switch (status) {
      case 'AVAILABLE':
        return Colors.green;
      case 'MAINTENANCE':
        return Colors.orange;
      case 'UNAVAILABLE':
      default:
        return Colors.red;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'AVAILABLE':
        return 'Ազատ է (Available)';
      case 'MAINTENANCE':
        return 'Սպասարկման մեջ (Maintenance)';
      case 'UNAVAILABLE':
      default:
        return 'Անհասանելի (Unavailable)';
    }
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
                    'Ռեսուրսներ & Սարքավորումներ',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Ֆիզիկական ակտիվներ (Laser Machine, Pedicure Chair) ըստ մասնաճյուղերի',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('+ Ավելացնել ռեսուրս'),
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

          // Resource Cards Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth > 900 ? 3 : (constraints.maxWidth > 600 ? 2 : 1);
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _resources.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.35,
                ),
                itemBuilder: (context, index) {
                  final r = _resources[index];
                  return _buildResourceCard(r);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildResourceCard(Map<String, dynamic> r) {
    final statusColor = _getStatusColor(r['status']);
    final statusText = _getStatusText(r['status']);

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
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.precision_manufacturing_rounded, color: statusColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r['name'],
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Մասնաճյուղ՝ ${r['branch']}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              statusText,
              style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
          const Spacer(),
          Divider(color: Colors.grey.shade200),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Օգտագործվում է՝ ${r['usedBy']}',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
              IconButton(
                icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                tooltip: 'Տեղափոխել մասնաճյուղ',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${r['name']} ռեսուրսի տեղափոխման հարցում')),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
