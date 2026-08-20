import 'package:flutter/material.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/auth_token_service.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_confirm_dialog.dart';

class SalonBranchesPage extends StatefulWidget {
  const SalonBranchesPage({super.key});

  @override
  State<SalonBranchesPage> createState() => _SalonBranchesPageState();
}

class _SalonBranchesPageState extends State<SalonBranchesPage> {
  static const int _maxBranches = 10;

  bool _isLoading = true;
  String _salonId = '';
  String _salonName = 'Արևիկ գեղեցկության սրահ';
  String _defaultInstagram = '@arevik.beauty.salon';
  String _defaultFacebook = 'fb.com/arevik.beauty.salon';
  String _defaultWorkingHours = '09:00 - 20:00';

  List<Map<String, dynamic>> _branches = [];
  List<Map<String, dynamic>> _availableSpecialists = [];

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
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final userData = await AuthTokenService.getUserData();
      if (userData != null) {
        _salonId = (userData['salonId'] ?? userData['organizationId'] ?? userData['id'] ?? '').toString();
        final name = userData['name'] ?? userData['fullName'] ?? userData['organizationName'];
        if (name != null && name.toString().isNotEmpty) {
          _salonName = name.toString();
        }
      }

      // Fetch specialists registered in Movaa
      await _fetchSpecialists();

      // Fetch branches from API or populate defaults
      await _fetchBranches();
    } catch (e) {
      debugPrint('Error loading branch initial data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchSpecialists() async {
    try {
      // 1. Fetch all specialists registered in Movaa
      final response = await sl<DioClient>().get(
        '/specialists',
        queryParameters: {'activeOnly': false},
      );

      if (response.statusCode == 200 && response.data is List && (response.data as List).isNotEmpty) {
        _availableSpecialists = List<Map<String, dynamic>>.from(response.data);
        return;
      }
    } catch (_) {}

    try {
      // 2. Secondary fetch attempt if admin endpoint is available
      final response = await sl<DioClient>().get('/admin/specialists', queryParameters: {'activeOnly': false});
      if (response.statusCode == 200 && response.data is List && (response.data as List).isNotEmpty) {
        _availableSpecialists = List<Map<String, dynamic>>.from(response.data);
        return;
      }
    } catch (_) {}

    // 3. Fallback registered specialists in Movaa if backend is offline
    _availableSpecialists = [
      {'id': '11fc6914-32d1-4869-9c23-c0e3138cdf45', 'name': 'Անահիտ Թորոսյան', 'jobTitle': 'Վարսահարդար', 'avatar': 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=150'},
      {'id': 'feb4ae6a-4891-4fde-b44e-123456789abc', 'name': 'Լիանա Գևորգյան', 'jobTitle': 'Մատնահարդար', 'avatar': 'https://images.unsplash.com/photo-1580489944761-15a19d654956?w=150'},
      {'id': '33333333-3333-3333-3333-333333333333', 'name': 'Աննա Հովակիմյան', 'jobTitle': 'Վարսահարդար', 'avatar': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150'},
      {'id': 'sp4', 'name': 'Տաթև Աբրահամյան', 'jobTitle': 'Կոսմետոլոգ', 'avatar': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150'},
      {'id': 'sp5', 'name': 'Լիլիթ Պետրոսյան', 'jobTitle': 'Մասաժիստ', 'avatar': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=150'},
      {'id': 'sp6', 'name': 'Էլեն Կարապետյան', 'jobTitle': 'Էսթետիստ', 'avatar': 'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=150'},
    ];
  }

  Future<void> _fetchBranches() async {
    if (_salonId.isEmpty) return;

    try {
      final response = await sl<DioClient>().get('/salons/$_salonId/branches');
      if (response.statusCode == 200 && response.data != null && response.data is List) {
        final list = List<Map<String, dynamic>>.from(response.data);
        if (mounted) {
          setState(() {
            _branches = list;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching branches API: $e');
    }
  }

  Future<void> _toggleBranchStatus(Map<String, dynamic> branch) async {
    final newActive = !(branch['isActive'] == true);
    setState(() {
      branch['isActive'] = newActive;
    });

    final bId = branch['id']?.toString();
    if (bId != null && bId.isNotEmpty && !bId.startsWith('b')) {
      try {
        final salonId = _salonId.isNotEmpty ? _salonId : (branch['organizationId']?.toString() ?? '');
        final endpoint = salonId.isNotEmpty ? '/salons/$salonId/branches/$bId' : '/branches/$bId';
        await sl<DioClient>().put(
          endpoint,
          data: {
            'name': branch['name'],
            'address': branch['address'],
            'phone': branch['phone'],
            'workingHours': branch['workingHours'],
            'status': newActive ? 'ACTIVE' : 'INACTIVE',
            'isMain': branch['isMain'] == true,
            'instagram': branch['instagram'],
            'facebook': branch['facebook'],
            'specialistIds': branch['specialistIds'],
          },
        );
      } catch (e) {
        debugPrint('Error updating branch status API: $e');
      }
    }
  }

  Future<void> _deleteBranch(Map<String, dynamic> branch) async {
    if (branch['isMain'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_tr('Գլխավոր մասնաճյուղը հնարավոր չէ հեռացնել:', 'Cannot delete main branch.', 'Нельзя удалить главный филиал.')),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final confirmed = await AppConfirmDialog.show(
      context: context,
      title: _tr('Հեռացնել մասնաճյուղը', 'Delete Branch', 'Удалить филиал'),
      message: _tr('Վստա՞հ եք, որ ցանկանում եք հեռացնել «${branch['name']}» մասնաճյուղը:', 'Are you sure you want to delete "${branch['name']}"?', 'Вы уверены, что хотите удалить филиал "${branch['name']}"?'),
      confirmText: _tr('Հեռացնել', 'Delete', 'Удалить'),
      cancelText: _tr('Չեղարկել', 'Cancel', 'Отмена'),
      isDanger: true,
      icon: Icons.delete_forever_rounded,
    );

    if (confirmed == true) {
      final bId = branch['id']?.toString();
      if (bId != null && bId.isNotEmpty && !bId.startsWith('b')) {
        try {
          final salonId = _salonId.isNotEmpty ? _salonId : (branch['organizationId']?.toString() ?? '');
          final endpoint = salonId.isNotEmpty ? '/salons/$salonId/branches/$bId' : '/branches/$bId';
          await sl<DioClient>().delete(endpoint);
        } catch (e) {
          debugPrint('Error deleting branch API: $e');
        }
      }

      setState(() {
        _branches.removeWhere((b) => b['id'] == branch['id']);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_tr('Մասնաճյուղը հեռացվեց', 'Branch deleted', 'Филиал удален')),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showAddEditBranchModal([Map<String, dynamic>? branchToEdit]) {
    if (branchToEdit == null && _branches.length >= _maxBranches) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_tr('Լրացել է առավելագույն 10 մասնաճյուղի սահմանաչափը:', 'Maximum limit of 10 branches reached.', 'Достигнут лимит в 10 филиалов.')),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final isEditing = branchToEdit != null;

    final nameController = TextEditingController(
      text: isEditing ? branchToEdit['name'] : '$_salonName - Մասնաճյուղ ${_branches.length + 1}',
    );
    final addressController = TextEditingController(
      text: isEditing ? branchToEdit['address'] : '',
    );
    final phoneController = TextEditingController(
      text: isEditing ? branchToEdit['phone'] : '+374 ',
    );
    final workingHoursController = TextEditingController(
      text: isEditing ? (branchToEdit['workingHours'] ?? _defaultWorkingHours) : _defaultWorkingHours,
    );
    final instagramController = TextEditingController(
      text: isEditing ? (branchToEdit['instagram'] ?? _defaultInstagram) : _defaultInstagram,
    );
    final facebookController = TextEditingController(
      text: isEditing ? (branchToEdit['facebook'] ?? _defaultFacebook) : _defaultFacebook,
    );

    bool isMainBranch = isEditing ? (branchToEdit['isMain'] == true) : (_branches.isEmpty);
    List<String> selectedSpecialistIds = isEditing
        ? List<String>.from(branchToEdit['specialistIds'] ?? [])
        : [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Modal Header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.storefront_rounded, color: AppColors.primary, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isEditing
                                    ? _tr('Խմբագրել մասնաճյուղը', 'Edit Branch', 'Редактировать филиал')
                                    : _tr('Ավելացնել մասնաճյուղ', 'Add Branch', 'Добавить филиал'),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary),
                              ),
                              Text(
                                _tr('Լրացրեք մասնաճյուղի տվյալներն ու կցեք մասնագետներ', 'Fill branch details and assign specialists', 'Заполните данные филиала и прикрепите специалистов'),
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.grey),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),

                  // Modal Form Body
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Main Branch Checkbox
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: isMainBranch ? const Color(0xFFFFFBEB) : const Color(0xFFF8F9FD),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isMainBranch ? const Color(0xFFFCD34D) : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isMainBranch ? Icons.star_rounded : Icons.star_outline_rounded,
                                  color: isMainBranch ? const Color(0xFFD97706) : Colors.grey,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _tr('Գլխավոր մասնաճյուղ', 'Main Branch', 'Главный филиал'),
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                                      ),
                                      Text(
                                        _tr('Համարվում է սրահի առաջնային հասցեն', 'Primary salon location', 'Считается основным адресом'),
                                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: isMainBranch,
                                  activeThumbColor: const Color(0xFFD97706),
                                  onChanged: (val) {
                                    setModalState(() {
                                      isMainBranch = val;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Branch Name
                          _buildTextField(
                            controller: nameController,
                            label: _tr('Մասնաճյուղի անվանում', 'Branch Name', 'Название филиала'),
                            icon: Icons.store_rounded,
                            hint: 'Օր. Արևիկ - Կենտրոն',
                          ),
                          const SizedBox(height: 14),

                          // Address
                          _buildTextField(
                            controller: addressController,
                            label: _tr('Հասցե (պարտադիր)', 'Address (required)', 'Адрес (обязательно)'),
                            icon: Icons.location_on_rounded,
                            hint: 'Օր. Թումանյան 8, Երևան',
                          ),
                          const SizedBox(height: 14),

                          // Phone & Working Hours Row
                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  controller: phoneController,
                                  label: _tr('Հեռախոսահամար', 'Phone', 'Телефон'),
                                  icon: Icons.phone_rounded,
                                  hint: '+374 10 ...',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildTextField(
                                  controller: workingHoursController,
                                  label: _tr('Աշխատանքային ժամեր', 'Working Hours', 'Рабочие часы'),
                                  icon: Icons.access_time_rounded,
                                  hint: '09:00 - 20:00',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Auto-inherited Social Links Section
                          Row(
                            children: [
                              const Icon(Icons.share_rounded, size: 18, color: AppColors.primary),
                              const SizedBox(width: 8),
                              Text(
                                _tr('Սոց. էջեր (սրահի տվյալները լրացվում են ավտոմատ)', 'Social Links (Auto-inherited from Salon)', 'Соц. сети (автоматом из салона)'),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          _buildTextField(
                            controller: instagramController,
                            label: _tr('Instagram էջ (կամ մասնաճյուղի առանձին էջ)', 'Instagram Handle', 'Instagram филиала'),
                            icon: Icons.camera_alt_rounded,
                            hint: '@arevik.salon',
                          ),
                          const SizedBox(height: 12),

                          _buildTextField(
                            controller: facebookController,
                            label: _tr('Facebook էջ', 'Facebook Page', 'Facebook страница'),
                            icon: Icons.facebook_rounded,
                            hint: 'fb.com/arevik.salon',
                          ),
                          const SizedBox(height: 22),

                          // Specialist Assignment Section
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.people_alt_rounded, size: 18, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    _tr('Կցված մասնագետներ (${selectedSpecialistIds.length})', 'Assigned Specialists (${selectedSpecialistIds.length})', 'Прикрепленные специалисты (${selectedSpecialistIds.length})'),
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.textPrimary),
                                  ),
                                ],
                              ),
                              Text(
                                _tr('Մուվայի մասնագետներ', 'Movaa Specialists', 'Специалисты Movaa'),
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          if (_availableSpecialists.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(color: const Color(0xFFF8F9FD), borderRadius: BorderRadius.circular(12)),
                              child: Text(_tr('Հասանելի մասնագետներ չկան:', 'No specialists available.', 'Нет доступных специалистов.')),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _availableSpecialists.map((sp) {
                                final spId = sp['id'].toString();
                                final isSelected = selectedSpecialistIds.contains(spId);
                                final roleStr = (sp['jobTitle'] ?? sp['jobTitleHy'] ?? sp['category'] ?? sp['role'] ?? '').toString();
                                final roleLabel = roleStr.isNotEmpty ? ' ($roleStr)' : '';
                                final avatarUrl = (sp['avatarUrl'] ?? sp['avatar'] ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150').toString();

                                return FilterChip(
                                  selected: isSelected,
                                  showCheckmark: true,
                                  selectedColor: AppColors.primary.withValues(alpha: 0.15),
                                  checkmarkColor: AppColors.primary,
                                  backgroundColor: const Color(0xFFF1F5F9),
                                  side: BorderSide(
                                    color: isSelected ? AppColors.primary : Colors.transparent,
                                  ),
                                  avatar: CircleAvatar(
                                    backgroundImage: NetworkImage(avatarUrl),
                                    radius: 12,
                                  ),
                                  label: Text(
                                    '${sp['name']}$roleLabel',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                                    ),
                                  ),
                                  onSelected: (val) {
                                    setModalState(() {
                                      if (val) {
                                        selectedSpecialistIds.add(spId);
                                      } else {
                                        selectedSpecialistIds.remove(spId);
                                      }
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),

                  // Modal Action Buttons
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text(_tr('Չեղարկել', 'Cancel', 'Отмена')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              final nameStr = nameController.text.trim();
                              final addrStr = addressController.text.trim();
                              if (nameStr.isEmpty || addrStr.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(_tr('Խնդրում ենք լրացնել անվանումն ու հասցեն:', 'Please fill name and address.', 'Заполните название и адрес.')),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                                return;
                              }

                              final payload = {
                                'name': nameStr,
                                'address': addrStr,
                                'phone': phoneController.text.trim(),
                                'workingHours': workingHoursController.text.trim(),
                                'instagram': instagramController.text.trim(),
                                'facebook': facebookController.text.trim(),
                                'isMain': isMainBranch,
                                'status': (isEditing && branchToEdit['isActive'] == false) ? 'INACTIVE' : 'ACTIVE',
                                'specialistIds': selectedSpecialistIds,
                              };

                              Map<String, dynamic>? resultBranch;
                              try {
                                if (isEditing) {
                                  final bId = branchToEdit['id']?.toString();
                                  if (bId != null && !bId.startsWith('b')) {
                                    final salonId = _salonId.isNotEmpty ? _salonId : (branchToEdit['organizationId']?.toString() ?? '');
                                    final endpoint = salonId.isNotEmpty ? '/salons/$salonId/branches/$bId' : '/branches/$bId';
                                    final res = await sl<DioClient>().put(endpoint, data: payload);
                                    if (res.statusCode == 200 && res.data != null && res.data is Map) {
                                      resultBranch = Map<String, dynamic>.from(res.data);
                                    }
                                  }
                                } else {
                                  if (_salonId.isNotEmpty) {
                                    final res = await sl<DioClient>().post('/organizations/$_salonId/branches', data: payload);
                                    if ((res.statusCode == 200 || res.statusCode == 201) && res.data != null && res.data is Map) {
                                      resultBranch = Map<String, dynamic>.from(res.data);
                                    }
                                  }
                                }
                              } catch (e) {
                                debugPrint('Error saving branch API: $e');
                              }

                              setState(() {
                                if (isMainBranch) {
                                  for (var b in _branches) {
                                    b['isMain'] = false;
                                  }
                                }

                                final branchData = resultBranch ?? {
                                  'id': isEditing ? branchToEdit['id'] : 'b_${DateTime.now().millisecondsSinceEpoch}',
                                  'name': nameStr,
                                  'isMain': isMainBranch,
                                  'address': addrStr,
                                  'phone': phoneController.text.trim(),
                                  'workingHours': workingHoursController.text.trim(),
                                  'instagram': instagramController.text.trim(),
                                  'facebook': facebookController.text.trim(),
                                  'isActive': isEditing ? (branchToEdit['isActive'] ?? true) : true,
                                  'specialistIds': selectedSpecialistIds,
                                };

                                if (isEditing) {
                                  final idx = _branches.indexWhere((b) => b['id'] == branchToEdit['id']);
                                  if (idx != -1) _branches[idx] = branchData;
                                } else {
                                  _branches.insert(0, branchData);
                                }
                              });

                              Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(isEditing
                                        ? _tr('Մասնաճյուղը թարմացվեց', 'Branch updated', 'Филиал обновлен')
                                        : _tr('Նոր մասնաճյուղն ավելացվեց', 'New branch added', 'Новый филиал добавлен')),
                                    backgroundColor: AppColors.success,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text(
                              isEditing ? _tr('Պահպանել', 'Save', 'Сохранить') : _tr('Ավելացնել', 'Add', 'Добавить'),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 18, color: AppColors.primary.withValues(alpha: 0.7)),
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
            filled: true,
            fillColor: const Color(0xFFF8F9FD),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Bar with Title & Add Branch Button
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _tr('Մասնաճյուղեր', 'Branches', 'Филиалы'),
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _tr('Կառավարեք սրահի մասնաճյուղերը (առավելագույնը 10)', 'Manage salon branches (up to 10)', 'Управление филиалами салона (до 10)'),
                                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Branch limit counter pill
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: _branches.length >= _maxBranches
                                    ? AppColors.warning.withValues(alpha: 0.15)
                                    : AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.store_rounded,
                                    size: 15,
                                    color: _branches.length >= _maxBranches ? AppColors.warning : AppColors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${_branches.length}/$_maxBranches',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12.5,
                                      color: _branches.length >= _maxBranches ? AppColors.warning : AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (_branches.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _branches.length >= _maxBranches ? null : () => _showAddEditBranchModal(),
                              icon: const Icon(Icons.add_location_alt_rounded, size: 18, color: Colors.white),
                              label: Text(_tr('Ավելացնել մասնաճյուղ', 'Add New Branch', 'Добавить филиал')),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 0,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Max Limit Warning Banner if >= 10
                    if (_branches.length >= _maxBranches)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFCD34D)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _tr('Դուք օգտագործում եք առավելագույն 10 մասնաճյուղի սահմանաչափը:', 'You are using the maximum limit of 10 branches.', 'Вы используете максимальный лимит в 10 филиалов.'),
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Branch List Grid / ListView
                    Expanded(
                      child: _branches.isEmpty
                          ? _buildEmptyState()
                          : ListView.separated(
                              physics: const BouncingScrollPhysics(),
                              itemCount: _branches.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                final branch = _branches[index];
                                return _buildBranchCard(branch);
                              },
                            ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.storefront_rounded, size: 48, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            _tr('Մասնաճյուղեր ավելացված չեն', 'No Branches Added', 'Филиалы не добавлены'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            _tr('Ստեղծեք Ձեր սրահի առաջին մասնաճյուղը', 'Create your salon\'s first branch', 'Создайте первый филиал вашего салона'),
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _showAddEditBranchModal(),
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: Text(_tr('Ավելացնել մասնաճյուղ', 'Add Branch', 'Добавить филиал')),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBranchCard(Map<String, dynamic> branch) {
    final bool isMain = branch['isMain'] == true;
    final bool isActive = branch['isActive'] == true;
    final List<String> specIds = List<String>.from(branch['specialistIds'] ?? []);
    final assignedSpecialists = _availableSpecialists.where((sp) => specIds.contains(sp['id'].toString())).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isMain ? AppColors.primary.withValues(alpha: 0.4) : const Color(0xFFF1F5F9),
          width: isMain ? 1.5 : 1,
        ),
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
          // Card Top Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isMain
                              ? [const Color(0xFF6E4AFF), const Color(0xFF906BFF)]
                              : [const Color(0xFF94A3B8), const Color(0xFFCBD5E1)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        isMain ? Icons.star_rounded : Icons.store_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  branch['name'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isMain) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: const Color(0xFFFCD34D)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.star_rounded, size: 12, color: Color(0xFFD97706)),
                                      const SizedBox(width: 4),
                                      Text(
                                        _tr('Գլխավոր', 'Main', 'Главный'),
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFD97706)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.location_on_rounded, size: 14, color: AppColors.primary),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  branch['address'] ?? '',
                                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Info Chips Row (Phone, Working Hours)
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    if ((branch['phone'] ?? '').toString().isNotEmpty)
                      _buildChip(Icons.phone_rounded, branch['phone'], const Color(0xFF3B82F6)),
                    if ((branch['workingHours'] ?? '').toString().isNotEmpty)
                      _buildChip(Icons.access_time_rounded, branch['workingHours'], const Color(0xFF10B981)),
                  ],
                ),
                const SizedBox(height: 10),

                // Social Links Chips (Instagram, Facebook)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if ((branch['instagram'] ?? '').toString().isNotEmpty)
                      _buildSocialChip(
                        Icons.camera_alt_rounded,
                        branch['instagram'],
                        const Color(0xFFE1306C),
                        branch['instagram'] == _defaultInstagram ? _tr('(Սրահի IG)', '(Default IG)', '(Салон IG)') : _tr('(Առանձին IG)', '(Custom IG)', '(Свой IG)'),
                      ),
                    if ((branch['facebook'] ?? '').toString().isNotEmpty)
                      _buildSocialChip(
                        Icons.facebook_rounded,
                        branch['facebook'],
                        const Color(0xFF1877F2),
                        branch['facebook'] == _defaultFacebook ? _tr('(Սրահի FB)', '(Default FB)', '(Салон FB)') : _tr('(Առանձին FB)', '(Custom FB)', '(Свой FB)'),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // Attached Specialists Avatars Row
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FD),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.people_alt_rounded, size: 16, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        _tr('Կցված մասնագետներ:', 'Assigned Specialists:', 'Специалисты:'),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                      ),
                      const SizedBox(width: 8),
                      if (assignedSpecialists.isEmpty)
                        Text(
                          _tr('Կցված չեն', 'None assigned', 'Не назначены'),
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        )
                      else ...[
                        Expanded(
                          child: SizedBox(
                            height: 26,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: assignedSpecialists.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 4),
                              itemBuilder: (ctx, idx) {
                                final sp = assignedSpecialists[idx];
                                return Tooltip(
                                  message: '${sp['name']} (${sp['role'] ?? ''})',
                                  child: CircleAvatar(
                                    radius: 13,
                                    backgroundImage: NetworkImage(sp['avatar'] ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150'),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${assignedSpecialists.length}',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Card Bottom Action Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFFFAFAFC),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(17)),
              border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
            ),
            child: Row(
              children: [
                Switch(
                  value: isActive,
                  activeThumbColor: AppColors.primary,
                  onChanged: (_) => _toggleBranchStatus(branch),
                ),
                Text(
                  isActive ? _tr('Ակտիվ', 'Active', 'Активен') : _tr('Ապաակտիվ', 'Inactive', 'Неактивен'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isActive ? AppColors.success : AppColors.textMuted,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.edit_rounded, size: 18, color: Color(0xFF5B70F7)),
                  tooltip: 'Edit Branch',
                  onPressed: () => _showAddEditBranchModal(branch),
                ),
                if (!isMain)
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                    tooltip: 'Delete Branch',
                    onPressed: () => _deleteBranch(branch),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialChip(IconData icon, String handle, Color color, String badge) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            handle,
            style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 4),
          Text(
            badge,
            style: TextStyle(fontSize: 10, color: color.withValues(alpha: 0.7)),
          ),
        ],
      ),
    );
  }
}
