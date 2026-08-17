import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';

class AppStoryPromoDialog extends StatefulWidget {
  final String salonOrSpecialistName;
  final String? phone;
  final String? initialOfferTitle;

  const AppStoryPromoDialog({
    super.key,
    required this.salonOrSpecialistName,
    this.phone,
    this.initialOfferTitle,
  });

  static Future<void> show({
    required BuildContext context,
    required String salonOrSpecialistName,
    String? phone,
    String? initialOfferTitle,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AppStoryPromoDialog(
        salonOrSpecialistName: salonOrSpecialistName,
        phone: phone,
        initialOfferTitle: initialOfferTitle,
      ),
    );
  }

  @override
  State<AppStoryPromoDialog> createState() => _AppStoryPromoDialogState();
}

class _AppStoryPromoDialogState extends State<AppStoryPromoDialog> {
  final GlobalKey _boundaryKey = GlobalKey();
  int _selectedType = 0; // 0: Available Slots, 1: Discount Offer, 2: Book Online
  int _selectedTheme = 0; // 0: Purple Gradient, 1: Dark Luxe, 2: Rose Pink, 3: Ocean Blue

  late TextEditingController _contentController;
  late TextEditingController _phoneController;

  final List<Map<String, dynamic>> _themes = [
    {
      'name': 'Neon Purple',
      'colors': [const Color(0xFF6366F1), const Color(0xFF8B5CF6), const Color(0xFFD946EF)],
      'textColor': Colors.white,
      'accentColor': const Color(0xFFFFD700),
    },
    {
      'name': 'Dark Luxe',
      'colors': [const Color(0xFF0F172A), const Color(0xFF1E293B), const Color(0xFF334155)],
      'textColor': Colors.white,
      'accentColor': const Color(0xFF38BDF8),
    },
    {
      'name': 'Rose Pink',
      'colors': [const Color(0xFFEC4899), const Color(0xFFF43F5E), const Color(0xFFFB7185)],
      'textColor': Colors.white,
      'accentColor': const Color(0xFFFFF1F2),
    },
    {
      'name': 'Ocean Blue',
      'colors': [const Color(0xFF0284C7), const Color(0xFF2563EB), const Color(0xFF4F46E5)],
      'textColor': Colors.white,
      'accentColor': const Color(0xFF38BDF8),
    },
  ];

  @override
  void initState() {
    super.initState();
    final defaultContent = widget.initialOfferTitle ?? 'Այսօրվա ազատ ժամերը՝ 14:00, 16:30, 18:30';
    _contentController = TextEditingController(text: defaultContent);
    _phoneController = TextEditingController(text: widget.phone ?? '+374 91 11 11 11');
  }

  @override
  void dispose() {
    _contentController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _copyStoryInfo() async {
    final text = '✨ ${widget.salonOrSpecialistName}\n'
        '📌 ${_contentController.text}\n'
        '📞 Ամրագրումների համար՝ ${_phoneController.text}\n'
        '🔗 Ամրագրեք առցանց MO VAA հավելվածով!';
    await Clipboard.setData(ClipboardData(text: text));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 10),
              Expanded(child: Text('Story-ի տեքստը պատճենված է clipboard-ում:')),
            ],
          ),
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = _themes[_selectedTheme];
    final List<Color> bgColors = List<Color>.from(theme['colors']);
    final Color textColor = theme['textColor'];
    final Color accentColor = theme['accentColor'];

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 800, maxHeight: 750),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            // Header Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Instagram Story Generator',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        Text(
                          'Գեներացրեք պատրաստի Story քարտ 1-Click Share-ի համար',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // Main Content Area
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 600;

                  final previewWidget = Center(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: RepaintBoundary(
                          key: _boundaryKey,
                          child: AspectRatio(
                            aspectRatio: 9 / 16,
                            child: Container(
                              constraints: const BoxConstraints(maxHeight: 480),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                gradient: LinearGradient(
                                  colors: bgColors,
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: bgColors.first.withValues(alpha: 0.4),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Stack(
                                children: [
                                  // Background Decorative Circles
                                  Positioned(
                                    top: -40,
                                    right: -40,
                                    child: Container(
                                      width: 140,
                                      height: 140,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white.withValues(alpha: 0.1),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: -50,
                                    left: -50,
                                    child: Container(
                                      width: 180,
                                      height: 180,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white.withValues(alpha: 0.08),
                                      ),
                                    ),
                                  ),

                                  // Inner Content
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        // Header / Branding Badge
                                        Column(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.2),
                                                borderRadius: BorderRadius.circular(20),
                                                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                                              ),
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.stars_rounded, color: Colors.amber, size: 16),
                                                  SizedBox(width: 6),
                                                  Text(
                                                    'MO VAA BEAUTY',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                      letterSpacing: 1.2,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 14),
                                            Text(
                                              widget.salonOrSpecialistName.toUpperCase(),
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: textColor,
                                                fontSize: 18,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.8,
                                              ),
                                            ),
                                          ],
                                        ),

                                        // Main Content Card
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(20),
                                          child: BackdropFilter(
                                            filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                            child: Container(
                                              width: double.infinity,
                                              padding: const EdgeInsets.all(18),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.15),
                                                borderRadius: BorderRadius.circular(20),
                                                border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                                              ),
                                              child: Column(
                                                children: [
                                                  Icon(
                                                    _selectedType == 0
                                                        ? Icons.access_time_filled_rounded
                                                        : (_selectedType == 1 ? Icons.local_offer_rounded : Icons.calendar_month_rounded),
                                                    color: accentColor,
                                                    size: 36,
                                                  ),
                                                  const SizedBox(height: 10),
                                                  Text(
                                                    _selectedType == 0
                                                        ? 'ԱԶԱՏ ԺԱՄԵՐ ԱՅՍՕՐ'
                                                        : (_selectedType == 1 ? 'ԹԵԺ ԶԵՂՉ' : 'ԱՌՑԱՆՑ ԱՄՐԱԳՐՈՒՄ'),
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      color: accentColor,
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.bold,
                                                      letterSpacing: 1,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 10),
                                                  Text(
                                                    _contentController.text.isNotEmpty ? _contentController.text : 'Ամրագրեք հիմա!',
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      color: textColor,
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.bold,
                                                      height: 1.3,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),

                                        // Footer Call To Action
                                        Column(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(16),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black.withValues(alpha: 0.15),
                                                    blurRadius: 10,
                                                    offset: const Offset(0, 4),
                                                  ),
                                                ],
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.touch_app_rounded, color: AppColors.primary, size: 18),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    'Ամրագրել MO VAA-ով',
                                                    style: TextStyle(
                                                      color: bgColors.first,
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              '📞 ${_phoneController.text}',
                                              style: TextStyle(
                                                color: textColor.withValues(alpha: 0.9),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );

                  final controlsWidget = SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Category Type Selector
                        const Text(
                          'Բովանդակության տեսակ',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildChoiceChip(0, '🕒 Ազատ Ժամեր'),
                            _buildChoiceChip(1, '🔥 Թեժ Զեղչ'),
                            _buildChoiceChip(2, '💅 Ամրագրում'),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Text Field
                        const Text(
                          'Story-ի Տեքստ / Ժամեր',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _contentController,
                          maxLines: 2,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Օր.՝ Այսօր 14:00, 16:00 կամ -20% Զեղչ',
                            filled: true,
                            fillColor: AppColors.background,
                            contentPadding: const EdgeInsets.all(12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Phone Field
                        const Text(
                          'Կոնտակտային Համար',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _phoneController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: '+374 91 11 11 11',
                            filled: true,
                            fillColor: AppColors.background,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Theme Selector
                        const Text(
                          'Դիզայնի Թեմա',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: List.generate(_themes.length, (index) {
                            final th = _themes[index];
                            final List<Color> colors = List<Color>.from(th['colors']);
                            final isSelected = _selectedTheme == index;

                            return GestureDetector(
                              onTap: () => setState(() => _selectedTheme = index),
                              child: Container(
                                margin: const EdgeInsets.only(right: 12),
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(colors: colors),
                                  border: isSelected ? Border.all(color: AppColors.primary, width: 3) : null,
                                  boxShadow: [
                                    BoxShadow(
                                      color: colors.first.withValues(alpha: 0.3),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                              ),
                            );
                          }),
                        ),

                        const SizedBox(height: 28),

                        // Share / Copy Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _copyStoryInfo,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              minimumSize: const Size(double.infinity, 50),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            icon: const Icon(Icons.share_rounded, color: Colors.white),
                            label: const Text(
                              'Պատճենել Story-ի Տեքստը & Share',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );

                  if (isWide) {
                    return Row(
                      children: [
                        Expanded(flex: 5, child: previewWidget),
                        const VerticalDivider(width: 1),
                        Expanded(flex: 6, child: controlsWidget),
                      ],
                    );
                  }

                  return Column(
                    children: [
                      SizedBox(height: 320, child: previewWidget),
                      const Divider(height: 1),
                      Expanded(child: controlsWidget),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChoiceChip(int index, String label) {
    final isSelected = _selectedType == index;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) {
          setState(() {
            _selectedType = index;
            if (index == 0) {
              _contentController.text = 'Այսօրվա ազատ ժամերը՝ 14:00, 16:30, 18:30';
            } else if (index == 1) {
              _contentController.text = '🔥 Թեժ Զեղչ -20% Ոտնահարդարման համար';
            } else {
              _contentController.text = 'Առցանց ամրագրումը բաց է 24/7 MO VAA-ով';
            }
          });
        }
      },
      selectedColor: AppColors.primary.withValues(alpha: 0.15),
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 12,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.border,
        ),
      ),
    );
  }
}
