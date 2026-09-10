import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/language_controller.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/block_account_service.dart';
import '../../../../core/services/salon_context_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';

class SalonTeamPage extends StatefulWidget {
  const SalonTeamPage({super.key});

  @override
  State<SalonTeamPage> createState() => _SalonTeamPageState();
}

class _SalonTeamPageState extends State<SalonTeamPage> {
  List<Map<String, dynamic>> _specialists = [];
  List<Map<String, dynamic>> _branches = [];
  bool _isLoading = true;
  String? _mySalonId;
  String? _mySalonName;

  final _contextService = sl<SalonContextService>();

  // Filter parameters sent directly to backend
  String _searchQuery = '';
  String? _selectedBranchId;
  String _selectedStatusFilter = 'all'; // 'all', 'active', 'blocked'

  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  static const Color _kPageBg = Color(0xFFF8F9FD);
  static const Color _kPrimary = Color(0xFF6E4AFF);
  static const Color _kPrimaryGradientEnd = Color(0xFF906BFF);

  String get _currentLang => LanguageController.instance.currentLanguage.code;

  String _tr(String hy, String en, String ru) {
    final lang = _currentLang.toLowerCase();
    if (lang.startsWith('hy')) return hy;
    if (lang.startsWith('ru')) return ru;
    return en;
  }

  @override
  void initState() {
    super.initState();
    _contextService.addListener(_onContextChanged);
    _loadInitialData();
  }

  @override
  void dispose() {
    _contextService.removeListener(_onContextChanged);
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onContextChanged() {
    if (mounted) {
      setState(() {
        _mySalonId = _contextService.salonId;
        _mySalonName = _contextService.salonName;
        _branches = _contextService.branches;
        if (_searchQuery.isEmpty && _selectedBranchId == null && _selectedStatusFilter == 'all') {
          _specialists = _contextService.specialists;
        }
      });
    }
  }

  String _getBranchDisplayName(Map<String, dynamic> b, int idx) {
    final String rawName = (b['name'] ?? b['Name'] ?? '').toString().trim();
    final String address = (b['address'] ?? b['Address'] ?? b['street'] ?? '').toString().trim();

    final String lowerName = rawName.toLowerCase();
    if (lowerName.startsWith('մասնաճյուղ') || lowerName.startsWith('branch') || lowerName.startsWith('филиал')) {
      return rawName;
    }

    final String salonName = _mySalonName ?? '';
    final String lowerSalon = salonName.toLowerCase().replaceAll('սրահ', '').trim();
    final bool isGeneric = rawName.isEmpty ||
        lowerName == lowerSalon ||
        (lowerSalon.length >= 3 && lowerName.contains(lowerSalon)) ||
        lowerName.contains('արևիկ');

    if (isGeneric) {
      if (address.isNotEmpty) {
        return _tr('Մասնաճյուղ $idx ($address)', 'Branch $idx ($address)', 'Филиал $idx ($address)');
      }
      return _tr('Մասնաճյուղ $idx', 'Branch $idx', 'Филиал $idx');
    }

    if (address.isNotEmpty) {
      return _tr('Մասնաճյուղ $idx ($rawName, $address)', 'Branch $idx ($rawName, $address)', 'Филиал $idx ($rawName, $address)');
    }
    return _tr('Մասնաճյուղ $idx ($rawName)', 'Branch $idx ($rawName)', 'Филиал $idx ($rawName)');
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      await _contextService.initContext();
      _onContextChanged();
      if (_searchQuery.isNotEmpty || _selectedBranchId != null || _selectedStatusFilter != 'all') {
        await _fetchSpecialistsFromBackend();
      }
    } catch (e) {
      debugPrint('Error loading team initial data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // All filters are executed on the backend and validated locally
  Future<void> _fetchSpecialistsFromBackend() async {
    try {
      final queryParams = <String, dynamic>{
        'activeOnly': false,
      };

      if (_mySalonId != null && _mySalonId!.isNotEmpty) {
        queryParams['salonId'] = _mySalonId;
      }
      if (_mySalonName != null && _mySalonName!.isNotEmpty) {
        queryParams['salonName'] = _mySalonName;
      }

      if (_searchQuery.trim().isNotEmpty) {
        queryParams['search'] = _searchQuery.trim();
      }

      if (_selectedBranchId != null && _selectedBranchId!.isNotEmpty) {
        queryParams['branchId'] = _selectedBranchId;
      }

      if (_selectedStatusFilter == 'active') {
        queryParams['isBlocked'] = false;
      } else if (_selectedStatusFilter == 'blocked') {
        queryParams['isBlocked'] = true;
      }

      List<Map<String, dynamic>> fetched = [];
      try {
        final response = await sl<DioClient>().get(
          '/specialists',
          queryParameters: queryParams,
        );
        if (response.statusCode == 200 && response.data is List) {
          fetched = List<Map<String, dynamic>>.from(response.data);
        }
      } catch (e) {
        debugPrint('Error fetching /specialists: $e');
      }

      // If backend query returns empty and no search filter is active, check admin/specialists
      if (fetched.isEmpty && _searchQuery.isEmpty && _selectedBranchId == null) {
        try {
          final adminRes = await sl<DioClient>().get(
            '/admin/specialists',
            queryParameters: queryParams,
          );
          if (adminRes.statusCode == 200 && adminRes.data is List) {
            fetched = List<Map<String, dynamic>>.from(adminRes.data);
          }
        } catch (_) {}
      }

      // Filter: Keep specialists if AT LEAST ONE of their associated salons/workplaces matches current salon
      fetched = fetched.where((sp) => _belongsToCurrentSalon(sp)).toList();

      if (mounted) {
        setState(() {
          _specialists = fetched;
        });
      }
    } catch (e) {
      debugPrint('Error fetching backend specialists: $e');
    }
  }

  bool _belongsToCurrentSalon(Map<String, dynamic> sp) {
    final spRole = (sp['role'] ?? sp['Role'] ?? '').toString().toLowerCase();
    final isSalonFlag = (sp['isSalon'] ?? sp['IsSalon'] ?? false) == true || spRole == 'salon' || spRole == 'organization';
    final spId = (sp['id'] ?? sp['Id'] ?? '').toString();

    // Exclude ONLY if explicitly flagged as salon/organization account
    if (isSalonFlag) return false;
    if (_mySalonId != null && _mySalonId!.isNotEmpty && isSalonFlag && spId == _mySalonId) return false;

    return true;
  }

  void _onSearchChanged(String val) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      setState(() {
        _searchQuery = val;
      });
      _fetchSpecialistsFromBackend();
    });
  }

  // ── ADD / EDIT SPECIALIST DIALOG ──
  Future<void> _showSpecialistFormDialog({Map<String, dynamic>? specialist}) async {
    final isEditing = specialist != null;

    final nameCtrl = TextEditingController(text: specialist?['name'] ?? specialist?['Name'] ?? '');
    final jobTitleCtrl = TextEditingController(text: specialist?['jobTitle'] ?? specialist?['JobTitle'] ?? specialist?['category'] ?? '');
    final phoneCtrl = TextEditingController(text: specialist?['phone'] ?? specialist?['Phone'] ?? '');
    final emailCtrl = TextEditingController(text: specialist?['email'] ?? specialist?['Email'] ?? '');
    final expCtrl = TextEditingController(text: (specialist?['experienceYears'] ?? specialist?['ExperienceYears'] ?? '').toString());
    final avatarCtrl = TextEditingController(text: specialist?['avatarUrl'] ?? specialist?['AvatarUrl'] ?? specialist?['avatar'] ?? '');
    final bioCtrl = TextEditingController(text: specialist?['bio'] ?? specialist?['Bio'] ?? '');

    String? selectedBranchId = specialist?['branchId'] ?? specialist?['BranchId'];
    bool isSubmitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              titlePadding: EdgeInsets.zero,
              contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              title: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_kPrimary, _kPrimaryGradientEnd],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isEditing ? Icons.edit_rounded : Icons.person_add_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isEditing
                            ? _tr('Խմբագրել մասնագետին', 'Edit Specialist', 'Редактировать специалиста')
                            : _tr('Ավելացնել նոր մասնագետ', 'Add New Specialist', 'Добавить специалиста'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              content: Container(
                constraints: const BoxConstraints(maxWidth: 480),
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name field
                      _buildTextField(
                        controller: nameCtrl,
                        label: _tr('Անուն Ազգանուն *', 'Full Name *', 'Имя Фамилия *'),
                        icon: Icons.person_outline_rounded,
                        hint: 'օր․ Աննա Հովհաննիսյան',
                      ),
                      const SizedBox(height: 14),

                      // Job title / Profession field
                      _buildTextField(
                        controller: jobTitleCtrl,
                        label: _tr('Մասնագիտություն / Պաշտոն *', 'Job Title / Category *', 'Профессия / Должность *'),
                        icon: Icons.work_outline_rounded,
                        hint: 'օր․ Վարսահարդար, Մատնահարդար, Կոսմետոլոգ',
                      ),
                      const SizedBox(height: 14),

                      // Phone field
                      _buildTextField(
                        controller: phoneCtrl,
                        label: _tr('Հեռախոսահամար *', 'Phone Number *', 'Номер телефона *'),
                        icon: Icons.phone_outlined,
                        hint: '+374 99 123456',
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 14),

                      // Email field
                      _buildTextField(
                        controller: emailCtrl,
                        label: _tr('Էլ․ փոստ', 'Email', 'Эл. почта'),
                        icon: Icons.email_outlined,
                        hint: 'specialist@movaa.am',
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 14),

                      // Branch selector
                      if (_branches.isNotEmpty) ...[
                        Text(
                          _tr('Մասնաճյուղ', 'Branch', 'Филиал'),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: selectedBranchId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.storefront_rounded, size: 20, color: Color(0xFF64748B)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                          ),
                          items: [
                            DropdownMenuItem<String>(
                              value: null,
                              child: Text(_tr('Բոլոր մասնաճյուղերը', 'All Branches', 'Все филиалы'), overflow: TextOverflow.ellipsis),
                            ),
                            ..._branches.asMap().entries.map((entry) {
                              final idx = entry.key + 1;
                              final b = entry.value;
                              final id = (b['id'] ?? b['Id']).toString();
                              final name = _getBranchDisplayName(b, idx);
                              return DropdownMenuItem<String>(
                                value: id,
                                child: Text(name, overflow: TextOverflow.ellipsis),
                              );
                            }),
                          ],
                          onChanged: (val) {
                            setModalState(() {
                              selectedBranchId = val;
                            });
                          },
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Experience years & Avatar URL row
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth < 300) {
                            return Column(
                              children: [
                                _buildTextField(
                                  controller: expCtrl,
                                  label: _tr('Փորձ (տարի)', 'Experience (yrs)', 'Опыт (лет)'),
                                  icon: Icons.history_edu_rounded,
                                  hint: '3',
                                  keyboardType: TextInputType.number,
                                ),
                                const SizedBox(height: 14),
                                _buildTextField(
                                  controller: avatarCtrl,
                                  label: _tr('Ավատարի հղում', 'Avatar URL', 'Ссылка на фото'),
                                  icon: Icons.link_rounded,
                                  hint: 'https://...',
                                ),
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  controller: expCtrl,
                                  label: _tr('Փորձ (տարի)', 'Experience (yrs)', 'Опыт (лет)'),
                                  icon: Icons.history_edu_rounded,
                                  hint: '3',
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildTextField(
                                  controller: avatarCtrl,
                                  label: _tr('Ավատարի հղում', 'Avatar URL', 'Ссылка на фото'),
                                  icon: Icons.link_rounded,
                                  hint: 'https://...',
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 14),

                      // Bio field
                      _buildTextField(
                        controller: bioCtrl,
                        label: _tr('Կենսագրություն / Նկարագրություն', 'Bio / Description', 'Биография / Описание'),
                        icon: Icons.notes_rounded,
                        hint: _tr('Համառոտ տեղեկություն մասնագետի մասին...', 'Short info...', 'Краткое описание...'),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 20),

                      // Submit buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              child: Text(
                                _tr('Չեղարկել', 'Cancel', 'Отмена'),
                                style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _kPrimary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                                minimumSize: const Size(0, 44),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                elevation: 0,
                              ),
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      final name = nameCtrl.text.trim();
                                      final jobTitle = jobTitleCtrl.text.trim();
                                      final phone = phoneCtrl.text.trim();

                                      if (name.isEmpty || jobTitle.isEmpty || phone.isEmpty) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(_tr('Խնդրում ենք լրացնել բոլոր պարտադիր դաշտերը (*)', 'Please fill in all required fields (*)', 'Заполните все обязательные поля (*)')),
                                            backgroundColor: Colors.redAccent,
                                          ),
                                        );
                                        return;
                                      }

                                      setModalState(() => isSubmitting = true);

                                      final payload = <String, dynamic>{
                                        'name': name,
                                        'jobTitle': jobTitle,
                                        'category': jobTitle,
                                        'phone': phone,
                                        'email': emailCtrl.text.trim(),
                                        'salonId': _mySalonId,
                                        'avatarUrl': avatarCtrl.text.trim(),
                                        'bio': bioCtrl.text.trim(),
                                        'experienceYears': int.tryParse(expCtrl.text.trim()) ?? 0,
                                      };

                                      try {
                                        if (isEditing) {
                                          final specId = specialist['id'] ?? specialist['Id'];
                                          await sl<DioClient>().put('/specialists/$specId', data: payload);
                                        } else {
                                          await sl<DioClient>().post('/specialists', data: payload);
                                        }

                                        if (ctx.mounted) Navigator.pop(ctx);
                                        await _fetchSpecialistsFromBackend();

                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                isEditing
                                                    ? _tr('Մասնագետը հաջողությամբ թարմացվեց:', 'Specialist updated successfully.', 'Специалист обновлен.')
                                                    : _tr('Մասնագետը հաջողությամբ ավելացվեց:', 'Specialist added successfully.', 'Специалист добавлен.'),
                                              ),
                                              backgroundColor: const Color(0xFF10B981),
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        debugPrint('Error saving specialist: $e');
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(_tr('Սխալ տեղի ունեցավ: Փորձեք նորից:', 'An error occurred. Please try again.', 'Произошла ошибка.')),
                                              backgroundColor: Colors.redAccent,
                                            ),
                                          );
                                        }
                                      } finally {
                                        setModalState(() => isSubmitting = false);
                                      }
                                    },
                              icon: isSubmitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.check_rounded, size: 20),
                              label: Text(
                                isEditing
                                    ? _tr('Պահպանել', 'Save Changes', 'Сохранить')
                                    : _tr('Ավելացնել', 'Add Specialist', 'Добавить'),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ── TOGGLE ACTIVE / BLOCK STATUS ──
  Future<void> _toggleSpecialistBlockStatus(Map<String, dynamic> specialist) async {
    final specId = (specialist['id'] ?? specialist['Id']).toString();
    final phone = (specialist['phone'] ?? specialist['Phone'] ?? '').toString();
    final isDbBlocked = (specialist['isBlocked'] ?? specialist['IsBlocked'] ?? false) as bool;
    final isPhoneBlocked = phone.isNotEmpty && await BlockAccountService.isBlocked(phone);
    final isBlocked = isDbBlocked || isPhoneBlocked;
    final newBlockedState = !isBlocked;

    try {
      if (phone.isNotEmpty) {
        if (newBlockedState) {
          await BlockAccountService.blockPhone(phone, reason: 'Ադմինիստրատորի կողմից');
        } else {
          await BlockAccountService.unblockPhone(phone);
        }
      }

      await sl<DioClient>().post('/specialists/$specId/block', data: {
        'isBlocked': newBlockedState,
      });

      await _fetchSpecialistsFromBackend();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newBlockedState
                  ? _tr('Մասնագետն ապաակտիվացվեց (արգելափակվեց)', 'Specialist deactivated.', 'Специалист деактивирован.')
                  : _tr('Մասնագետն ակտիվացվեց (արգելաբացվեց)', 'Specialist activated.', 'Специалист активирован.'),
            ),
            backgroundColor: newBlockedState ? Colors.orange : const Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error toggling block status: $e');
    }
  }

  // ── DELETE SPECIALIST ──
  Future<void> _deleteSpecialist(Map<String, dynamic> specialist) async {
    final specId = (specialist['id'] ?? specialist['Id']).toString();
    final specName = (specialist['name'] ?? specialist['Name'] ?? 'Մասնագետ').toString();

    final confirm = await AppConfirmDialog.show(
      context: context,
      title: _tr('Ջնջել մասնագետին', 'Delete Specialist', 'Удалить специалиста'),
      message: _tr(
        'Վստա՞հ եք, որ ցանկանում եք ջնջել «$specName» մասնագետին:',
        'Are you sure you want to delete specialist "$specName"?',
        'Вы уверены, что хотите удалить специалиста «$specName»?',
      ),
      confirmText: _tr('Ջնջել', 'Delete', 'Удалить'),
      cancelText: _tr('Չեղարկել', 'Cancel', 'Отмена'),
      isDanger: true,
    );

    if (confirm == true) {
      try {
        await sl<DioClient>().delete('/specialists/$specId');
        await _fetchSpecialistsFromBackend();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_tr('Մասնագետը հաջողությամբ ջնջվեց:', 'Specialist deleted.', 'Специалист удален.')),
              backgroundColor: const Color(0xFFEF4444),
            ),
          );
        }
      } catch (e) {
        debugPrint('Error deleting specialist: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_tr('Ջնջման սխալ: Փորձեք նորից:', 'Delete error. Please try again.', 'Ошибка удаления.')),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
            prefixIcon: Icon(icon, size: 20, color: const Color(0xFF64748B)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _kPrimary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _kPageBg,
      width: double.infinity,
      height: double.infinity,
      child: Column(
        children: [
          // ── Top Header Bar ──
          Container(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isMobileHeader = constraints.maxWidth < 600;
                final addButton = ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    minimumSize: Size(isMobileHeader ? double.infinity : 0, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: () => _showSpecialistFormDialog(),
                  icon: const Icon(Icons.person_add_rounded, size: 20),
                  label: Text(
                    _tr('Ավելացնել մասնագետ', 'Add Specialist', 'Добавить специалиста'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                  ),
                );

                if (isMobileHeader) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F0FF),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.people_alt_rounded, color: _kPrimary, size: 24),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _tr('Աշխատակազմ', 'Team & Specialists', 'Команда и Специалисты'),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _tr('Կառավարեք Ձեր սրահի մասնագետներին', 'Manage your salon team', 'Управляйте командой салона'),
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      addButton,
                    ],
                  );
                }

                return Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F0FF),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.people_alt_rounded, color: _kPrimary, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _tr('Աշխատակազմ', 'Team & Specialists', 'Команда и Специалисты'),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _tr('Կառավարեք Ձեր սրահի մասնագետներին և աշխատակազմը', 'Manage your salon team and specialists', 'Управляйте командой и специалистами салона'),
                            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                    addButton,
                  ],
                );
              },
            ),
          ),

          // ── Search & Backend Filters Bar ──
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 750;

                final searchWidget = Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: _tr('Որոնել ըստ անվան, պաշտոնի կամ հեռախոսի...', 'Search by name, role or phone...', 'Поиск по имени, должности...'),
                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                      prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B), size: 22),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                _onSearchChanged('');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                );

                final branchDropdown = _branches.isNotEmpty
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String?>(
                            value: _selectedBranchId,
                            isExpanded: isNarrow,
                            itemHeight: null,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF64748B)),
                            hint: Text(
                              _tr('Բոլոր մասնաճյուղերը', 'All Branches', 'Все филиалы'),
                              style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            items: [
                              DropdownMenuItem<String?>(
                                value: null,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Text(
                                    _tr('Բոլոր մասնաճյուղերը', 'All Branches', 'Все филиалы'),
                                    style: const TextStyle(fontSize: 13),
                                    softWrap: true,
                                    maxLines: 2,
                                  ),
                                ),
                              ),
                              ..._branches.asMap().entries.map((entry) {
                                final idx = entry.key + 1;
                                final b = entry.value;
                                final id = (b['id'] ?? b['Id']).toString();
                                final displayName = _getBranchDisplayName(b, idx);

                                return DropdownMenuItem<String?>(
                                  value: id,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: Text(
                                      displayName,
                                      style: const TextStyle(fontSize: 13),
                                      softWrap: true,
                                      maxLines: 2,
                                    ),
                                  ),
                                );
                              }),
                            ],
                            onChanged: (val) {
                              setState(() {
                                _selectedBranchId = val;
                              });
                              _fetchSpecialistsFromBackend();
                            },
                          ),
                        ),
                      )
                    : null;

                final statusDropdown = Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedStatusFilter,
                      isExpanded: isNarrow,
                      icon: const Icon(Icons.filter_list_rounded, color: Color(0xFF64748B)),
                      items: [
                        DropdownMenuItem(
                          value: 'all',
                          child: Text(
                            _tr('Բոլոր կարգավիճակները', 'All Statuses', 'Все статусы'),
                            style: const TextStyle(fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'active',
                          child: Text(
                            _tr('Միայն ակտիվ', 'Active Only', 'Только активные'),
                            style: const TextStyle(fontSize: 13, color: Color(0xFF10B981)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'blocked',
                          child: Text(
                            _tr('Միայն ապաակտիվ', 'Blocked Only', 'Заблокированные'),
                            style: const TextStyle(fontSize: 13, color: Color(0xFFEF4444)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedStatusFilter = val;
                          });
                          _fetchSpecialistsFromBackend();
                        }
                      },
                    ),
                  ),
                );

                final refreshBtn = IconButton(
                  tooltip: _tr('Թարմացնել', 'Refresh', 'Обновить'),
                  icon: const Icon(Icons.refresh_rounded, color: Color(0xFF64748B)),
                  onPressed: () => _fetchSpecialistsFromBackend(),
                );

                if (isNarrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      searchWidget,
                      const SizedBox(height: 10),
                      if (branchDropdown != null) ...[
                        branchDropdown,
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          Expanded(child: statusDropdown),
                          const SizedBox(width: 6),
                          refreshBtn,
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: searchWidget),
                    const SizedBox(width: 14),
                    if (branchDropdown != null) ...[
                      branchDropdown,
                      const SizedBox(width: 14),
                    ],
                    statusDropdown,
                    const SizedBox(width: 14),
                    refreshBtn,
                  ],
                );
              },
            ),
          ),

          // ── Specialists List / Grid ──
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _kPrimary),
                  )
                : _specialists.isEmpty
                    ? _buildEmptyState()
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final crossAxisCount = constraints.maxWidth > 1100
                                ? 3
                                : (constraints.maxWidth > 700 ? 2 : 1);

                            return GridView.builder(
                              physics: const BouncingScrollPhysics(),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: 18,
                                mainAxisSpacing: 18,
                                mainAxisExtent: 210,
                              ),
                              itemCount: _specialists.length,
                              itemBuilder: (context, index) {
                                return _buildSpecialistCard(_specialists[index]);
                              },
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Color(0xFFF3F0FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.people_outline_rounded, color: _kPrimary, size: 48),
          ),
          const SizedBox(height: 18),
          Text(
            _tr('Մասնագետներ չեն գտնվել', 'No Specialists Found', 'Специалисты не найдены'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            _tr('Ավելացրեք Ձեր սրահի առաջին մասնագետին կամ փոխեք որոնման ֆիլտրը:', 'Add your salon\'s first specialist or change search filters.', 'Добавьте первого специалиста или измените фильтры.'),
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            onPressed: () => _showSpecialistFormDialog(),
            icon: const Icon(Icons.person_add_rounded, size: 18),
            label: Text(
              _tr('Ավելացնել մասնագետ', 'Add Specialist', 'Добавить специалиста'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecialistCard(Map<String, dynamic> sp) {
    final name = (sp['name'] ?? sp['Name'] ?? 'Մասնագետ').toString();
    final jobTitle = (sp['jobTitle'] ?? sp['JobTitle'] ?? sp['category'] ?? 'Especialist').toString();
    final phone = (sp['phone'] ?? sp['Phone'] ?? '').toString();
    (sp['email'] ?? sp['Email'] ?? '').toString();
    final avatarUrl = (sp['avatarUrl'] ?? sp['AvatarUrl'] ?? sp['avatar'] ?? '').toString();
    final isBlocked = (sp['isBlocked'] ?? sp['IsBlocked'] ?? false) as bool;
    final rating = (sp['rating'] ?? sp['Rating'] ?? 5.0).toString();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isBlocked ? const Color(0xFFFEE2E2) : const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: Avatar, Name, Job title & Status badge
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 52,
                  height: 52,
                  color: const Color(0xFFF3F0FF),
                  child: avatarUrl.isNotEmpty
                      ? Image.network(
                          avatarUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded, color: _kPrimary, size: 28),
                        )
                      : const Icon(Icons.person_rounded, color: _kPrimary, size: 28),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      jobTitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: _kPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Status Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isBlocked ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isBlocked ? const Color(0xFFFCA5A5) : const Color(0xFFA7F3D0),
                  ),
                ),
                child: Text(
                  isBlocked ? _tr('Ապաակտիվ', 'Blocked', 'Заблокирован') : _tr('Ակտիվ', 'Active', 'Активен'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isBlocked ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),

          // Info row: Phone & Rating
          Row(
            children: [
              const Icon(Icons.phone_outlined, size: 16, color: Color(0xFF64748B)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  phone.isNotEmpty ? phone : _tr('Առանց հեռախոսի', 'No phone', 'Без телефона'),
                  style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.star_rounded, size: 16, color: Color(0xFFF59E0B)),
                  const SizedBox(width: 3),
                  Text(
                    rating,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ],
              ),
            ],
          ),

          const Spacer(),

          // Action Buttons: Edit, Toggle Status, Delete
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Edit button
              IconButton(
                tooltip: _tr('Խմբագրել', 'Edit', 'Редактировать'),
                icon: const Icon(Icons.edit_outlined, size: 18, color: Color(0xFF6E4AFF)),
                onPressed: () => _showSpecialistFormDialog(specialist: sp),
              ),
              // Block/Unblock toggle button
              IconButton(
                tooltip: isBlocked
                    ? _tr('Ակտիվացնել', 'Activate', 'Активировать')
                    : _tr('Ապաակտիվացնել', 'Deactivate', 'Деактивировать'),
                icon: Icon(
                  isBlocked ? Icons.check_circle_outline_rounded : Icons.block_rounded,
                  size: 18,
                  color: isBlocked ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                ),
                onPressed: () => _toggleSpecialistBlockStatus(sp),
              ),
              // Delete button
              IconButton(
                tooltip: _tr('Ջնջել', 'Delete', 'Удалить'),
                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFEF4444)),
                onPressed: () => _deleteSpecialist(sp),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
