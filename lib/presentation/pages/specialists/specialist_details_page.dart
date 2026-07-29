import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';

class SpecialistDetailsPage extends StatefulWidget {
  final Map<String, dynamic> specialist;

  const SpecialistDetailsPage({
    Key? key,
    required this.specialist,
  }) : super(key: key);

  @override
  State<SpecialistDetailsPage> createState() => _SpecialistDetailsPageState();
}

class _SpecialistDetailsPageState extends State<SpecialistDetailsPage> {
  int _selectedDateIndex = 2; // WED 12 as in mockup
  int _selectedTimeIndex = 2; // 12:00 as in mockup
  late Map<String, dynamic> _selectedService;

  final List<Map<String, dynamic>> _availableServices = [
    {
      'titleHy': 'Վարսահարդարում և Սթայլինգ',
      'titleEn': 'Haircut & Styling',
      'titleRu': 'Стрижка и укладка',
      'duration': '60 min',
      'price': 'AMD 8,000',
    },
    {
      'titleHy': 'Մազերի Ներկում',
      'titleEn': 'Hair Coloring',
      'titleRu': 'Окрашивание волос',
      'duration': '120 min',
      'price': 'AMD 18,000',
    },
    {
      'titleHy': 'Մատնահարդարում',
      'titleEn': 'Manicure',
      'titleRu': 'Маникюр',
      'duration': '60 min',
      'price': 'AMD 6,000',
    },
  ];

  final List<Map<String, String>> _dates = [
    {'day': 'MON', 'num': '10'},
    {'day': 'TUE', 'num': '11'},
    {'day': 'WED', 'num': '12'},
    {'day': 'THU', 'num': '13'},
    {'day': 'FRI', 'num': '14'},
    {'day': 'SAT', 'num': '15'},
    {'day': 'SUN', 'num': '16'},
  ];

  final List<String> _timeSlots = [
    '10:00',
    '11:00',
    '12:00',
    '13:00',
    '14:00',
    '15:00',
    '16:00',
    '17:00',
  ];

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

  @override
  void initState() {
    super.initState();
    _selectedService = widget.specialist['selectedService'] ?? _availableServices[0];
  }

  Widget _buildAvatar(String? urlOrBase64, {double width = 64, double height = 64}) {
    if (urlOrBase64 == null || urlOrBase64.trim().isEmpty) {
      return Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(
          color: AppColors.primaryLight,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.person_rounded, color: AppColors.primary, size: width * 0.5),
      );
    }
    if (urlOrBase64.startsWith('data:image/')) {
      try {
        final base64Bytes = base64Decode(urlOrBase64.split(',').last);
        return ClipRRect(
          borderRadius: BorderRadius.circular(width / 2),
          child: Image.memory(base64Bytes, width: width, height: height, fit: BoxFit.cover),
        );
      } catch (_) {
        return Container(
          width: width,
          height: height,
          decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
          child: Icon(Icons.person_rounded, color: AppColors.primary, size: width * 0.5),
        );
      }
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(width / 2),
      child: Image.network(
        urlOrBase64,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: width,
          height: height,
          decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
          child: Icon(Icons.person_rounded, color: AppColors.primary, size: width * 0.5),
        ),
      ),
    );
  }

  void _onConfirmBooking() {
    final selectedDateStr = '${_dates[_selectedDateIndex]['day']} ${_dates[_selectedDateIndex]['num']}';
    final selectedTimeStr = _timeSlots[_selectedTimeIndex];
    final specName = _getLocalizedField(widget.specialist, 'name');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFFE8F5E9),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 48),
            ),
            const SizedBox(height: 16),
            Text(
              _t('bookingSuccess'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '$specName\n$selectedDateStr • $selectedTimeStr',
              style: TextStyle(fontSize: 13, color: Colors.grey[700]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('OK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String name = _getLocalizedField(widget.specialist, 'name');
    if (name.isEmpty) name = widget.specialist['name']?.toString() ?? 'Anna Harutyunyan';

    String jobTitleStr = _getLocalizedField(widget.specialist, 'jobTitle');
    if (jobTitleStr.isEmpty) jobTitleStr = widget.specialist['jobTitle']?.toString() ?? 'Hair stylist';

    final serviceTitle = _currentLang == 'en'
        ? (_selectedService['titleEn'] ?? _selectedService['titleHy'])
        : (_currentLang == 'ru' ? (_selectedService['titleRu'] ?? _selectedService['titleHy']) : _selectedService['titleHy']);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _t('bookAppointment'),
          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800, fontSize: 17),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Specialist Profile Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          _buildAvatar(widget.specialist['avatarUrl'], width: 60, height: 60),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.textPrimary),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  jobTitleStr,
                                  style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${widget.specialist['rating'] ?? 5.0}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textPrimary),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Select Service Section
                    Text(
                      _t('selectService'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  serviceTitle ?? 'Haircut & Styling',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_selectedService['duration'] ?? '60 min'} • ${_selectedService['price'] ?? 'AMD 8,000'}',
                                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey[500]),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Select Date Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _t('selectDate'),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                        ),
                        Row(
                          children: [
                            Text(
                              'June 2024',
                              style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            Icon(Icons.chevron_right_rounded, color: Colors.grey[600], size: 18),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Date Picker Horizontal Strip
                    SizedBox(
                      height: 72,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _dates.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (ctx, i) {
                          final isSelected = _selectedDateIndex == i;
                          final dateObj = _dates[i];

                          return InkWell(
                            onTap: () => setState(() => _selectedDateIndex = i),
                            borderRadius: BorderRadius.circular(16),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 52,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.primary : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected ? AppColors.primary : Colors.grey[200]!,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: AppColors.primary.withOpacity(0.3),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.02),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    dateObj['day']!,
                                    style: TextStyle(
                                      color: isSelected ? Colors.white70 : Colors.grey[500],
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    dateObj['num']!,
                                    style: TextStyle(
                                      color: isSelected ? Colors.white : AppColors.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Select Time Section
                    Text(
                      _t('selectTime'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 10),

                    // Time Slots Grid
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: List.generate(_timeSlots.length, (i) {
                        final isSelected = _selectedTimeIndex == i;
                        final timeStr = _timeSlots[i];

                        return InkWell(
                          onTap: () => setState(() => _selectedTimeIndex = i),
                          borderRadius: BorderRadius.circular(12),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: (MediaQuery.of(context).size.width - 62) / 4,
                            height: 42,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.primary : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? AppColors.primary : Colors.grey[200]!,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: AppColors.primary.withOpacity(0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Text(
                              timeStr,
                              style: TextStyle(
                                color: isSelected ? Colors.white : AppColors.textPrimary,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Sticky Full-Width Gradient Action Button
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _onConfirmBooking,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                    elevation: 3,
                  ),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7557FF), Color(0xFFFF6B9A)],
                      ),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      child: Text(
                        _t('continueBtn'),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: 0.5),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
