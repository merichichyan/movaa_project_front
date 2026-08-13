import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class SalonDiscountsView extends StatefulWidget {
  final Map<String, dynamic> organizationData;

  const SalonDiscountsView({
    super.key,
    required this.organizationData,
  });

  @override
  State<SalonDiscountsView> createState() => _SalonDiscountsViewState();
}

class _SalonDiscountsViewState extends State<SalonDiscountsView> {
  final List<Map<String, dynamic>> _discounts = [
    {
      'id': 'd1',
      'code': 'SUMMER20',
      'title': 'Ամառային 20% զեղչ',
      'discountText': '20% OFF',
      'target': 'Վարսահարդարում',
      'branch': 'Կոմիտաս',
      'validity': 'Օգս 01 - Օգս 31',
      'uses': 34,
      'status': 'ACTIVE',
    },
    {
      'id': 'd2',
      'code': 'WELCOME5000',
      'title': 'Նոր հաճախորդի զեղչ',
      'discountText': '5,000 ֏ OFF',
      'target': 'Բոլոր ծառայությունները',
      'branch': 'Բոլոր մասնաճյուղերը',
      'validity': 'Անժամկետ',
      'uses': 112,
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
                    'Զեղչեր & Պրոմո Կոդեր',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Ակցիաների կառավարում (Best eligible discount policy - No Stacking)',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.local_offer_outlined, size: 18),
                label: const Text('+ Ստեղծել զեղչ'),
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

          // Discounts Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth > 768 ? 2 : 1;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _discounts.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.6,
                ),
                itemBuilder: (context, index) {
                  final d = _discounts[index];
                  return _buildDiscountCard(d);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDiscountCard(Map<String, dynamic> d) {
    return Container(
      padding: const EdgeInsets.all(18),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  d['code'],
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 13),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  d['discountText'],
                  style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            d['title'],
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'Թիրախ՝ ${d['target']} · ${d['branch']}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const Spacer(),
          Divider(color: Colors.grey.shade200),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ժամկետ՝ ${d['validity']}',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
              Text(
                '${d['uses']} օգտագործում',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
