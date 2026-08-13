import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class SalonSettingsView extends StatefulWidget {
  final Map<String, dynamic> organizationData;

  const SalonSettingsView({
    super.key,
    required this.organizationData,
  });

  @override
  State<SalonSettingsView> createState() => _SalonSettingsViewState();
}

class _SalonSettingsViewState extends State<SalonSettingsView> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _websiteController = TextEditingController();
  final _descController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.organizationData['name'] ?? '';
    _phoneController.text = widget.organizationData['phone'] ?? '';
    _emailController.text = widget.organizationData['email'] ?? '';
    _websiteController.text = widget.organizationData['website'] ?? 'https://movaa.am';
    _descController.text = widget.organizationData['description'] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Կազմակերպության կարգավորումներ',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Կառավարեք բիզնես պրոֆիլը, բրենդինգը և անվտանգությունը',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Բիզնես Պրոֆիլ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Կազմակերպության անվանում', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _phoneController,
                        decoration: const InputDecoration(labelText: 'Հեռախոսահամար', border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TextField(
                        controller: _emailController,
                        decoration: const InputDecoration(labelText: 'Էլ․ հասցե', border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _websiteController,
                  decoration: const InputDecoration(labelText: 'Վեբկայք', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _descController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Նկարագրություն', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Կարգավորումները պահպանված են:')),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Պահպանել փոփոխությունները'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
