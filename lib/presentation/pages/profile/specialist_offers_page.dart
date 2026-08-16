import 'package:flutter/material.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/services/translation_service.dart';
import '../../../core/services/auth_token_service.dart';

// ─────────────── Design Tokens ───────────────
const _kRadius = 20.0;
const _kCardRadius = 22.0;
const _kGradientStart = Color(0xFF7557FF);
const _kGradientEnd = Color(0xFFB57BFF);
const _kSurface = Colors.white;
const _kPageBg = Color(0xFFF3F2FA);
const _kDivider = Color(0xFFF0EFF5);

// ─────────────── Helper Widgets ───────────────
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Container(width: 4, height: 16, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.primary, letterSpacing: 0.2)),
        ]),
      );
}

InputDecoration _fieldDecoration(String label, {IconData? icon, Widget? suffix}) => InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
      prefixIcon: icon != null ? Icon(icon, size: 18, color: AppColors.primary.withValues(alpha: 0.7)) : null,
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF8F7FE),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8E6F4), width: 1)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
    );

// ─────────────── Main Page ───────────────
class SpecialistOffersPage extends StatefulWidget {
  final Map<String, dynamic>? specialistData;

  const SpecialistOffersPage({super.key, this.specialistData});

  @override
  State<SpecialistOffersPage> createState() => _SpecialistOffersPageState();
}

class _SpecialistOffersPageState extends State<SpecialistOffersPage> with SingleTickerProviderStateMixin {
  List<dynamic> _offers = [];
  List<dynamic> _salonSpecialists = [];
  bool _isLoading = true;
  String? _mySalonId;
  String? _mySalonName;
  late AnimationController _fabAnim;

  String get _currentLang => LanguageController.instance.currentLanguage.code;
  String _t(String key) => AppDictionary.translate(key, _currentLang);

  String _tr(String hy, String en, String ru) {
    final lang = _currentLang.toLowerCase();
    if (lang.startsWith('hy')) return hy;
    if (lang.startsWith('ru')) return ru;
    return en;
  }

  @override
  void initState() {
    super.initState();
    _fabAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..forward();
    _fetchOffers();
  }

  @override
  void dispose() {
    _fabAnim.dispose();
    super.dispose();
  }

  Future<void> _fetchSalonSpecialists(String salonId) async {
    try {
      final response = await sl<DioClient>().get('/specialists', queryParameters: {'salonId': salonId, 'activeOnly': false});
      if (response.statusCode == 200 && response.data is List) {
        if (mounted) setState(() => _salonSpecialists = response.data);
      }
    } catch (_) {}
  }

  Future<void> _fetchOffers() async {
    setState(() => _isLoading = true);
    try {
      final specId = widget.specialistData?['id'] ?? widget.specialistData?['Id'];
      var salonId = widget.specialistData?['salonId'] ?? widget.specialistData?['organizationId'] ?? widget.specialistData?['SalonId'];
      String? salonName = widget.specialistData?['salonName'] ?? widget.specialistData?['name'];

      final userData = await AuthTokenService.getUserData();
      if (userData != null) {
        salonId ??= userData['salonId'] ?? userData['organizationId'] ?? userData['id'] ?? userData['Id'];
        salonName ??= userData['name'] ?? userData['fullName'] ?? userData['organizationName'];
      }

      _mySalonId = salonId?.toString();
      _mySalonName = salonName?.toString();

      final Map<String, dynamic> queryParams = {'activeOnly': false};
      if (salonId != null && salonId.toString().isNotEmpty) {
        queryParams['salonId'] = salonId.toString();
        _fetchSalonSpecialists(salonId.toString());
      }
      if (salonName != null && salonName.toString().isNotEmpty) {
        queryParams['salonName'] = salonName.toString();
      }
      if (specId != null && specId.toString().isNotEmpty) {
        queryParams['specialistId'] = specId.toString();
      }

      final response = await sl<DioClient>().get('/offers', queryParameters: queryParams);
      if (response.statusCode == 200 && response.data is List) {
        if (mounted) {
          setState(() {
            _offers = List.from(response.data);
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

  Future<void> _toggleOfferActive(dynamic offer) async {
    final offerId = offer['id'] ?? offer['Id'];
    final currentStatus = offer['isActive'] == true;
    setState(() {
      offer['isActive'] = !currentStatus;
    });
    try {
      await sl<DioClient>().post('/offers/$offerId/toggle', data: {'isBlocked': currentStatus});
      _fetchOffers();
    } catch (e) {
      setState(() {
        offer['isActive'] = currentStatus;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        );
      }
    }
  }

  Future<void> _deleteOffer(dynamic offer) async {
    final offerId = offer['id'] ?? offer['Id'];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              _tr('Վստա՞հ եք, որ ցանկանում եք ջնջել այս զեղչը:', 'Are you sure you want to delete this offer?', 'Вы уверены, что хотите удалить эту скидку?'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(_tr('Չեղարկել', 'Cancel', 'Отмена'), style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(_tr('Ջնջել', 'Delete', 'Удалить'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );

    if (confirmed == true) {
      try {
        await sl<DioClient>().delete('/offers/$offerId');
        _fetchOffers();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          );
        }
      }
    }
  }

  void _showAddEditOfferModal([dynamic offer]) {
    final isEditing = offer != null;

    final titleHyController = TextEditingController(text: offer?['titleHy'] ?? offer?['title'] ?? '');
    final titleEnController = TextEditingController(text: offer?['titleEn'] ?? '');
    final titleRuController = TextEditingController(text: offer?['titleRu'] ?? '');
    final subtitleHyController = TextEditingController(text: offer?['subtitleHy'] ?? offer?['subtitle'] ?? '');
    final subtitleEnController = TextEditingController(text: offer?['subtitleEn'] ?? '');
    final subtitleRuController = TextEditingController(text: offer?['subtitleRu'] ?? '');
    final discountController = TextEditingController(text: offer != null && offer['discountPercent'] != null ? '${offer['discountPercent']}' : '10');
    final badgeHyController = TextEditingController(text: offer?['badgeTextHy'] ?? offer?['badgeText'] ?? '');
    final validUntilController = TextEditingController(text: offer?['validUntil'] ?? '');

    String? selectedSalonId = offer?['salonId'] ?? widget.specialistData?['salonId'] ?? _mySalonId;
    String? selectedSalonName = offer?['salonName'] ?? widget.specialistData?['salonName'] ?? _mySalonName;
    String? selectedSpecialistId = offer?['specialistId'];
    String? selectedSpecialistName = offer?['specialistName'];
    bool isTranslating = false;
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
                      width: 40, height: 4,
                      decoration: BoxDecoration(color: const Color(0xFFE0DFF0), borderRadius: BorderRadius.circular(4)),
                    ),
                  ),

                  // Modal Header
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(gradient: const LinearGradient(colors: [_kGradientStart, _kGradientEnd]), borderRadius: BorderRadius.circular(14)),
                      child: Icon(isEditing ? Icons.edit_rounded : Icons.local_offer_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        isEditing ? _t('editOffer') : _t('addOffer'),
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
                  ]),
                  const SizedBox(height: 24),

                  // ── Section 1: Title (trilingual) ──
                  Row(children: [
                    _SectionLabel(_tr('1. Վերնագիր (Եռալեզու)', '1. Title (Trilingual)', '1. Заголовок (3 языка)')),
                    const Spacer(),
                    // Auto-translate chip
                    GestureDetector(
                      onTap: isTranslating ? null : () async {
                        setModalState(() => isTranslating = true);
                        try {
                          final hyTitle = titleHyController.text.trim();
                          if (hyTitle.isNotEmpty) {
                            titleEnController.text = await TranslationService.translate(hyTitle, targetLang: 'en', sourceLang: 'hy');
                            titleRuController.text = await TranslationService.translate(hyTitle, targetLang: 'ru', sourceLang: 'hy');
                          }
                          final hySub = subtitleHyController.text.trim();
                          if (hySub.isNotEmpty) {
                            subtitleEnController.text = await TranslationService.translate(hySub, targetLang: 'en', sourceLang: 'hy');
                            subtitleRuController.text = await TranslationService.translate(hySub, targetLang: 'ru', sourceLang: 'hy');
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(_tr('✨ Թարգմանությունը կատարվեց', '✨ Translation done', '✨ Перевод выполнен')),
                              backgroundColor: AppColors.success,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ));
                          }
                        } catch (_) {
                        } finally {
                          setModalState(() => isTranslating = false);
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: isTranslating ? null : const LinearGradient(colors: [Color(0xFFEDE8FF), Color(0xFFF5F0FF)]),
                          color: isTranslating ? const Color(0xFFF3F0FF) : null,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          isTranslating
                              ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                              : const Icon(Icons.auto_awesome_rounded, size: 13, color: AppColors.primary),
                          const SizedBox(width: 5),
                          Text(_tr('⚡ Ավտո-Թարգմանել', '⚡ Auto-Translate', '⚡ Перевод'),
                              style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.bold)),
                        ]),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 8),

                  // Language tabs: 🇦🇲 HY | 🇬🇧 EN | 🇷🇺 RU
                  _buildLanguageFields(
                    controllers: [titleHyController, titleEnController, titleRuController],
                    labels: ['Հայ.', 'Eng.', 'Рус.'],
                    hint: ['Վերնագիր *', 'Title *', 'Заголовок *'],
                  ),
                  const SizedBox(height: 20),

                  // ── Section 2: Subtitle ──
                  _SectionLabel(_tr('2. Ենթավերնագիր / Նկարագրություն', '2. Subtitle / Description', '2. Описание')),
                  _buildLanguageFields(
                    controllers: [subtitleHyController, subtitleEnController, subtitleRuController],
                    labels: ['Հայ.', 'Eng.', 'Рус.'],
                    hint: ['Ենթավերնագիր', 'Subtitle', 'Подзаголовок'],
                    isOptional: true,
                  ),
                  const SizedBox(height: 20),

                  // ── Section 3: Discount & Validity ──
                  _SectionLabel(_tr('3. Զեղչ և Ժամկետ', '3. Discount & Validity', '3. Скидка и Срок')),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: discountController,
                        keyboardType: TextInputType.number,
                        decoration: _fieldDecoration(_tr('Զեղչ (%)', 'Discount (%)', 'Скидка (%)'), icon: Icons.percent_rounded),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: validUntilController,
                        decoration: _fieldDecoration(_tr('Ժամկետ (31/12)', 'Valid Until (31/12)', 'Срок (31/12)'), icon: Icons.event_rounded),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 20),

                  // ── Section 4: Salon ──
                  _SectionLabel(_tr('4. Սրահ', '4. Salon', '4. Салон')),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: _kPageBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.storefront_rounded, color: AppColors.primary, size: 20),
                        const SizedBox(width: 12),
                        Text(
                          selectedSalonName ?? _mySalonName ?? _tr('Իմ սրահը', 'My Salon', 'Мой салон'),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Section 5: Specialist Selection (Optional) ──
                  _SectionLabel(_tr('5. Թիրախային Մասնագետ (Լրացուցիչ)', '5. Target Specialist (Optional)', '5. Специалист (Опционально)')),
                  Builder(builder: (context) {
                    final effectiveSpecId = (selectedSpecialistId != null && _salonSpecialists.any((sp) => (sp['id'] ?? sp['Id'])?.toString() == selectedSpecialistId)) ? selectedSpecialistId : null;
                    return DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: effectiveSpecId,
                      decoration: _fieldDecoration(
                        _tr('Ընտրել Մասնագետ', 'Select Specialist', 'Выбрать Специалиста'),
                        icon: Icons.person_outline_rounded,
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(_tr('— Ամբողջ Սրահի Համար —', '— For Entire Salon —', '— Для всего салона —'), overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textSecondary)),
                        ),
                        ..._salonSpecialists.map((sp) {
                          final id = (sp['id'] ?? sp['Id'])?.toString();
                          final name = sp['name'] ?? sp['Name'] ?? '—';
                          return DropdownMenuItem<String?>(value: id, child: Text(name, overflow: TextOverflow.ellipsis));
                        }),
                      ],
                      onChanged: (val) {
                        Future.microtask(() {
                          setModalState(() {
                            selectedSpecialistId = val;
                            final found = _salonSpecialists.where((sp) => (sp['id'] ?? sp['Id'])?.toString() == val).toList();
                            selectedSpecialistName = (val != null && found.isNotEmpty) ? (found.first['name'] ?? found.first['Name']) : null;
                          });
                        });
                      },
                    );
                  }),
                  const SizedBox(height: 28),

                  // ── Submit Button ──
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
                        onPressed: isSubmitting ? null : () => _submitOffer(
                          ctx: ctx,
                          setModalState: setModalState,
                          isEditing: isEditing,
                          offer: offer,
                          titleHyController: titleHyController,
                          titleEnController: titleEnController,
                          titleRuController: titleRuController,
                          subtitleHyController: subtitleHyController,
                          subtitleEnController: subtitleEnController,
                          subtitleRuController: subtitleRuController,
                          discountController: discountController,
                          badgeHyController: badgeHyController,
                          validUntilController: validUntilController,
                          selectedSalonId: selectedSalonId,
                          selectedSalonName: selectedSalonName,
                          selectedSpecialistId: selectedSpecialistId,
                          selectedSpecialistName: selectedSpecialistName,
                          isSubmittingSetter: (v) => setModalState(() => isSubmitting = v),
                        ),
                        child: isSubmitting
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 20),
                                const SizedBox(width: 8),
                                Text(_t('save'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.3)),
                              ]),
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

  Widget _buildLanguageFields({
    required List<TextEditingController> controllers,
    required List<String> labels,
    required List<String> hint,
    bool isOptional = false,
  }) {
    return Column(
      children: List.generate(3, (i) => Padding(
        padding: EdgeInsets.only(bottom: i < 2 ? 8 : 0),
        child: TextField(
          controller: controllers[i],
          decoration: _fieldDecoration(
            isOptional ? hint[i] : hint[i],
            icon: Icons.language_rounded,
          ).copyWith(
            prefixIcon: Container(
              width: 46,
              alignment: Alignment.center,
              child: Text(labels[i], style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary.withValues(alpha: 0.8))),
            ),
          ),
        ),
      )),
    );
  }

  Future<void> _submitOffer({
    required BuildContext ctx,
    required StateSetter setModalState,
    required bool isEditing,
    required dynamic offer,
    required TextEditingController titleHyController,
    required TextEditingController titleEnController,
    required TextEditingController titleRuController,
    required TextEditingController subtitleHyController,
    required TextEditingController subtitleEnController,
    required TextEditingController subtitleRuController,
    required TextEditingController discountController,
    required TextEditingController badgeHyController,
    required TextEditingController validUntilController,
    required String? selectedSalonId,
    required String? selectedSalonName,
    String? selectedSpecialistId,
    String? selectedSpecialistName,
    required void Function(bool) isSubmittingSetter,
  }) async {
    final titleHy = titleHyController.text.trim();
    if (titleHy.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_tr('Վերնագիրը (Հայ.) պարտադիր է', 'Title (Armenian) is required', 'Заголовок (Армянский) обязателен')),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.warning,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      return;
    }
    isSubmittingSetter(true);

    String titleEn = titleEnController.text.trim();
    if (titleEn.isEmpty) titleEn = await TranslationService.translate(titleHy, targetLang: 'en', sourceLang: 'hy');
    String titleRu = titleRuController.text.trim();
    if (titleRu.isEmpty) titleRu = await TranslationService.translate(titleHy, targetLang: 'ru', sourceLang: 'hy');

    String subtitleHy = subtitleHyController.text.trim();
    String subtitleEn = subtitleEnController.text.trim();
    if (subtitleEn.isEmpty && subtitleHy.isNotEmpty) subtitleEn = await TranslationService.translate(subtitleHy, targetLang: 'en', sourceLang: 'hy');
    String subtitleRu = subtitleRuController.text.trim();
    if (subtitleRu.isEmpty && subtitleHy.isNotEmpty) subtitleRu = await TranslationService.translate(subtitleHy, targetLang: 'ru', sourceLang: 'hy');

    final discPercent = double.tryParse(discountController.text.trim());
    final pctInt = discPercent?.toInt();
    final badgeTextHy = badgeHyController.text.trim().isNotEmpty ? badgeHyController.text.trim() : (pctInt != null ? '-$pctInt%' : 'ՀԱՏՈՒԿ ԱՌԱՋԱՐԿ');
    final badgeTextEn = pctInt != null ? '-$pctInt%' : 'SPECIAL OFFER';
    final badgeTextRu = pctInt != null ? '-$pctInt%' : 'СПЕЦИАЛЬНОЕ ПРЕДЛОЖЕНИЕ';

    final finalSpecId = selectedSpecialistId;
    final finalSpecName = selectedSpecialistName;

    final payload = {
      'title': titleHy, 'titleHy': titleHy, 'titleEn': titleEn, 'titleRu': titleRu,
      'subtitle': subtitleHy, 'subtitleHy': subtitleHy, 'subtitleEn': subtitleEn, 'subtitleRu': subtitleRu,
      'badgeText': badgeTextHy, 'badgeTextHy': badgeTextHy, 'badgeTextEn': badgeTextEn, 'badgeTextRu': badgeTextRu,
      'discountPercent': discPercent,
      'specialistId': finalSpecId, 'specialistName': finalSpecName,
      'salonId': selectedSalonId, 'salonName': selectedSalonName,
      'validUntil': validUntilController.text.trim().isNotEmpty ? validUntilController.text.trim() : null,
      'isActive': true,
    };

    try {
      if (isEditing) {
        final offerId = offer['id'] ?? offer['Id'];
        await sl<DioClient>().put('/offers/$offerId', data: payload);
      } else {
        await sl<DioClient>().post('/offers', data: payload);
      }
      if (mounted) {
        Navigator.pop(ctx);
        _fetchOffers();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(isEditing ? _tr('Փոփոխությունները պահպանվեցին', 'Changes saved', 'Изменения сохранены') : _tr('Զեղչն ավելացվեց', 'Offer added', 'Скидка добавлена')),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.success,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } catch (e) {
      isSubmittingSetter(false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error saving offer: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
        title: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_t('myOffers'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary, letterSpacing: -0.3)),
          if (_offers.isNotEmpty)
            Text('${_offers.length} ${_tr('զեղչ', 'offers', 'скидок')}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
        ]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
            child: GestureDetector(
              onTap: () => _showAddEditOfferModal(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_kGradientStart, _kGradientEnd]),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.add_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 4),
                  Text(_t('addOffer'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                ]),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              SizedBox(width: 42, height: 42, child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 3, backgroundColor: AppColors.primary.withValues(alpha: 0.1))),
              const SizedBox(height: 16),
              Text(_tr('Բեռնվում է...', 'Loading...', 'Загрузка...'), style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
            ]))
          : _offers.isEmpty
              ? _buildEmptyState()
              : _buildOfferList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 100, height: 100,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [AppColors.primary.withValues(alpha: 0.1), AppColors.primary.withValues(alpha: 0.05)]),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.local_offer_outlined, size: 44, color: AppColors.primary),
        ),
        const SizedBox(height: 20),
        Text(_tr('Դեռ ոչ մի զեղչ', 'No offers yet', 'Нет скидок'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        Text(_tr('Ավելացրեք ձեր առաջին զեղչային առաջարկը', 'Add your first discount offer', 'Добавьте вашу первую скидку'),
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        const SizedBox(height: 32),
        GestureDetector(
          onTap: () => _showAddEditOfferModal(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_kGradientStart, _kGradientEnd]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.add_circle_outline_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(_t('addOffer'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _buildOfferList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: _offers.length,
      itemBuilder: (context, index) {
        final item = _offers[index];
        final isActive = item['isActive'] == true;
        final title = _tr(item['titleHy'] ?? item['title'] ?? '', item['titleEn'] ?? item['title'] ?? '', item['titleRu'] ?? item['title'] ?? '');
        final subtitle = _tr(item['subtitleHy'] ?? item['subtitle'] ?? '', item['subtitleEn'] ?? item['subtitle'] ?? '', item['subtitleRu'] ?? item['subtitle'] ?? '');
        final badge = _tr(item['badgeTextHy'] ?? item['badgeText'] ?? '-10%', item['badgeTextEn'] ?? item['badgeText'] ?? '-10%', item['badgeTextRu'] ?? item['badgeText'] ?? '-10%');
        final validUntil = item['validUntil'];
        final salonName = item['salonName'];

        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 300 + index * 60),
          curve: Curves.easeOut,
          builder: (context, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 20 * (1 - v)), child: child)),
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(_kCardRadius),
              border: Border.all(color: isActive ? AppColors.primary.withValues(alpha: 0.12) : _kDivider, width: 1.5),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 16, offset: const Offset(0, 4))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // ── Card Top ──
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // Offer icon with gradient
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFEDE8FF), Color(0xFFF8F5FF)]),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(Icons.local_offer_rounded, color: AppColors.primary, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(
                          child: Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary, height: 1.2), maxLines: 2, overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: 8),
                        // Discount badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFFF8C42), Color(0xFFFF6B00)]),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(badge, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 0.3)),
                        ),
                      ]),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(subtitle, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.3), maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 4, children: [
                        if (salonName != null && salonName.toString().isNotEmpty)
                          _buildInfoChip(Icons.storefront_rounded, salonName.toString(), const Color(0xFF7557FF)),
                        if (validUntil != null && validUntil.toString().trim().isNotEmpty)
                          _buildInfoChip(Icons.event_rounded, '${_tr('մինչ', 'until', 'до')} $validUntil', const Color(0xFF10B981)),
                      ]),
                    ]),
                  ),
                ]),
              ),

              // ── Card Bottom ──
              Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFFAF9FF),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(_kCardRadius - 1)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(children: [
                  // Active/Inactive toggle
                  Switch(
                    value: isActive,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppColors.primary,
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: const Color(0xFFE2E0ED),
                    onChanged: (_) => Future.microtask(() => _toggleOfferActive(item)),
                  ),
                  const SizedBox(width: 2),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      isActive ? _tr('Ակտիվ', 'Active', 'Активно') : _tr('Ապաակտիվ', 'Inactive', 'Неактивно'),
                      key: ValueKey(isActive),
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: isActive ? AppColors.success : AppColors.textMuted),
                    ),
                  ),
                  const Spacer(),
                  // Edit button
                  _buildIconAction(Icons.edit_rounded, const Color(0xFFEFF1FF), const Color(0xFF5B70F7), () => _showAddEditOfferModal(item)),
                  const SizedBox(width: 8),
                  // Delete button
                  _buildIconAction(Icons.delete_outline_rounded, const Color(0xFFFFF0F0), AppColors.error, () => _deleteOffer(item)),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _buildInfoChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _buildIconAction(IconData icon, Color bgColor, Color iconColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 18, color: iconColor),
      ),
    );
  }
}
