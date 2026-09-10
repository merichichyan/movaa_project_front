import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/services/auth_token_service.dart';
import '../../../core/services/block_account_service.dart';
import '../../../core/services/favorites_service.dart';
import '../../../core/theme/app_colors.dart';
import '../login/login_page.dart';
import '../../../core/di/injection_container.dart';
import '../../../features/home/data/datasources/home_remote_datasource.dart';
import '../../../features/home/data/models/specialist_model.dart';
import '../../../features/home/data/models/social_link_model.dart';
import '../../../core/utils/social_helper.dart';
import 'privacy_security_page.dart';
import 'help_support_page.dart';
import 'specialist_offers_page.dart';
import '../../../core/widgets/full_screen_image_viewer.dart';
import '../../../core/utils/image_picker_helper.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String? _fullName;
  String _phone = '—';
  List<String> _additionalPhones = [];
  bool _hasPendingPhoneRequest = false;
  bool _hasRejectedPhoneRequest = false;
  String? _rejectionNote;
  String? _email;
  String? _avatarUrl;
  bool _isSpecialist = false;
  bool _isSalon = false;
  Map<String, dynamic> _userData = {};
  String? _jobTitle;
  int _experienceYears = 0;
  String? _bio;
  String? _workingHours;
  SpecialistModel? _matchedSpecialist;
  String? _salonId;
  List<SocialLinkModel> _socialLinks = [];
  bool _isLoading = true;

  String get _currentLang => LanguageController.instance.currentLanguage.code;
  String _t(String key, {String? fallback}) => AppDictionary.translate(key, _currentLang, fallback: fallback);

  String _tr(String hy, String en, String ru) {
    final lang = _currentLang.toLowerCase();
    if (lang.startsWith('hy')) return hy;
    if (lang.startsWith('ru')) return ru;
    return en;
  }

  String _getLocalizedRejectionNote(String? rawNote) {
    if (rawNote == null || rawNote.trim().isEmpty) return '';
    try {
      final decoded = json.decode(rawNote);
      if (decoded is Map) {
        final lang = _currentLang.toLowerCase();
        String key = 'hy';
        if (lang.startsWith('ru')) {
          key = 'ru';
        } else if (lang.startsWith('en')) {
          key = 'en';
        }
        final note = decoded[key] ?? decoded['hy'] ?? decoded['en'] ?? decoded['ru'];
        if (note != null && note.toString().trim().isNotEmpty) {
          return note.toString().trim();
        }
      }
    } catch (_) {}
    return rawNote.trim();
  }

  String _formatExperience(int years) {
    if (_currentLang == 'hy') return '$years տարի';
    if (_currentLang == 'ru') {
      if (years % 10 == 1 && years % 100 != 11) return '$years год';
      if ([2, 3, 4].contains(years % 10) && ![12, 13, 14].contains(years % 100)) return '$years года';
      return '$years лет';
    }
    return years == 1 ? '1 year' : '$years years';
  }

  String _formatTimeSlot(String text) {
    if (_currentLang == 'ru') {
      return text
          .replaceAll('(Երկ-Ուրբ)', '(Пн-Пт)')
          .replaceAll('(Երկ-Շբթ)', '(Пн-Сб)')
          .replaceAll('(Երկ-Կիր)', '(Пн-Вс)')
          .replaceAll('(Ամեն օր)', '(Каждый день)')
          .replaceAll('Երկ-Ուրբ', 'Пн-Пт')
          .replaceAll('Երկ-Շբթ', 'Пн-Сб')
          .replaceAll('Երկ-Կիր', 'Пн-Вс');
    }
    if (_currentLang == 'en') {
      return text
          .replaceAll('(Երկ-Ուրբ)', '(Mon-Fri)')
          .replaceAll('(Երկ-Շբթ)', '(Mon-Sat)')
          .replaceAll('(Երկ-Կիր)', '(Mon-Sun)')
          .replaceAll('(Ամեն օր)', '(Every day)')
          .replaceAll('Երկ-Ուրբ', 'Mon-Fri')
          .replaceAll('Երկ-Շբթ', 'Mon-Sat')
          .replaceAll('Երկ-Կիր', 'Mon-Sun');
    }
    return text;
  }

  List<String> get _allPhones {
    final list = <String>[if (_phone.isNotEmpty && _phone != '—') _phone];
    for (final p in _additionalPhones) {
      if (p.isNotEmpty && !list.contains(p)) {
        list.add(p);
      }
    }
    return list.isNotEmpty ? list : [_phone];
  }

  @override
  void initState() {
    super.initState();
    LanguageController.instance.addListener(_onLanguageChanged);
    _loadProfileData();
  }

  @override
  void dispose() {
    LanguageController.instance.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadProfileData() async {
    try {
      final userData = await AuthTokenService.getUserData();
      if (userData != null) {
        final name = userData['fullName'] ?? userData['name'] ?? userData['phone'];
        final phone = userData['phone'] ?? '—';
        final email = userData['email'];
        final avatar = userData['avatarUrl'] ?? userData['logoUrl'];
        final role = (userData['role'] ?? '').toString().toLowerCase();

        bool isSalon = role == 'salon' || role == 'organization' || (userData['isSalon'] == true);
        bool isSpec = role == 'specialist' || (userData['isSpecialist'] == true);
        bool isProvider = isSpec || isSalon;
        String? jobTitle;
        int expYears = 0;
        String? bio;
        String? workingHours;
        SpecialistModel? match;
        List<String> addPhones = [];
        bool hasPendingReq = false;
        bool hasRejectedReq = false;
        String? rejNote;

        String? salonId;
        if (isSalon) {
          try {
            final salons = await sl<HomeRemoteDataSource>().getSalons(forceRefresh: true);
            final userPhoneClean = phone.toString().replaceAll(RegExp(r'\D'), '');
            final userEmailClean = (email ?? '').toString().trim().toLowerCase();

            for (final sln in salons) {
              final slnPhoneClean = (sln.phone ?? '').replaceAll(RegExp(r'\D'), '');
              final slnOwnerPhoneClean = (sln.ownerPhoneNumber ?? '').replaceAll(RegExp(r'\D'), '');
              final slnEmailClean = (sln.rawJson['email'] ?? sln.email ?? '').toString().trim().toLowerCase();
              if ((userPhoneClean.isNotEmpty && (slnPhoneClean.contains(userPhoneClean) || slnOwnerPhoneClean.contains(userPhoneClean))) ||
                  (userEmailClean.isNotEmpty && slnEmailClean == userEmailClean)) {
                jobTitle = (sln.category ?? '').isNotEmpty ? sln.category : 'Գեղեցկության սրահ';
                bio = sln.description;
                workingHours = sln.workingHours;
                salonId = sln.id;
                if (addPhones.isEmpty) addPhones = sln.additionalPhones;
                break;
              }
            }
          } catch (_) {}

          salonId ??= (userData['id'] ?? userData['organizationId'] ?? userData['salonId'])?.toString();
          if (salonId != null && salonId.isNotEmpty) {
            _loadSalonSocialLinks(salonId);
          }
        }

        if (isSpec || isSalon) {
          try {
            final specialists = await sl<HomeRemoteDataSource>().getSpecialists(forceRefresh: true);
            final userPhoneClean = phone.toString().replaceAll(RegExp(r'\D'), '');
            final userEmailClean = (email ?? '').toString().trim().toLowerCase();
            final userOrgId = (userData['id'] ?? userData['organizationId'] ?? userData['salonId'])?.toString().toLowerCase();
            final userOrgName = (userData['name'] ?? userData['fullName'] ?? name ?? _fullName)?.toString().trim().toLowerCase();

            for (final sp in specialists) {
              final spPhoneClean = (sp.phone ?? '').replaceAll(RegExp(r'\D'), '');
              final spAddPhonesClean = sp.additionalPhones.map((p) => p.replaceAll(RegExp(r'\D'), '')).toList();
              final spEmailClean = (sp.rawJson['email'] ?? '').toString().trim().toLowerCase();
              final spSalonId = (sp.salonId ?? sp.rawJson['salonId'] ?? sp.rawJson['organizationId'])?.toString().toLowerCase();
              final spSalonName = (sp.salonName ?? sp.rawJson['salonName'])?.toString().trim().toLowerCase();

              if ((userPhoneClean.isNotEmpty && (spPhoneClean.contains(userPhoneClean) || spAddPhonesClean.any((p) => p.contains(userPhoneClean)))) ||
                  (userEmailClean.isNotEmpty && spEmailClean == userEmailClean) ||
                  (isSalon && userOrgId != null && spSalonId != null && spSalonId == userOrgId) ||
                  (isSalon && userOrgName != null && spSalonName != null && spSalonName == userOrgName)) {
                match = sp;
                break;
              }
            }

            if (match != null) {
              jobTitle ??= match.jobTitle;
              if (expYears == 0) expYears = match.experienceYears;
              if (bio == null || bio.isEmpty) bio = match.bio;
              if (workingHours == null || workingHours.isEmpty) workingHours = match.workingHours;
              if (addPhones.isEmpty) addPhones = match.additionalPhones;
              // Load social links
              try {
                final socialRes = await sl<DioClient>().instance.get(
                  '/specialists/${match.id}/social-links',
                );
                if (socialRes.data is List) {
                  final links = (socialRes.data as List)
                      .map((e) => SocialLinkModel.fromJson(Map<String, dynamic>.from(e as Map)))
                      .toList();
                  if (mounted) setState(() => _socialLinks = links);
                }
              } catch (_) {}
            }
          } catch (_) {}
        }

        if (isProvider) {
          try {
            final statusRes = await sl<DioClient>().instance.get(
              '/auth/phone-change-request/status',
              queryParameters: {'phone': phone},
            );
            if (statusRes.data != null) {
              if (statusRes.data['hasPending'] == true) {
                hasPendingReq = true;
              }
              if (statusRes.data['hasRejected'] == true) {
                hasRejectedReq = true;
                rejNote = statusRes.data['rejectionNote']?.toString();
              }
            }
          } catch (_) {}
        }

        if (mounted) {
          setState(() {
            _fullName = name?.toString();
            _phone = phone.toString();
            _additionalPhones = addPhones;
            _hasPendingPhoneRequest = hasPendingReq;
            _hasRejectedPhoneRequest = hasRejectedReq;
            _rejectionNote = rejNote;
            _email = email?.toString();
            _avatarUrl = avatar?.toString();
            _isSpecialist = isProvider;
            _isSalon = isSalon;
            _userData = userData;
            _jobTitle = jobTitle;
            _experienceYears = expYears;
            _bio = bio;
            _workingHours = workingHours;
            _matchedSpecialist = match;
            _salonId = salonId;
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

  Widget _buildAvatar() {
    return GestureDetector(
      onTap: () {
        if (_avatarUrl != null && _avatarUrl!.trim().isNotEmpty) {
          FullScreenImageViewer.show(
            context,
            imageUrl: _avatarUrl!,
            title: _fullName,
          );
        }
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primaryLight,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipOval(
            child: _avatarUrl != null && _avatarUrl!.trim().isNotEmpty
                ? (_avatarUrl!.startsWith('data:image/')
                    ? Image.memory(
                        base64Decode(_avatarUrl!.split(',').last),
                        width: 92,
                        height: 92,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded, size: 50, color: AppColors.primary),
                      )
                    : Image.network(
                        _avatarUrl!,
                        width: 92,
                        height: 92,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded, size: 50, color: AppColors.primary),
                      ))
                : const Icon(Icons.person_rounded, size: 50, color: AppColors.primary),
          ),
        ),
        Positioned(
          bottom: 2,
          right: 2,
          child: GestureDetector(
            onTap: _pickAndUpdateAvatar,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 13),
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);
  }

  Future<void> _pickAndUpdateAvatar() async {
    try {
      final base64Image = await ImagePickerHelper.pickImageAsBase64();
      if (base64Image == null || base64Image.isEmpty) return;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_tr('Նկարը թարմացվում է...', 'Updating photo...', 'Обновление фото...')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      final response = await sl<DioClient>().instance.post(
        '/auth/update-avatar',
        data: {
          'phone': _phone,
          'avatarUrl': base64Image,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final newUrl = response.data['avatarUrl']?.toString() ?? base64Image;
        if (mounted) {
          setState(() {
            _avatarUrl = newUrl;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_tr('Նկարը հաջողությամբ թարմացվեց', 'Photo updated successfully', 'Фото успешно обновлено')),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating photo: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _handleLogout() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => AnimatedBuilder(
        animation: LanguageController.instance,
        builder: (context, _) => Container(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Drag Handle Indicator
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0E0EC),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),

              // Red Icon Badge
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEAEA),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFFFD6D6), width: 1.5),
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: Color(0xFFFF4D4D),
                  size: 30,
                ),
              ),
              const SizedBox(height: 18),

              // Title
              Text(
                _t('logoutTitle'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),

              // Subtitle
              Text(
                _t('logoutConfirmMsg'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF7A7A90),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),

              // Action Buttons Row
              Row(
                children: [
                  // Cancel Button
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFF2F3F8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          _t('cancel'),
                          style: const TextStyle(
                            color: Color(0xFF505068),
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Logout Confirm Button
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          // Get userId before clearing session
                          final userData = await AuthTokenService.getUserData();
                          final userId = userData?['id']?.toString() ?? userData?['userId']?.toString() ?? '';
                          // Clear favorites from local storage
                          await FavoritesService.instance.clearFavorites(userId);
                          await AuthTokenService.clearSession();
                          if (context.mounted) {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (_) => const LoginPage()),
                              (route) => false,
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF4D4D),
                          elevation: 0,
                          shadowColor: const Color(0xFFFF4D4D).withValues(alpha: 0.3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          _t('logout'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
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
  }

  Future<void> _loadSalonSocialLinks(String salonId) async {
    try {
      final res = await sl<DioClient>().instance.get('/salons/$salonId/social-links');
      if (res.data is List) {
        final links = (res.data as List)
            .map((e) => SocialLinkModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (mounted) setState(() => _socialLinks = links);
      }
    } catch (_) {}
  }

  // ─── SOCIAL LINKS MANAGER ─────────────────────────────────────────────────

  void _showSocialLinksManager() {
    if (_matchedSpecialist == null && !_isSalon) return;
    final entityId = _isSalon
        ? (_userData['id'] ?? _userData['organizationId'] ?? _userData['salonId'] ?? '')
        : (_matchedSpecialist?.id ?? '');
    if (entityId.toString().isEmpty) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) => DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (_, scrollController) => Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: const Color(0xFFE0E0EC), borderRadius: BorderRadius.circular(2)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.share_rounded, color: AppColors.primary, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _tr('Սոց. ցանցեր', 'Social Media', 'Соцсети'),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _showAddSocialLinkSheet(entityId.toString(), isSalon: _isSalon, onAdded: (link) {
                            setState(() => _socialLinks.add(link));
                          });
                        },
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(_tr('Ավելացնել', 'Add', 'Добавить')),
                        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _socialLinks.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.share_rounded, size: 48, color: AppColors.primary.withValues(alpha: 0.3)),
                              const SizedBox(height: 12),
                              Text(
                                _tr('Սոց. հղումներ չկան', 'No social links yet', 'Нет ссылок'),
                                style: const TextStyle(color: Color(0xFF8C8CA1), fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          itemCount: _socialLinks.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final link = _socialLinks[i];
                            final color = SocialHelper.getBrandColor(link.platform);
                            return Container(
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.07),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: color.withValues(alpha: 0.2)),
                              ),
                              child: ListTile(
                                leading: Container(
                                  width: 38, height: 38,
                                  decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
                                  child: Icon(SocialHelper.getIconData(link.platform), color: color, size: 20),
                                ),
                                title: Text(
                                  SocialHelper.getDisplayName(link.platform),
                                  style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14),
                                ),
                                subtitle: Text(
                                  link.url,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF8C8CA1)),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                                      color: color,
                                      onPressed: () => launchUrl(Uri.parse(link.url), mode: LaunchMode.externalApplication),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                                      color: Colors.redAccent,
                                      onPressed: () async {
                                        final targetId = _isSalon
                                            ? (_salonId ?? entityId)
                                            : (_matchedSpecialist?.id ?? entityId);
                                        final path = _isSalon
                                            ? '/salons/$targetId/social-links/${link.id}'
                                            : '/specialists/$targetId/social-links/${link.id}';
                                        try {
                                          await sl<DioClient>().instance.delete(path);
                                          setState(() => _socialLinks.removeWhere((l) => l.id == link.id));
                                          setSheet(() {});
                                        } catch (_) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text(_tr('Սխալ. Կրկին փորձեք', 'Error. Try again', 'Ошибка. Попробуйте снова'))),
                                            );
                                          }
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddSocialLinkSheet(String entityId, {bool isSalon = false, required void Function(SocialLinkModel) onAdded}) {
    final urlController = TextEditingController();
    SocialPlatform? detectedPlatform;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(color: const Color(0xFFE0E0EC), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  _tr('Ավելացնել սոց. հղում', 'Add Social Link', 'Добавить ссылку'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 16),
                // Platform row
                if (detectedPlatform != null) ...
                  [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: SocialHelper.getBrandColor(detectedPlatform!).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(SocialHelper.getIconData(detectedPlatform!), color: SocialHelper.getBrandColor(detectedPlatform!), size: 18),
                          const SizedBox(width: 8),
                          Text(
                            SocialHelper.getDisplayName(detectedPlatform!),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: SocialHelper.getBrandColor(detectedPlatform!),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                // Platform chips
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: SocialPlatform.values.map((p) {
                    final selected = detectedPlatform == p;
                    final color = SocialHelper.getBrandColor(p);
                    return GestureDetector(
                      onTap: () => setSheet(() => detectedPlatform = p),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: selected ? color.withValues(alpha: 0.15) : const Color(0xFFF4F4FA),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: selected ? color : Colors.transparent),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(SocialHelper.getIconData(p), color: selected ? color : const Color(0xFF8C8CA1), size: 14),
                            const SizedBox(width: 4),
                            Text(
                              SocialHelper.getDisplayName(p),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                                color: selected ? color : const Color(0xFF8C8CA1),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: urlController,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    hintText: 'https://instagram.com/yourname',
                    labelText: _tr('Հղում', 'URL Link', 'Ссылка'),
                    prefixIcon: const Icon(Icons.link_rounded, color: AppColors.primary),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.primary, width: 2),
                    ),
                  ),
                  onChanged: (val) {
                    final detected = SocialHelper.detectPlatform(val);
                    setSheet(() => detectedPlatform = detected);
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: isSubmitting ? null : () async {
                      final rawUrl = urlController.text.trim();
                      if (rawUrl.isEmpty) return;
                      setSheet(() => isSubmitting = true);
                      try {
                        final platform = detectedPlatform != null ? SocialHelper.platformToString(detectedPlatform!) : null;
                        final targetId = _isSalon
                            ? (_salonId ?? entityId)
                            : (_matchedSpecialist?.id ?? entityId);
                        final path = _isSalon
                            ? '/salons/$targetId/social-links'
                            : '/specialists/$targetId/social-links';
                        final res = await sl<DioClient>().instance.post(
                          path,
                          data: {
                            'url': rawUrl,
                            if (platform != null) 'platform': platform,
                          },
                        );
                        if (res.data != null) {
                          final newLink = SocialLinkModel.fromJson(Map<String, dynamic>.from(res.data as Map));
                          Navigator.pop(ctx);
                          onAdded(newLink);
                        }
                      } catch (e) {
                        setSheet(() => isSubmitting = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(_tr('Սխալ. Ստուգեք հղումը', 'Error. Check the URL', 'Ошибка. Проверьте URL'))),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: isSubmitting
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(
                            _tr('Ավելացնել', 'Add Link', 'Добавить'),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showChangePhoneModal() {
    final primaryPhoneController = TextEditingController(text: _phone != '—' ? _phone : '');
    final List<TextEditingController> addPhoneControllers = _additionalPhones
        .map((p) => TextEditingController(text: p))
        .toList();
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setBottomSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0E0EC),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.phone_android_rounded, color: AppColors.primary, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _tr('Փոխել հեռախոսահամարները', 'Change Phone Numbers', 'Сменить номера телефонов'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _tr('Մուտքագրեք նոր հեռախոսահամարները', 'Enter your new phone numbers', 'Введите новые номера телефонов'),
                              style: const TextStyle(fontSize: 12, color: Color(0xFF7A7A90)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: primaryPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: _tr('Հիմնական հեռախոսահամար *', 'Primary Phone Number *', 'Основной номер телефона *'),
                      prefixIcon: const Icon(Icons.phone_outlined, color: AppColors.primary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (int i = 0; i < addPhoneControllers.length; i++) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: addPhoneControllers[i],
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: _tr('Լրացուցիչ համար ${i + 1}', 'Additional Phone ${i + 1}', 'Дополнительный номер ${i + 1}'),
                              prefixIcon: const Icon(Icons.phone_paused_outlined, color: AppColors.primary),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () {
                            setBottomSheetState(() {
                              addPhoneControllers.removeAt(i);
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  OutlinedButton.icon(
                    onPressed: () {
                      setBottomSheetState(() {
                        addPhoneControllers.add(TextEditingController());
                      });
                    },
                    icon: const Icon(Icons.add_call, size: 18),
                    label: Text(_tr('Ավելացնել հեռախոսահամար', 'Add Phone Number', 'Добавить номер телефона')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              final newPrimary = primaryPhoneController.text.trim();
                              if (newPrimary.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(_tr('Հիմնական հեռախոսահամարը պարտադիր է', 'Primary phone number is required', 'Основной номер телефона обязателен')),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                                return;
                              }

                              setBottomSheetState(() => isSubmitting = true);

                              final addPhonesList = addPhoneControllers
                                  .map((c) => c.text.trim())
                                  .where((t) => t.isNotEmpty)
                                  .toList();

                              try {
                                final response = await sl<DioClient>().instance.post(
                                  '/auth/phone-change-request',
                                  data: {
                                    'currentPhone': _phone,
                                    'newPrimaryPhone': newPrimary,
                                    'newAdditionalPhones': addPhonesList,
                                  },
                                );

                                if (context.mounted) {
                                  Navigator.pop(ctx);
                                  setState(() {
                                    _hasPendingPhoneRequest = true;
                                  });
                                  final msg = response.data?['message'] ??
                                      _tr(
                                        'Ձեր դիմումը գտնվում է նույնականացման և հաստատման փուլում։ Հաստատման ավարտից հետո Ձեր տվյալները կթարմացվեն և կարտացոլվեն համակարգում։',
                                        'Your request is currently undergoing verification and approval. Once approved, your details will be updated in the system.',
                                        'Ваш запрос находится на этапе проверки и утверждения. После утверждения ваши данные будут обновлены в системе.',
                                      );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(msg),
                                      backgroundColor: Colors.green,
                                      duration: const Duration(seconds: 5),
                                    ),
                                  );
                                }
                              } catch (e) {
                                setBottomSheetState(() => isSubmitting = false);
                                String errMsg = e.toString();
                                if (e is DioException && e.response?.data != null && e.response?.data['message'] != null) {
                                  errMsg = e.response?.data['message'];
                                }
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(errMsg),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: isSubmitting
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                          : Text(
                              _tr('ՈՒՂԱՐԿԵԼ ՀԱՅՏԸ', 'SUBMIT REQUEST', 'ОТПРАВИТЬ ЗАПРОС'),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showChangePasswordModal() {
    final currentPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool isSubmitting = false;
    bool showMismatchError = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setBottomSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0E0EC),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.key_rounded, color: AppColors.primary, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _t('changePassword'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _currentLang == 'hy' ? 'Մուտքագրեք նոր գաղտնաբառը' : (_currentLang == 'ru' ? 'Введите новый пароль' : 'Enter your new password'),
                              style: const TextStyle(fontSize: 12, color: Color(0xFF7A7A90)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Current Password
                  TextField(
                    controller: currentPassController,
                    obscureText: obscureCurrent,
                    decoration: InputDecoration(
                      labelText: _currentLang == 'hy' ? 'Ընթացիկ գաղտնաբառ' : (_currentLang == 'ru' ? 'Текущий пароль' : 'Current Password'),
                      prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppColors.primary),
                      suffixIcon: IconButton(
                        icon: Icon(obscureCurrent ? Icons.visibility_off : Icons.visibility, color: const Color(0xFF8C8CA1)),
                        onPressed: () => setBottomSheetState(() => obscureCurrent = !obscureCurrent),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // New Password
                  TextField(
                    controller: newPassController,
                    obscureText: obscureNew,
                    onChanged: (_) => setBottomSheetState(() {
                      if (showMismatchError && newPassController.text == confirmPassController.text) {
                        showMismatchError = false;
                      }
                    }),
                    decoration: InputDecoration(
                      labelText: _currentLang == 'hy' ? 'Նոր գաղտնաբառ (նվազ․ 6 նիշ)' : (_currentLang == 'ru' ? 'Новый пароль (мин. 6 симв.)' : 'New Password (min 6 chars)'),
                      prefixIcon: const Icon(Icons.lock_reset_rounded, color: AppColors.primary),
                      suffixIcon: IconButton(
                        icon: Icon(obscureNew ? Icons.visibility_off : Icons.visibility, color: const Color(0xFF8C8CA1)),
                        onPressed: () => setBottomSheetState(() => obscureNew = !obscureNew),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Confirm Password
                  TextField(
                    controller: confirmPassController,
                    obscureText: obscureConfirm,
                    onChanged: (_) => setBottomSheetState(() {
                      if (showMismatchError && newPassController.text == confirmPassController.text) {
                        showMismatchError = false;
                      }
                    }),
                    decoration: InputDecoration(
                      labelText: _currentLang == 'hy' ? 'Կրկնել նոր գաղտնաբառը' : (_currentLang == 'ru' ? 'Подтвердите новый пароль' : 'Confirm New Password'),
                      prefixIcon: const Icon(Icons.check_circle_outline_rounded, color: AppColors.primary),
                      errorText: showMismatchError
                          ? (_currentLang == 'hy' ? 'Գաղտնաբառերը չեն համընկնում' : (_currentLang == 'ru' ? 'Пароли не совпадают' : 'Passwords do not match'))
                          : null,
                      suffixIcon: IconButton(
                        icon: Icon(obscureConfirm ? Icons.visibility_off : Icons.visibility, color: const Color(0xFF8C8CA1)),
                        onPressed: () => setBottomSheetState(() => obscureConfirm = !obscureConfirm),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              final currentPass = currentPassController.text.trim();
                              final newPass = newPassController.text.trim();
                              final confirmPass = confirmPassController.text.trim();

                              if (newPass.length < 6) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(_tr('Գաղտնաբառը պետք է լինի առնվազն 6 նիշ', 'Password must be at least 6 characters', 'Пароль должен содержать минимум 6 символов')),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                                return;
                              }

                              if (newPass != confirmPass) {
                                setBottomSheetState(() => showMismatchError = true);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(_tr('Գաղտնաբառերը չեն համընկնում', 'Passwords do not match', 'Пароли не совпадают')),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                                return;
                              }

                              setBottomSheetState(() {
                                showMismatchError = false;
                                isSubmitting = true;
                              });

                              try {
                                final userData = await AuthTokenService.getUserData();
                                final phone = userData?['phone'] ?? _phone;

                                await sl<DioClient>().instance.post(
                                  '/auth/change-password',
                                  data: {
                                    'phone': phone,
                                    'currentPassword': currentPass,
                                    'newPassword': newPass,
                                  },
                                );

                                if (context.mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(_tr('Գաղտնաբառը հաջողությամբ փոխվեց', 'Password changed successfully', 'Пароль успешно изменен')),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                }
                              } catch (e) {
                                setBottomSheetState(() => isSubmitting = false);
                                String errMsg = e.toString();
                                if (e is DioException && e.response?.data != null && e.response?.data['message'] != null) {
                                  errMsg = e.response?.data['message'];
                                }
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(errMsg),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: isSubmitting
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                          : Text(
                              _currentLang == 'hy' ? 'ՊԱՀՊԱՆԵԼ' : (_currentLang == 'ru' ? 'СОХРАНИТЬ' : 'SAVE'),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 22),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Color(0xFF9898AB),
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  void _showBlockedAccountsModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return FutureBuilder<List<String>>(
              future: BlockAccountService.getBlockedPhones(),
              builder: (context, snapshot) {
                final blockedPhones = snapshot.data ?? [];
                final isLoading = snapshot.connectionState == ConnectionState.waiting;

                return Container(
                  height: MediaQuery.of(context).size.height * 0.7,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.block_rounded, color: Color(0xFFEF4444), size: 24),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _tr('Բլոկավորված Հաշիվներ', 'Blocked Accounts', 'Заблокированные аккаунты'),
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                  ),
                                  Text(
                                    _tr('Արգելաբացեք ադմինիստրատորի իրավունքով', 'Unblock accounts as admin', 'Разблокируйте аккаунты от имени админа'),
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),

                      Expanded(
                        child: isLoading
                            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                            : blockedPhones.isEmpty
                                ? Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(20),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFF1F5F9),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.check_circle_outline_rounded, size: 48, color: Color(0xFF10B981)),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          _tr('Արգելափակված հաշիվներ չկան', 'No Blocked Accounts', 'Нет заблокированных аккаунтов'),
                                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          _tr('Բոլոր օգտատերերն ունեն ակտիվ մուտք', 'All users have active access', 'Все пользователи имеют активный доступ'),
                                          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                                        ),
                                      ],
                                    ),
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.all(16),
                                    itemCount: blockedPhones.length,
                                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      final phone = blockedPhones[index];
                                      return Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF8FAFC),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(color: const Color(0xFFE2E8F0)),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFEF2F2),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: const Icon(Icons.phone_locked_rounded, color: Color(0xFFEF4444), size: 22),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    phone,
                                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    _tr('Բլոկավորված (5 սխալ փորձ)', 'Blocked (5 failed attempts)', 'Заблокирован (5 ошибок)'),
                                                    style: const TextStyle(fontSize: 12, color: Color(0xFFEF4444), fontWeight: FontWeight.w500),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            ElevatedButton.icon(
                                              onPressed: () async {
                                                await BlockAccountService.unblockPhone(phone);
                                                setModalState(() {});
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(
                                                      content: Text(_tr(
                                                        '$phone հեռախոսահամարը հաջողությամբ արգելաբացվեց',
                                                        '$phone successfully unblocked',
                                                        'Номер $phone успешно разблокирован',
                                                      )),
                                                      backgroundColor: const Color(0xFF10B981),
                                                    ),
                                                  );
                                                }
                                              },
                                              icon: const Icon(Icons.lock_open_rounded, size: 16, color: Colors.white),
                                              label: Text(_tr('Արգելաբացել', 'Unblock', 'Разблокировать')),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(0xFF10B981),
                                                foregroundColor: Colors.white,
                                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                                elevation: 0,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconBgColor,
    Color? iconColor,
    Color? textColor,
    Color? chevronColor,
  }) {
    const defaultBg = AppColors.primaryLight;
    const defaultIcon = AppColors.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBgColor ?? defaultBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: iconColor ?? defaultIcon),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: textColor ?? AppColors.textPrimary,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: chevronColor ?? const Color(0xFFC4C4D4),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayName = (_fullName != null && _fullName!.trim().isNotEmpty)
        ? _fullName!
        : _t('defaultUserName');

    return Container(
      color: const Color(0xFFF7F8FC),
      child: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // USER PROFILE CARD
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFF0EFF5)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildAvatar(),
                        const SizedBox(height: 16),
                        Text(
                          displayName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (_jobTitle != null && _jobTitle!.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            _jobTitle!,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ] else if (_isSalon) ...[
                          const SizedBox(height: 4),
                          const Text(
                            'Գեղեցկության Սրահ',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final p in _allPhones)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF4F4F9),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.phone_outlined, size: 14, color: AppColors.primary),
                                    const SizedBox(width: 6),
                                    Text(
                                      p,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF6E6E85),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (_email != null && _email!.trim().isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF4F4F9),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.email_outlined, size: 14, color: AppColors.primary),
                                    const SizedBox(width: 6),
                                    Text(
                                      _email!,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF6E6E85),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        if (_isSpecialist || _isSalon) ...[
                          const SizedBox(height: 20),
                          const Divider(height: 1, color: Color(0xFFF0EFF5)),
                          const SizedBox(height: 20),

                          if (_experienceYears > 0)
                            Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8F7FF),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(Icons.workspace_premium_rounded, color: AppColors.primary, size: 20),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _t('experienceLabel'),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF8C8CA1),
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _formatExperience(_experienceYears),
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          if (_workingHours != null && _workingHours!.trim().isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8F7FF),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(Icons.access_time_filled_rounded, color: AppColors.primary, size: 20),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _t('workingHoursAndSalons'),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF8C8CA1),
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        ..._workingHours!
                                            .split('|')
                                            .map((e) => e.trim())
                                            .where((e) => e.isNotEmpty)
                                            .map((entry) {
                                          final parts = entry.split(':');
                                          String salonName = entry;
                                          String? timeSlot;
                                          
                                          bool isTimeOnly = RegExp(r'^\d{1,2}$').hasMatch(parts[0].trim());
                                          
                                          if (parts.length >= 2 && !entry.startsWith('http') && !isTimeOnly) {
                                            salonName = parts[0].trim();
                                            timeSlot = parts.sublist(1).join(':').trim();
                                          } else {
                                            salonName = '';
                                            timeSlot = entry;
                                          }

                                          return Padding(
                                            padding: const EdgeInsets.only(bottom: 8.0),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                if (salonName.isNotEmpty)
                                                  Text(
                                                    salonName,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.bold,
                                                      color: AppColors.textPrimary,
                                                    ),
                                                  ),
                                                if (timeSlot.isNotEmpty) ...[
                                                  if (salonName.isNotEmpty) const SizedBox(height: 2),
                                                  Text(
                                                    _formatTimeSlot(timeSlot),
                                                    style: TextStyle(
                                                      fontSize: salonName.isNotEmpty ? 12 : 13,
                                                      fontWeight: salonName.isNotEmpty ? FontWeight.w600 : FontWeight.bold,
                                                      color: salonName.isNotEmpty ? const Color(0xFF6E6E85) : AppColors.textPrimary,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          );
                                        }),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          if (_bio != null && _bio!.trim().isNotEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8F7FF),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.notes_rounded, size: 16, color: AppColors.primary),
                                      const SizedBox(width: 6),
                                      Text(
                                        _t('description').toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF8C8CA1),
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _bio!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textPrimary,
                                      height: 1.45,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // ── SOCIAL LINKS SECTION ──
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8F7FF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(Icons.share_rounded, color: AppColors.primary, size: 18),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _tr('Սոց. ցանցեր', 'Social Media', 'Соцсети').toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF8C8CA1),
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: _showSocialLinksManager,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.edit_rounded, color: AppColors.primary, size: 13),
                                            const SizedBox(width: 4),
                                            Text(
                                              _tr('Խմբ.', 'Edit', 'Ред.'),
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (_socialLinks.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: _socialLinks.map((link) {
                                      final color = SocialHelper.getBrandColor(link.platform);
                                      return GestureDetector(
                                        onTap: () => launchUrl(Uri.parse(link.url), mode: LaunchMode.externalApplication),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                          decoration: BoxDecoration(
                                            color: color.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(color: color.withValues(alpha: 0.3)),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(SocialHelper.getIconData(link.platform), color: color, size: 16),
                                              const SizedBox(width: 6),
                                              Text(
                                                SocialHelper.getDisplayName(link.platform),
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: color,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ] else ...[
                                  const SizedBox(height: 10),
                                  GestureDetector(
                                    onTap: _showSocialLinksManager,
                                    child: Row(
                                      children: [
                                        Icon(Icons.add_circle_outline_rounded, color: AppColors.primary.withValues(alpha: 0.5), size: 16),
                                        const SizedBox(width: 6),
                                        Text(
                                          _tr('Ավելացնել սոց. հղում', 'Add social link', 'Добавить ссылку'),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.primary.withValues(alpha: 0.6),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                        ],
                      ],
                    ),
                  ),

                  if (_hasPendingPhoneRequest)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7E6),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFFD591)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.hourglass_top_rounded, color: Color(0xFFFA8C16), size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _tr(
                                'Ձեր դիմումը գտնվում է նույնականացման և հաստատման փուլում։ Հաստատման ավարտից հետո Ձեր տվյալները կթարմացվեն և կարտացոլվեն համակարգում։',
                                'Your request is currently undergoing verification and approval. Once approved, your details will be updated in the system.',
                                'Ваш запрос находится на этапе проверки и утверждения. После утверждения ваши данные будут обновлены в системе.',
                              ),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF873800), height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (_hasRejectedPhoneRequest && !_hasPendingPhoneRequest)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF2F0),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFFCCC7)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, color: Color(0xFFFF4D4F), size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _tr(
                                    'Ձեր հեռախոսահամարի փոփոխման հայտը մերժվել է:',
                                    'Your phone number change request was rejected.',
                                    'Ваш запрос на изменение номера телефона был отклонен:',
                                  ),
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFFCF1322)),
                                ),
                                if (_rejectionNote != null && _rejectionNote!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_tr('Պատճառ՝', 'Reason:', 'Причина:')} ${_getLocalizedRejectionNote(_rejectionNote)}',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF5C0011)),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  // SECTION 1: SECURITY AND HELP
                  _buildSectionHeader(_t('securityAndHelp')),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFF0EFF5)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        if (_isSpecialist || _isSalon) ...[
                          _buildMenuItem(
                            icon: Icons.local_offer_rounded,
                            title: _t('myOffers'),
                            onTap: () {
                              final salonId = _isSalon
                                  ? (_userData['id'] ?? _userData['organizationId'] ?? _userData['salonId'])
                                  : _matchedSpecialist?.salonId;
                              final specData = {
                                'id': _isSalon ? null : _matchedSpecialist?.id,
                                'name': _fullName ?? (_isSalon ? (_userData['name'] ?? 'Սրահ') : (_matchedSpecialist?.name ?? 'Մասնագետ')),
                                'salonId': salonId,
                                'organizationId': salonId,
                                'salonName': _isSalon ? (_fullName ?? _userData['name']) : _matchedSpecialist?.salonName,
                              };
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => SpecialistOffersPage(specialistData: specData)),
                              );
                            },
                          ),
                          const Divider(height: 1, thickness: 1, color: Color(0xFFF4F4F8), indent: 68),
                          _buildMenuItem(
                            icon: Icons.phone_android_rounded,
                            title: _t('changePhoneNumber'),
                            onTap: _showChangePhoneModal,
                          ),
                          const Divider(height: 1, thickness: 1, color: Color(0xFFF4F4F8), indent: 68),
                        ],
                        _buildMenuItem(
                          icon: Icons.key_rounded,
                          title: _t('changePassword'),
                          onTap: _showChangePasswordModal,
                        ),
                        const Divider(height: 1, thickness: 1, color: Color(0xFFF4F4F8), indent: 68),
                        _buildMenuItem(
                          icon: Icons.block_rounded,
                          title: _tr('Բլոկավորված Հաշիվներ', 'Blocked Accounts', 'Заблокированные аккаунты'),
                          onTap: _showBlockedAccountsModal,
                        ),
                        const Divider(height: 1, thickness: 1, color: Color(0xFFF4F4F8), indent: 68),
                        _buildMenuItem(
                          icon: Icons.lock_outline_rounded,
                          title: _t('privacyAndSecurity'),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const PrivacySecurityPage()),
                            );
                          },
                        ),
                        const Divider(height: 1, thickness: 1, color: Color(0xFFF4F4F8), indent: 68),
                        _buildMenuItem(
                          icon: Icons.help_outline_rounded,
                          title: _t('help'),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const HelpSupportPage()),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  // SECTION 2: SETTINGS
                  _buildSectionHeader(_t('settings')),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFF0EFF5)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildMenuItem(
                          icon: Icons.logout_rounded,
                          title: _t('logout'),
                          iconBgColor: const Color(0xFFFFEAEA),
                          iconColor: const Color(0xFFFF4D4D),
                          textColor: const Color(0xFFFF4D4D),
                          chevronColor: const Color(0xFFFF4D4D),
                          onTap: _handleLogout,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
