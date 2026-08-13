import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class SalonTeamView extends StatefulWidget {
  final Map<String, dynamic> organizationData;

  const SalonTeamView({
    super.key,
    required this.organizationData,
  });

  @override
  State<SalonTeamView> createState() => _SalonTeamViewState();
}

class _SalonTeamViewState extends State<SalonTeamView> {
  final List<Map<String, dynamic>> _teamMembers = [
    {
      'id': '1',
      'name': 'Աննա Հակոբյան',
      'role': 'Վարսահարդար',
      'branches': ['Կոմիտաս', 'Կենտրոն'],
      'servicesCount': 8,
      'status': 'ACTIVE',
      'phone': '+374 91 123456',
      'email': 'anna@movaa.am',
    },
    {
      'id': '2',
      'name': 'Մարիամ Գրիգորյան',
      'role': 'Մանիկյուրի մասնագետ',
      'branches': ['Արաբկիր'],
      'servicesCount': 5,
      'status': 'ACTIVE',
      'phone': '+374 93 654321',
      'email': 'mariam@movaa.am',
    },
    {
      'id': '3',
      'name': 'Լիլիթ Պետրոսյան',
      'role': 'Դիմահարդար',
      'branches': ['Կոմիտաս', 'Արաբկիր'],
      'servicesCount': 6,
      'status': 'ACTIVE',
      'phone': '+374 94 888999',
      'email': 'lilit@movaa.am',
    },
  ];

  void _openInviteSpecialistDrawer() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const InviteSpecialistBottomSheet(),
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
                    'Թիմի մասնագետներ',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Կառավարեք ձեր մասնագետներին և նրանց կցված մասնաճյուղերը',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: _openInviteSpecialistDrawer,
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                label: const Text('+ Հրավիրել մասնագետ'),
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

          // Specialist Cards Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth > 900 ? 3 : (constraints.maxWidth > 600 ? 2 : 1);
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _teamMembers.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.35,
                ),
                itemBuilder: (context, index) {
                  final item = _teamMembers[index];
                  return _buildSpecialistCard(item);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSpecialistCard(Map<String, dynamic> item) {
    final branches = (item['branches'] as List).join(' · ');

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
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primaryLight,
                child: Text(
                  item['name'][0],
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['name'],
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      item['role'],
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
                  item['status'],
                  style: TextStyle(color: Colors.green.shade700, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const Spacer(),
          Divider(color: Colors.grey.shade200),
          Row(
            children: [
              Icon(Icons.storefront_outlined, size: 14, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  branches,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.design_services_outlined, size: 14, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Text(
                '${item['servicesCount']} Ծառայություններ',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Դիտել profile', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                onSelected: (val) {},
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: Text('Խմբագրել կապերը')),
                  const PopupMenuItem(value: 'deactivate', child: Text('Ապաակտիվացնել սրահից')),
                  const PopupMenuItem(value: 'remove', child: Text('Հեռացնել սրահից', style: TextStyle(color: Colors.red))),
                ],
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.more_vert_rounded, size: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class InviteSpecialistBottomSheet extends StatefulWidget {
  const InviteSpecialistBottomSheet({super.key});

  @override
  State<InviteSpecialistBottomSheet> createState() => _InviteSpecialistBottomSheetState();
}

class _InviteSpecialistBottomSheetState extends State<InviteSpecialistBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  bool _hasSearched = false;
  bool _foundSpecialist = false;
  Map<String, dynamic>? _searchedSpecialist;

  void _searchSpecialist() {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _hasSearched = true;
      // Demonstration search logic
      if (query.contains('anna') || query.contains('91') || query.contains('Աննա')) {
        _foundSpecialist = true;
        _searchedSpecialist = {
          'name': 'Աննա Հակոբյան',
          'role': 'Վարսահարդար',
          'phone': '+374 91 123456',
        };
      } else {
        _foundSpecialist = false;
        _searchedSpecialist = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.9,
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
                'Հրավիրել մասնագետ',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                'Որոնեք մասնագետին ըստ հեռախոսահամարի, էլ. հասցեի կամ անվան',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Հեռախոսահամար կամ Էլ․ հասցե',
                        prefixIcon: const Icon(Icons.search_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _searchSpecialist,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Որոնել'),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              if (_hasSearched) ...[
                if (_foundSpecialist && _searchedSpecialist != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.primaryLight,
                          child: Text(_searchedSpecialist!['name'][0], style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_searchedSpecialist!['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              Text('${_searchedSpecialist!['role']} · ${_searchedSpecialist!['phone']}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Հրավերն ուղարկված է մասնագետին:')),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: const Text('Ուղարկել հրավեր'),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  // Mandatory Requirement Fallback Notice
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.amber.shade200),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.info_outline_rounded, size: 36, color: Colors.amber.shade800),
                        const SizedBox(height: 12),
                        Text(
                          'Specialist not found. New specialist accounts are created by the platform administrator.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.amber.shade900,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Կապ պլատֆորմի ադմինիստրատորի հետ')),
                            );
                          },
                          icon: const Icon(Icons.support_agent_rounded, size: 18),
                          label: const Text('Contact Platform Admin'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber.shade900,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}
