import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/services/auth_token_service.dart';
import '../../../core/services/favorites_service.dart';
import '../../../core/theme/app_colors.dart';
import '../login/login_page.dart';
import '../../../core/di/injection_container.dart';
import '../../../features/home/data/datasources/home_remote_datasource.dart';
import '../../../features/home/data/models/specialist_model.dart';
import 'privacy_security_page.dart';
import 'help_support_page.dart';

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
  String? _email;
  String? _avatarUrl;
  bool _isSpecialist = false;
  String? _jobTitle;
  int _experienceYears = 0;
  String? _bio;
  String? _workingHours;
  bool _isLoading = true;

  String get _currentLang => LanguageController.instance.currentLanguage.code;
  String _t(String key) => AppDictionary.translate(key, _currentLang);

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

        bool isSpec = role == 'specialist';
        String? jobTitle;
        int expYears = 0;
        String? bio;
        String? workingHours;
        List<String> addPhones = [];
        bool hasPendingReq = false;

        if (isSpec) {
          try {
            final specialists = await sl<HomeRemoteDataSource>().getSpecialists(forceRefresh: true);
            final userPhoneClean = phone.toString().replaceAll(RegExp(r'\D'), '');
            final userEmailClean = (email ?? '').toString().trim().toLowerCase();

            SpecialistModel? match;
            for (final sp in specialists) {
              final spPhoneClean = (sp.phone ?? '').replaceAll(RegExp(r'\D'), '');
              final spEmailClean = (sp.rawJson['email'] ?? '').toString().trim().toLowerCase();
              if ((userPhoneClean.isNotEmpty && spPhoneClean.contains(userPhoneClean)) ||
                  (userEmailClean.isNotEmpty && spEmailClean == userEmailClean)) {
                match = sp;
                break;
              }
            }

            if (match != null) {
              jobTitle = match.jobTitle;
              expYears = match.experienceYears;
              bio = match.bio;
              workingHours = match.workingHours;
              addPhones = match.additionalPhones;
            }

            try {
              final statusRes = await sl<DioClient>().instance.get(
                '/auth/phone-change-request/status',
                queryParameters: {'phone': phone},
              );
              if (statusRes.data != null && statusRes.data['hasPending'] == true) {
                hasPendingReq = true;
              }
            } catch (_) {}
          } catch (_) {}
        }

        if (mounted) {
          setState(() {
            _fullName = name?.toString();
            _phone = phone.toString();
            _additionalPhones = addPhones;
            _hasPendingPhoneRequest = hasPendingReq;
            _email = email?.toString();
            _avatarUrl = avatar?.toString();
            _isSpecialist = isSpec;
            _jobTitle = jobTitle;
            _experienceYears = expYears;
            _bio = bio;
            _workingHours = workingHours;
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
    return Stack(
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
      ],
    );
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
                          if (mounted) {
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
                              _currentLang == 'hy' ? 'Փոխել հեռախոսահամարները' : 'Change Phone Numbers',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _currentLang == 'hy' ? 'Մուտքագրեք նոր հեռախոսահամարները' : 'Enter your new phone numbers',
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
                      labelText: _currentLang == 'hy' ? 'Հիմնական հեռախոսահամար *' : 'Primary Phone Number *',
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
                              labelText: _currentLang == 'hy' ? 'Լրացուցիչ համար ${i + 1}' : 'Additional Phone ${i + 1}',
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
                    label: Text(_currentLang == 'hy' ? 'Ավելացնել հեռախոսահամար' : 'Add Phone Number'),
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
                                    content: Text(_currentLang == 'hy' ? 'Հիմնական հեռախոսահամարը պարտադիր է' : 'Primary phone number is required'),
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

                                if (mounted) {
                                  Navigator.pop(ctx);
                                  setState(() {
                                    _hasPendingPhoneRequest = true;
                                  });
                                  final msg = response.data?['message'] ??
                                      (_currentLang == 'hy'
                                          ? 'Ձեր փոփոխությունը ուղարկվել է ադմինիստրատորին և սպասվում է հաստատման, երբ որ հաստատվի, այն ժամանակ էլ տվյալները կփոխվեն ու ցուցադրվեն:'
                                          : 'Your request has been sent to admin and is awaiting approval.');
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
                                if (mounted) {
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
                              _currentLang == 'hy' ? 'ՈՒՂԱՐԿԵԼ ՀԱՅՏԸ' : 'SUBMIT REQUEST',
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
                                    content: Text(_currentLang == 'hy' ? 'Գաղտնաբառը պետք է լինի առնվազն 6 նիշ' : 'Password must be at least 6 characters'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                                return;
                              }

                              if (newPass != confirmPass) {
                                setBottomSheetState(() => showMismatchError = true);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(_currentLang == 'hy' ? 'Գաղտնաբառերը չեն համընկնում' : 'Passwords do not match'),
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

                                if (mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(_currentLang == 'hy' ? 'Գաղտնաբառը հաջողությամբ փոխվեց' : 'Password changed successfully'),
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
                                if (mounted) {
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

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconBgColor,
    Color? iconColor,
    Color? textColor,
    Color? chevronColor,
  }) {
    final defaultBg = AppColors.primaryLight;
    final defaultIcon = AppColors.primary;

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

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // PAGE TITLE
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Text(
                      _t('profile'),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),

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
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF4F4F9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.phone_outlined, size: 14, color: AppColors.primary),
                                  const SizedBox(width: 6),
                                  Text(
                                    _allPhones.join(', '),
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
                        if (_isSpecialist) ...[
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
                                          '$_experienceYears ${_t('years')}',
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
                                          if (parts.length >= 2 && !entry.startsWith('http')) {
                                            salonName = parts[0].trim();
                                            timeSlot = parts.sublist(1).join(':').trim();
                                          }

                                          return Padding(
                                            padding: const EdgeInsets.only(bottom: 8.0),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  salonName,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors.textPrimary,
                                                  ),
                                                ),
                                                if (timeSlot != null && timeSlot.isNotEmpty) ...[
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    timeSlot,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w600,
                                                      color: Color(0xFF6E6E85),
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
                                      Icon(Icons.notes_rounded, size: 16, color: AppColors.primary),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'ՆԿԱՐԱԳՐՈՒԹՅՈՒՆ',
                                        style: TextStyle(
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
                              _currentLang == 'hy'
                                  ? 'Ձեր փոփոխությունը ուղարկվել է ադմինիստրատորին և սպասվում է հաստատման, երբ որ հաստատվի, այն ժամանակ էլ տվյալները կփոխվեն ու ցուցադրվեն:'
                                  : 'Your request has been sent to admin and is awaiting approval.',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF873800), height: 1.3),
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
                        if (_isSpecialist) ...[
                          _buildMenuItem(
                            icon: Icons.phone_android_rounded,
                            title: _currentLang == 'hy' ? 'Փոխել հեռախոսահամարը' : 'Change Phone Number',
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
