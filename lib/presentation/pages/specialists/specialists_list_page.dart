import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import 'specialist_details_page.dart';

class SpecialistsListPage extends StatefulWidget {
  final List<dynamic> specialists;
  final List<Map<String, dynamic>> categories;

  const SpecialistsListPage({
    Key? key,
    required this.specialists,
    required this.categories,
  }) : super(key: key);

  @override
  State<SpecialistsListPage> createState() => _SpecialistsListPageState();
}

class _SpecialistsListPageState extends State<SpecialistsListPage> {
  String _searchQuery = '';
  int _selectedCategoryIndex = 0;

  String get _currentLang => LanguageController.instance.currentLanguage.code;

  String _t(String key) => AppDictionary.translate(key, _currentLang);

  String _getLocalizedField(Map<String, dynamic> item, String field) {
    final lang = _currentLang;
    final fieldCap = field.isEmpty ? field : '${field[0].toUpperCase()}${field.substring(1)}';

    String? getVal(String k) {
      final v = item[k]?.toString();
      return (v != null && v.trim().isNotEmpty) ? v : null;
    }

    String? val;
    if (lang == 'en') {
      val = getVal('${field}En') ?? getVal('${fieldCap}En');
    } else if (lang == 'ru') {
      val = getVal('${field}Ru') ?? getVal('${fieldCap}Ru');
    } else if (lang == 'hy') {
      val = getVal('${field}Hy') ?? getVal('${fieldCap}Hy');
    }

    val ??= getVal(field) ??
        getVal(fieldCap) ??
        getVal('${field}Hy') ??
        getVal('${fieldCap}Hy') ??
        getVal('${field}En') ??
        getVal('${fieldCap}En') ??
        getVal('${field}Ru') ??
        getVal('${fieldCap}Ru') ??
        '';

    return val;
  }

  Widget _buildImage(String? urlOrBase64, {double width = 50, double height = 50, IconData icon = Icons.person_rounded}) {
    if (urlOrBase64 == null || urlOrBase64.trim().isEmpty) {
      return Container(
        width: width,
        height: height,
        color: AppColors.primaryLight,
        child: Icon(icon, color: AppColors.primary, size: width * 0.4),
      );
    }
    if (urlOrBase64.startsWith('data:image/')) {
      try {
        final base64Bytes = base64Decode(urlOrBase64.split(',').last);
        return Image.memory(base64Bytes, width: width, height: height, fit: BoxFit.cover);
      } catch (_) {
        return Container(width: width, height: height, color: Colors.grey[200], child: Icon(icon, color: Colors.grey));
      }
    }
    return Image.network(
      urlOrBase64,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(width: width, height: height, color: Colors.grey[200], child: Icon(icon, color: Colors.grey)),
    );
  }

  void _showSpecialistDetails(Map<String, dynamic> sp) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SpecialistDetailsPage(specialist: sp),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  List<dynamic> _getFilteredSpecialists() {
    return widget.specialists.where((sp) {
      if (sp['isActive'] == false || sp['IsActive'] == false) return false;

      final name = _getLocalizedField(sp, 'name').toLowerCase();
      final jobTitle = _getLocalizedField(sp, 'jobTitle').toLowerCase();
      final category = _getLocalizedField(sp, 'category').toLowerCase();
      final salonName = (sp['salonName'] ?? '').toString().toLowerCase();
      final query = _searchQuery.trim().toLowerCase();

      bool matchesQuery = query.isEmpty || name.contains(query) || jobTitle.contains(query) || category.contains(query) || salonName.contains(query);

      if (_selectedCategoryIndex == 0) return matchesQuery;

      final selectedFilter = (widget.categories[_selectedCategoryIndex]['filter'] ?? '').toString().toLowerCase();
      final rawCat = widget.categories[_selectedCategoryIndex]['raw'];

      bool matchesCategory = category.contains(selectedFilter);
      if (!matchesCategory && rawCat != null) {
        final hy = (rawCat['nameHy'] ?? '').toString().toLowerCase();
        final en = (rawCat['nameEn'] ?? '').toString().toLowerCase();
        final ru = (rawCat['nameRu'] ?? '').toString().toLowerCase();
        matchesCategory = (hy.isNotEmpty && category.contains(hy)) ||
            (en.isNotEmpty && category.contains(en)) ||
            (ru.isNotEmpty && category.contains(ru));
      }

      return matchesQuery && matchesCategory;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredSpecialists = _getFilteredSpecialists();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _t('allSpecialists'),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search & Category Header Bar
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Search Bar
                  Container(
                    width: double.infinity,
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded, color: Colors.grey[400], size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            onChanged: (val) => setState(() => _searchQuery = val),
                            style: TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w400),
                            decoration: InputDecoration(
                              hintText: _t('searchHint'),
                              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 12),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        if (_searchQuery.isNotEmpty)
                          GestureDetector(
                            onTap: () => setState(() => _searchQuery = ''),
                            child: const Icon(Icons.cancel_rounded, color: Colors.grey, size: 18),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Category Filter Chips
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (ctx, i) {
                        final isSelected = _selectedCategoryIndex == i;
                        final cat = widget.categories[i];
                        return InkWell(
                          onTap: () => setState(() => _selectedCategoryIndex = i),
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.white : Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: Colors.white.withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  cat['icon'] as IconData,
                                  size: 14,
                                  color: isSelected ? AppColors.primary : Colors.white,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  cat['label'],
                                  style: TextStyle(
                                    color: isSelected ? AppColors.primary : Colors.white,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Specialists List / Grid
            Expanded(
              child: filteredSpecialists.isEmpty
                  ? Center(
                      child: Text(_t('noSpecialists'), style: const TextStyle(color: Colors.grey, fontSize: 14)),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final isMobile = constraints.maxWidth < 600;
                        final isDesktop = constraints.maxWidth >= 1024;

                        if (isMobile) {
                          return ListView.separated(
                            padding: const EdgeInsets.all(14),
                            itemCount: filteredSpecialists.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (ctx, i) => _buildSpecialistCard(filteredSpecialists[i]),
                          );
                        }

                        return GridView.builder(
                          padding: const EdgeInsets.all(14),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: isDesktop ? 3 : 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 2.3,
                          ),
                          itemCount: filteredSpecialists.length,
                          itemBuilder: (ctx, i) => _buildSpecialistCard(filteredSpecialists[i]),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecialistCard(Map<String, dynamic> sp) {
    String name = _getLocalizedField(sp, 'name');
    if (name.isEmpty) name = sp['name']?.toString() ?? 'Specialist';

    String jobTitleStr = _getLocalizedField(sp, 'jobTitle');
    if (jobTitleStr.isEmpty) jobTitleStr = sp['jobTitle']?.toString() ?? '';

    String salonName = (sp['salonName'] ?? '').toString();

    return GestureDetector(
      onTap: () => _showSpecialistDetails(sp),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey[200]!),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: _buildImage(sp['avatarUrl'], width: 56, height: 56, icon: Icons.person_rounded),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    name,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    jobTitleStr.isNotEmpty ? jobTitleStr : (salonName.isNotEmpty ? salonName : '—'),
                    style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 13),
                      const SizedBox(width: 3),
                      Text(
                        '${sp['rating'] ?? 5.0}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                      ),
                      if (salonName.isNotEmpty && jobTitleStr.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '• $salonName',
                            style: TextStyle(color: Colors.grey[600], fontSize: 10),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () => _showSpecialistDetails(sp),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryLight,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                minimumSize: Size.zero,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                _t('book'),
                style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
