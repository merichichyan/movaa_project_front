import 'package:flutter/material.dart';
import '../../widgets/app_story_promo_dialog.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/auth_token_service.dart';
import '../../../core/theme/app_colors.dart';

class SalonResourcesPage extends StatefulWidget {
  const SalonResourcesPage({super.key});

  @override
  State<SalonResourcesPage> createState() => _SalonResourcesPageState();
}

class _SalonResourcesPageState extends State<SalonResourcesPage> with SingleTickerProviderStateMixin {
  List<dynamic> _resources = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _mySalonId;

  final TextEditingController _searchController = TextEditingController();

  static const Color _kPageBg = Color(0xFFF7F8FC);
  static const Color _kSurface = Colors.white;
  static const Color _kGradientStart = Color(0xFF6366F1);
  static const Color _kGradientEnd = Color(0xFF8B5CF6);
  static const double _kRadius = 18.0;

  String get _currentLang => LanguageController.instance.currentLanguage.code;
  String _t(String key, {String? fallback}) => AppDictionary.translate(key, _currentLang, fallback: fallback);

  String _tr(String hy, String en, String ru) {
    final lang = _currentLang.toLowerCase();
    if (lang.startsWith('hy')) return hy;
    if (lang.startsWith('ru')) return ru;
    return en;
  }

  @override
  void initState() {
    super.initState();
    _fetchResources();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Map<String, List<String>> _resourceBoundServices = {};

  Future<void> _fetchResources() async {
    setState(() => _isLoading = true);
    try {
      final userData = await AuthTokenService.getUserData();
      if (userData != null) {
        _mySalonId = (userData['salonId'] ?? userData['SalonId'] ?? userData['organizationId'] ?? userData['id'] ?? userData['Id'])?.toString();
      }

      final Map<String, dynamic> queryParams = {};
      if (_mySalonId != null && _mySalonId!.isNotEmpty) {
        queryParams['salonId'] = _mySalonId;
      }

      final response = await sl<DioClient>().get('/salon-resources', queryParameters: queryParams);
      
      Map<String, List<String>> boundMap = {};
      try {
        final mappingsRes = await sl<DioClient>().get('/service-resources', queryParameters: queryParams);
        if (mappingsRes.statusCode == 200 && mappingsRes.data is List) {
          for (var item in mappingsRes.data) {
            final rId = (item['resourceId'] ?? item['ResourceId'])?.toString();
            final sName = (item['serviceName'] ?? item['ServiceName'] ?? item['serviceId'] ?? item['ServiceId'])?.toString();
            if (rId != null && sName != null) {
              boundMap.putIfAbsent(rId, () => []).add(sName);
            }
          }
        }
      } catch (_) {}

      if (response.statusCode == 200 && response.data is List) {
        if (mounted) {
          setState(() {
            _resources = List.from(response.data);
            _resourceBoundServices = boundMap;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleResourceActive(dynamic resource) async {
    final resourceId = resource['id'] ?? resource['Id'];
    final currentStatus = resource['isActive'] == true || resource['IsActive'] == true;
    final newStatus = !currentStatus;

    setState(() {
      resource['isActive'] = newStatus;
      resource['IsActive'] = newStatus;
    });

    try {
      await sl<DioClient>().post('/salon-resources/$resourceId/toggle', data: {'isActive': newStatus});
    } catch (e) {
      setState(() {
        resource['isActive'] = currentStatus;
        resource['IsActive'] = currentStatus;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_tr('Սխալ փոփոխելիս: $e', 'Error toggling status: $e', 'Ошибка изменения статуса: $e')),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  Future<void> _deleteResource(dynamic resource) async {
    final resourceId = resource['id'] ?? resource['Id'];
    final name = resource['name'] ?? resource['Name'] ?? '';

    final confirm = await AppConfirmDialog.show(
      context: context,
      title: _tr('Ջնջել ռեսուրսը', 'Delete Resource', 'Удалить ресурс'),
      message: _tr('Վստա՞հ եք, որ ցանկանում եք ջնջել "$name" ռեսուրսը:', 'Are you sure you want to delete "$name"?', 'Вы уверены, что хотите удалить "$name"?'),
      confirmText: _tr('Ջնջել', 'Delete', 'Удалить'),
      cancelText: _tr('Չեղարկել', 'Cancel', 'Отмена'),
      isDanger: true,
      icon: Icons.delete_outline_rounded,
    );

    if (confirm != true) return;

    try {
      await sl<DioClient>().delete('/salon-resources/$resourceId');
      _fetchResources();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_tr('Ռեսուրսը ջնջվեց', 'Resource deleted', 'Ресурс удален')),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_tr('Սխալ ջնջելիս: $e', 'Error deleting: $e', 'Ошибка удаления: $e')),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  void _showBindServiceModal(dynamic resource) {
    final resourceId = (resource['id'] ?? resource['Id'])?.toString();
    final resourceName = (resource['name'] ?? resource['Name'])?.toString() ?? '';
    if (resourceId == null) return;

    final List<String> availableServices = [
      'Ոտնահարդարում (Pedicure)',
      'Մատնահարդարում (Manicure)',
      'Վարսահարդարում (Hair Styling)',
      'Մաշկի Խնամք (Skin Care)',
      'Դիմահարդարում (Makeup)',
      'Մերսում (Massage)',
    ];

    final Set<String> selectedServices = Set.from(_resourceBoundServices[resourceId] ?? []);
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.link_rounded, color: AppColors.primary, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _tr('Կապել Ծառայության Հետ', 'Bind to Service', 'Связать с услугой'),
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                            Text(
                              resourceName,
                              style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _tr(
                      'Ընտրեք այն ծառայությունները, որոնք պահանջում են այս ռեսուրսը/սարքավորումը ամրագրելիս.',
                      'Select services that require this resource/equipment during booking.',
                      'Выберите услуги, требующие этот ресурс/оборудование при бронировании.',
                    ),
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: availableServices.length,
                      itemBuilder: (context, index) {
                        final service = availableServices[index];
                        final isSelected = selectedServices.contains(service);
                        return CheckboxListTile(
                          value: isSelected,
                          title: Text(service, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          activeColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          onChanged: (val) {
                            setModalState(() {
                              if (val == true) {
                                selectedServices.add(service);
                              } else {
                                selectedServices.remove(service);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              setModalState(() => isSubmitting = true);
                              try {
                                for (var s in selectedServices) {
                                  await sl<DioClient>().post('/service-resources/map', data: {
                                    'salonId': _mySalonId,
                                    'serviceId': s,
                                    'serviceName': s,
                                    'resourceIds': [resourceId],
                                  });
                                }
                                if (mounted) {
                                  Navigator.pop(ctx);
                                  _fetchResources();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(_tr('Ծառայությունները հաջողությամբ կապվեցին ռեսուրսին', 'Services mapped successfully', 'Услуги успешно связаны')),
                                      backgroundColor: Colors.green.shade700,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                  );
                                }
                              } catch (e) {
                                setModalState(() => isSubmitting = false);
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: isSubmitting
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(_tr('Պահպանել Կապը', 'Save Binding', 'Сохранить связь'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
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

  void _showAddEditResourceModal([dynamic resource]) {
    final isEditing = resource != null;

    final nameController = TextEditingController(text: resource?['name'] ?? resource?['Name'] ?? '');
    final quantityController = TextEditingController(text: resource != null && (resource['quantity'] ?? resource['Quantity']) != null ? '${resource['quantity'] ?? resource['Quantity']}' : '1');
    final descriptionController = TextEditingController(text: resource?['description'] ?? resource?['Description'] ?? '');

    bool isActive = isEditing ? (resource['isActive'] == true || resource['IsActive'] == true) : true;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            decoration: const BoxDecoration(
              color: _kSurface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 12, bottom: 20),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: const Color(0xFFE0DFF0), borderRadius: BorderRadius.circular(4)),
                    ),
                  ),

                  // Modal Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [_kGradientStart, _kGradientEnd]),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(isEditing ? Icons.edit_rounded : Icons.add_business_rounded, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isEditing ? _tr('Խմբագրել Ռեսուրսը', 'Edit Resource', 'Редактировать Ресурс') : _tr('Ավելացնել Ռեսուրս', 'Add Resource', 'Добавить Ресурс'),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary, letterSpacing: -0.3),
                        ),
                      ),
                      IconButton(
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(color: _kPageBg, borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
                        ),
                        onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Name Field
                  _SectionLabel(_tr('1. Անվանում *', '1. Name *', '1. Название *')),
                  TextField(
                    controller: nameController,
                    decoration: _fieldDecoration(_tr('Օր. Մասաժի Սեղան N1, Լազեր', 'e.g. Massage Table N1', 'Напр. Массажный стол N1'), icon: Icons.inventory_2_rounded),
                  ),
                  const SizedBox(height: 20),

                  // Quantity Field
                  _SectionLabel(_tr('2. Քանակ *', '2. Quantity *', '2. Количество *')),
                  TextField(
                    controller: quantityController,
                    keyboardType: TextInputType.number,
                    decoration: _fieldDecoration(_tr('Քանակ (օր. 1)', 'Quantity (e.g. 1)', 'Количество (напр. 1)'), icon: Icons.numbers_rounded),
                  ),
                  const SizedBox(height: 20),

                  // Description Field
                  _SectionLabel(_tr('3. Նկարագրություն / Նշումներ', '3. Description / Notes', '3. Описание / Заметки')),
                  TextField(
                    controller: descriptionController,
                    maxLines: 2,
                    decoration: _fieldDecoration(_tr('Լրացուցիչ տեղեկություն...', 'Additional info...', 'Дополнительная информация...'), icon: Icons.notes_rounded),
                  ),
                  const SizedBox(height: 20),

                  // Active Switch
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: _kPageBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(isActive ? Icons.check_circle_rounded : Icons.pause_circle_rounded, color: isActive ? AppColors.success : AppColors.textSecondary, size: 22),
                            const SizedBox(width: 10),
                            Text(
                              isActive ? _tr('Ակտիվ է', 'Active', 'Активен') : _tr('Պասիվ է', 'Inactive', 'Неактивен'),
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary),
                            ),
                          ],
                        ),
                        Switch(
                          value: isActive,
                          activeThumbColor: AppColors.primary,
                          onChanged: (val) => setModalState(() => isActive = val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: isSubmitting ? null : const LinearGradient(colors: [_kGradientStart, _kGradientEnd]),
                        color: isSubmitting ? AppColors.border : null,
                        borderRadius: BorderRadius.circular(_kRadius),
                        boxShadow: isSubmitting ? [] : [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_kRadius)),
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () => _submitResource(
                                  ctx: ctx,
                                  setModalState: setModalState,
                                  isEditing: isEditing,
                                  resource: resource,
                                  nameController: nameController,
                                  quantityController: quantityController,
                                  descriptionController: descriptionController,
                                  isActive: isActive,
                                  isSubmittingSetter: (v) => setModalState(() => isSubmitting = v),
                                ),
                        child: isSubmitting
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 20),
                                  const SizedBox(width: 8),
                                  Text(_t('save'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.3)),
                                ],
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _submitResource({
    required BuildContext ctx,
    required StateSetter setModalState,
    required bool isEditing,
    required dynamic resource,
    required TextEditingController nameController,
    required TextEditingController quantityController,
    required TextEditingController descriptionController,
    required bool isActive,
    required void Function(bool) isSubmittingSetter,
  }) async {
    final name = nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_tr('Անվանումը պարտադիր է', 'Name is required', 'Название обязательно')),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.warning,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final qty = int.tryParse(quantityController.text.trim()) ?? 1;
    final desc = descriptionController.text.trim();

    isSubmittingSetter(true);

    try {
      if (isEditing) {
        final resourceId = resource['id'] ?? resource['Id'];
        final payload = {
          'name': name,
          'quantity': qty,
          'description': desc.isNotEmpty ? desc : null,
          'isActive': isActive,
        };
        await sl<DioClient>().put('/salon-resources/$resourceId', data: payload);
      } else {
        final payload = {
          'salonId': _mySalonId,
          'name': name,
          'quantity': qty,
          'description': desc.isNotEmpty ? desc : null,
          'isActive': isActive,
        };
        await sl<DioClient>().post('/salon-resources', data: payload);
      }

      if (mounted) {
        Navigator.pop(ctx);
        _fetchResources();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing ? _tr('Փոփոխությունները պահպանվեցին', 'Changes saved', 'Изменения сохранены') : _tr('Ռեսուրսն ավելացվեց', 'Resource added', 'Ресурс добавлен')),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.success,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      isSubmittingSetter(false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving resource: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  List<dynamic> get _filteredResources {
    if (_searchQuery.trim().isEmpty) return _resources;
    final q = _searchQuery.trim().toLowerCase();
    return _resources.where((r) {
      final name = (r['name'] ?? r['Name'] ?? '').toString().toLowerCase();
      final desc = (r['description'] ?? r['Description'] ?? '').toString().toLowerCase();
      return name.contains(q) || desc.contains(q);
    }).toList();
  }

  IconData _getResourceIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('սեղան') || lower.contains('table')) return Icons.single_bed_rounded;
    if (lower.contains('սարք') || lower.contains('ապարատ') || lower.contains('laser') || lower.contains('device')) return Icons.precision_manufacturing_rounded;
    if (lower.contains('աթոռ') || lower.contains('chair')) return Icons.chair_rounded;
    if (lower.contains('սենյակ') || lower.contains('room')) return Icons.meeting_room_rounded;
    if (lower.contains('մկրատ') || lower.contains('scissors')) return Icons.content_cut_rounded;
    return Icons.inventory_2_rounded;
  }

  InputDecoration _fieldDecoration(String hintText, {required IconData icon}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
      prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
      filled: true,
      fillColor: _kPageBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredResources;

    return Scaffold(
      backgroundColor: _kPageBg,
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context)
            ? GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2))]),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppColors.textPrimary),
                ),
              )
            : null,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_tr('Ռեսուրսներ և Սարքավորումներ', 'Resources & Equipment', 'Ресурсы и Оборудование'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary, letterSpacing: -0.3)),
            if (_resources.isNotEmpty)
              Text('${_resources.length} ${_tr('ռեսուրս', 'resources', 'ресурсов')}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
          ],
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 20),
            ),
            tooltip: 'Instagram Story Generator',
            onPressed: () {
              AppStoryPromoDialog.show(
                context: context,
                salonOrSpecialistName: 'MO VAA Salon',
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
            child: GestureDetector(
              onTap: () => _showAddEditResourceModal(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_kGradientStart, _kGradientEnd]),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 2),
                    Text(_tr('Ավելացնել', 'Add', 'Добавить'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(width: 42, height: 42, child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 3, backgroundColor: AppColors.primary.withValues(alpha: 0.1))),
                  const SizedBox(height: 16),
                  Text(_tr('Բեռնվում է...', 'Loading...', 'Загрузка...'), style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                ],
              ),
            )
          : Column(
              children: [
                // Search bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: _tr('Որոնել ռեսուրս...', 'Search resource...', 'Поиск ресурса...'),
                      hintStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18, color: AppColors.textSecondary),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
                    ),
                  ),
                ),

                // Content list
                Expanded(
                  child: filtered.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) => _buildResourceCard(filtered[index]),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.inventory_2_outlined, size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            Text(_tr('Դեռ ոչ մի ռեսուրս', 'No resources yet', 'Нет ресурсов'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            Text(
              _tr('Ավելացրեք ձեր առաջին աշխատատեղային ռեսուրսը կամ սարքավորումը', 'Add your first workplace resource or equipment', 'Добавьте ваш первый рабочий ресурс или оборудование'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 4,
                shadowColor: AppColors.primary.withValues(alpha: 0.3),
              ),
              onPressed: () => _showAddEditResourceModal(),
              icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
              label: Text(_tr('Ավելացնել Ռեսուրս', 'Add Resource', 'Добавить Ресурс'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResourceCard(dynamic item) {
    final id = (item['id'] ?? item['Id'] ?? '').toString();
    final rawName = (item['name'] ?? item['Name'] ?? '—').toString();
    final name = AppDictionary.translate(rawName, _currentLang);
    final qty = item['quantity'] ?? item['Quantity'] ?? 1;
    final desc = (item['description'] ?? item['Description'] ?? '').toString();
    final isActive = item['isActive'] == true || item['IsActive'] == true;
    final boundServices = _resourceBoundServices[id] ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: isActive ? const Color(0xFFEFEFF6) : Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon Badge
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isActive ? [_kGradientStart.withValues(alpha: 0.15), _kGradientEnd.withValues(alpha: 0.15)] : [Colors.grey[200]!, Colors.grey[200]!],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(_getResourceIcon(name), color: isActive ? AppColors.primary : Colors.grey[500], size: 22),
            ),
            const SizedBox(width: 10),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isActive ? AppColors.textPrimary : AppColors.textSecondary,
                            decoration: isActive ? null : TextDecoration.lineThrough,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${_tr("Քանակ", "Qty", "Кол-во")}: $qty',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.3),
                    ),
                  ],
                  if (boundServices.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: boundServices.map((serviceName) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.link_rounded, size: 12, color: AppColors.primary),
                              const SizedBox(width: 4),
                              Text(
                                serviceName,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),

            // Actions
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    value: isActive,
                    activeThumbColor: AppColors.primary,
                    onChanged: (_) => _toggleResourceActive(item),
                  ),
                ),
                Wrap(
                  spacing: 0,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.link_rounded, size: 18, color: AppColors.primary),
                      tooltip: _tr('Կապել Ծառայության Հետ', 'Bind to Service', 'Связать с услугой'),
                      onPressed: () => _showBindServiceModal(item),
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                      onPressed: () => _showAddEditResourceModal(item),
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                      onPressed: () => _deleteResource(item),
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
    );
  }
}
