import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:movaa_project_front/core/di/injection_container.dart';
import 'package:movaa_project_front/features/home/data/datasources/booking_remote_datasource.dart';
import 'package:movaa_project_front/features/home/data/models/booking_model.dart';
import '../../widgets/booking/booking_logic_helper.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/services/favorites_service.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/network/dio_client.dart';
import '../../../features/home/data/datasources/home_remote_datasource.dart';

class SpecialistDetailsPage extends StatefulWidget {
  final Map<String, dynamic> specialist;

  const SpecialistDetailsPage({
    super.key,
    required this.specialist,
  });

  @override
  State<SpecialistDetailsPage> createState() => _SpecialistDetailsPageState();
}

class _SpecialistDetailsPageState extends State<SpecialistDetailsPage> {
  int _selectedWorkplaceIndex = 0;
  int _selectedDateIndex = 0;
  int _selectedTimeIndex = -1;
  late Map<String, dynamic> _selectedService;

  List<Map<String, dynamic>> _availableServices = [];
  Map<String, dynamic>? _fullSpecialist;

  Map<String, dynamic> get _spec => _fullSpecialist ?? widget.specialist;

  bool _isIndependentWorkplace(String name) {
    final lower = name.toLowerCase();
    return lower.contains('անհատ') || lower.contains('ան կախ') || lower.contains('անհատ') || lower.contains('անն') || lower.contains('կախ') || lower.contains('independent') || lower.contains('տան');
  }

  String _getCleanWorkingHours(String salonName, String rawHours) {
    if (rawHours.isEmpty) return '10:00 - 22:00';
    if (!rawHours.contains('|') && !rawHours.contains(': ')) {
      return rawHours;
    }

    final parts = rawHours.split('|');
    for (final part in parts) {
      final trimmed = part.trim();
      final lowerPart = trimmed.toLowerCase();
      final lowerName = salonName.toLowerCase();

      final isMatch = lowerPart.contains(lowerName) ||
          (lowerName.contains('անկախ') && lowerPart.contains('անկախ')) ||
          (lowerName.contains('անհատ') && lowerPart.contains('անհատ')) ||
          (lowerName.contains('luna') && lowerPart.contains('luna')) ||
          (lowerName.contains('արևիկ') && lowerPart.contains('արևիկ'));

      if (isMatch) {
        if (trimmed.contains(':')) {
          final colonIdx = trimmed.indexOf(':');
          return trimmed.substring(colonIdx + 1).trim();
        }
        return trimmed;
      }
    }

    if (rawHours.contains(':')) {
      final colonIdx = rawHours.indexOf(':');
      final textAfterColon = rawHours.substring(colonIdx + 1).trim();
      final timeRegExp = RegExp(r'\d{1,2}:\d{2}\s*(?:-|to)\s*\d{1,2}:\d{2}');
      if (timeRegExp.hasMatch(textAfterColon)) {
        return textAfterColon;
      }
    }

    final timeReg = RegExp(r'\d{1,2}:\d{2}\s*(?:-|to)\s*\d{1,2}:\d{2}(?:\s*\([^)]+\))?');
    final match = timeReg.firstMatch(rawHours);
    if (match != null) {
      return match.group(0)!;
    }

    return rawHours;
  }

  List<Map<String, dynamic>> get _workplaces {
    final jsonStr = _spec['workplacesJson']?.toString() ?? _spec['WorkplacesJson']?.toString();
    if (jsonStr != null && jsonStr.isNotEmpty && jsonStr != '[]') {
      try {
        final List parsed = jsonDecode(jsonStr);
        if (parsed.isNotEmpty) {
          return parsed.map((e) {
            final m = Map<String, dynamic>.from(e as Map);
            final sName = m['salonName']?.toString() ?? 'Անհատ';
            final rawWh = m['workingHours']?.toString() ?? '';
            m['workingHours'] = _getCleanWorkingHours(sName, rawWh);
            return m;
          }).toList();
        }
      } catch (_) {}
    }
    final sName = _spec['salonName']?.toString() ?? _spec['SalonName']?.toString();
    final sId = _spec['salonId']?.toString() ?? _spec['SalonId']?.toString();
    final wh = _spec['workingHours']?.toString() ?? _spec['WorkingHours']?.toString() ?? '';

    if (sName != null && sName.isNotEmpty && sName.toLowerCase() != 'null') {
      if (sName.contains(',')) {
        final parts = sName.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
        if (parts.isNotEmpty) {
          return parts.map((part) => {
            'salonId': sId,
            'salonName': part,
            'workingHours': _getCleanWorkingHours(part, wh),
          }).toList();
        }
      }
      return [
        {
          'salonId': sId,
          'salonName': sName,
          'workingHours': _getCleanWorkingHours(sName, wh),
        }
      ];
    }

    return [
      {
        'salonId': sId,
        'salonName': 'Անհատ',
        'workingHours': _getCleanWorkingHours('Անհատ', wh),
      }
    ];
  }

  final List<Map<String, dynamic>> _dates = [];
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
  List<BookingModel> _specialistBookings = [];
  List<BookingModel> _salonBookings = [];
  bool _isLoadingBookings = false;
  bool _isBooking = false;

  String get _currentLang => LanguageController.instance.currentLanguage.code;

  String _t(String key, {String? fallback}) => AppDictionary.translate(key, _currentLang, fallback: fallback);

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

  String _getMonthName(int month) {
    final lang = _currentLang;
    if (lang == 'hy') {
      const hy = ['Հունվար', 'Փետրվար', 'Մարտ', 'Ապրիլ', 'Մայիս', 'Հունիս', 'Հուլիս', 'Օգոստոս', 'Սեպտեմբեր', 'Հոկտեմբեր', 'Նոյեմբեր', 'Դեկտեմբեր'];
      return hy[month - 1];
    } else if (lang == 'ru') {
      const ru = ['Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь', 'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь'];
      return ru[month - 1];
    }
    const en = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return en[month - 1];
  }


  Future<void> _loadSpecialistBookings() async {
    if (_isLoadingBookings) return;
    setState(() {
      _isLoadingBookings = true;
    });

    try {
      final specId = _spec['id']?.toString() ?? _spec['Id']?.toString() ?? '';
      final activeWorkplace = _workplaces.isNotEmpty
          ? _workplaces[_selectedWorkplaceIndex.clamp(0, _workplaces.length - 1)]
          : null;
      final salonId = activeWorkplace?['salonId']?.toString() ?? _spec['salonId']?.toString() ?? _spec['SalonId']?.toString();
      final isSalonGuid = salonId != null &&
          salonId.isNotEmpty &&
          RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(salonId);

      final specFuture = specId.isNotEmpty
          ? sl<BookingRemoteDataSource>().getSpecialistBookings(specId)
          : Future.value(<BookingModel>[]);
      final salonFuture = isSalonGuid
          ? sl<BookingRemoteDataSource>().getSalonBookings(salonId)
          : Future.value(<BookingModel>[]);

      final results = await Future.wait([specFuture, salonFuture]);

      if (mounted) {
        setState(() {
          _specialistBookings = results[0];
          _salonBookings = results[1];
          _isLoadingBookings = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingBookings = false;
        });
      }
      debugPrint('Failed to load specialist bookings: $e');
    }
  }

  int _parseDurationMinutes(dynamic rawDuration) {
    return BookingLogicHelper.parseDurationMinutes(rawDuration);
  }

  double _parsePrice(dynamic rawPrice) {
    return BookingLogicHelper.parsePrice(rawPrice);
  }

  List<String> get _timeSlots {
    if (_availableServices.isEmpty || _selectedService.isEmpty) return [];
    final rawDuration = _selectedService['durationMinutes'] ??
                        _selectedService['DurationMinutes'] ??
                        _selectedService['duration'] ??
                        _selectedService['Duration'];
    final duration = BookingLogicHelper.parseDurationMinutes(rawDuration);

    final activeWorkplace = _workplaces.isNotEmpty
        ? _workplaces[_selectedWorkplaceIndex.clamp(0, _workplaces.length - 1)]
        : null;
    final wh = activeWorkplace?['workingHours'] ?? _spec['workingHours'] ?? _spec['WorkingHours'];

    return BookingLogicHelper.generateDynamicTimeSlots(
      durationMinutes: duration,
      workingHours: wh?.toString(),
    );
  }

  bool _isTimeSlotAvailableForDate(String slot, DateTime date) {
    if (_availableServices.isEmpty || _selectedService.isEmpty) return false;
    final specId = _spec['id']?.toString() ?? _spec['Id']?.toString();
    final specName = _spec['name']?.toString() ?? _spec['Name']?.toString();
    final servName = (_selectedService['name'] ?? _selectedService['titleHy'] ?? _selectedService['titleEn'] ?? '').toString();

    return !BookingLogicHelper.isSlotOccupied(
      timeSlot: slot,
      date: date,
      specialistId: specId,
      specialistName: specName,
      specialistBookings: _specialistBookings,
      salonBookings: _salonBookings,
      selectedServiceName: servName,
    );
  }

  @override
  void initState() {
    super.initState();
    _initSpecialistData(_spec);

    // Generate dates dynamically for 90 days (3 months)
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _calendarMonth = DateTime(today.year, today.month);
    final weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    for (int i = 0; i < 90; i++) {
      final day = today.add(Duration(days: i));
      _dates.add({
        'day': weekdays[day.weekday - 1],
        'num': day.day.toString().padLeft(2, '0'),
        'date': day,
      });
    }

    // Load actual bookings & full specialist details if missing
    _loadSpecialistBookings();
    _fetchFullSpecialistIfNeeded();
  }

  void _initSpecialistData(Map<String, dynamic> spec) {
    final rawServicesJson = spec['servicesJson'] ?? spec['ServicesJson'];
    if (rawServicesJson != null && rawServicesJson.toString().trim().isNotEmpty && rawServicesJson.toString() != '[]') {
      try {
        final decoded = List<Map<String, dynamic>>.from(jsonDecode(rawServicesJson.toString()));
        _availableServices = decoded;
      } catch (_) {}
    } else if (spec['services'] is List) {
      _availableServices = List<Map<String, dynamic>>.from(spec['services']);
    } else if (spec['Services'] is List) {
      _availableServices = List<Map<String, dynamic>>.from(spec['Services']);
    }
    _selectedService = spec['selectedService'] ?? (_availableServices.isNotEmpty ? _availableServices[0] : {});
  }

  Future<void> _fetchFullSpecialistIfNeeded() async {
    final specId = _spec['id']?.toString() ?? _spec['Id']?.toString() ?? '';
    if (specId.isEmpty) return;

    final hasServices = _availableServices.isNotEmpty;
    final rawWh = _spec['workingHours'] ?? _spec['WorkingHours'];
    final rawWp = _spec['workplacesJson'] ?? _spec['WorkplacesJson'];
    final hasWorkHours = (rawWh != null && rawWh.toString().trim().isNotEmpty) ||
        (rawWp != null && rawWp.toString().trim().isNotEmpty && rawWp.toString() != '[]');

    if (!hasServices || !hasWorkHours) {
      try {
        Map<String, dynamic>? fullMap;
        final specialists = await sl<HomeRemoteDataSource>().getSpecialists(forceRefresh: true);
        for (final sp in specialists) {
          if (sp.id == specId) {
            fullMap = Map<String, dynamic>.from(sp.rawJson);
            fullMap['id'] = sp.id;
            fullMap['name'] = sp.name;
            if (sp.salonId != null) fullMap['salonId'] = sp.salonId;
            if (sp.salonName != null) fullMap['salonName'] = sp.salonName;
            if (sp.workingHours != null) fullMap['workingHours'] = sp.workingHours;
            if (sp.jobTitle != null) fullMap['jobTitle'] = sp.jobTitle;
            if (sp.avatarUrl != null) fullMap['avatarUrl'] = sp.avatarUrl;
            break;
          }
        }

        if (fullMap == null) {
          try {
            final res = await sl<DioClient>().get('/specialists/$specId');
            if (res.statusCode == 200 && res.data is Map<String, dynamic>) {
              fullMap = res.data as Map<String, dynamic>;
            }
          } catch (_) {}
        }

        if (fullMap != null && mounted) {
          setState(() {
            _fullSpecialist = fullMap;
            _initSpecialistData(fullMap!);
          });
        }
      } catch (e) {
        debugPrint('Error fetching full specialist details: $e');
      }
    }
  }

  int _getOrAddDateIndex(DateTime date) {
    final targetDay = DateTime(date.year, date.month, date.day);
    final idx = _dates.indexWhere((d) {
      final dt = d['date'] as DateTime;
      return dt.year == targetDay.year && dt.month == targetDay.month && dt.day == targetDay.day;
    });
    if (idx != -1) return idx;

    final weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    _dates.add({
      'day': weekdays[targetDay.weekday - 1],
      'num': targetDay.day.toString().padLeft(2, '0'),
      'date': targetDay,
    });
    return _dates.length - 1;
  }

  void _previousMonth() {
    final now = DateTime.now();
    final currentMonthStart = DateTime(now.year, now.month);
    final prev = DateTime(_calendarMonth.year, _calendarMonth.month - 1);
    if (!prev.isBefore(currentMonthStart)) {
      setState(() {
        _calendarMonth = prev;
      });
    }
  }

  void _nextMonth() {
    final now = DateTime.now();
    final maxMonth = DateTime(now.year, now.month + 2); // 3 months max
    final next = DateTime(_calendarMonth.year, _calendarMonth.month + 1);
    if (!next.isAfter(maxMonth)) {
      setState(() {
        _calendarMonth = next;
      });
    }
  }

  Widget _buildCalendarSection() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentMonthStart = DateTime(now.year, now.month);
    final isPrevDisabled = !_calendarMonth.isAfter(currentMonthStart);
    final maxMonth = DateTime(now.year, now.month + 2);
    final isNextDisabled = !_calendarMonth.isBefore(maxMonth);

    final daysInMonth = DateTime(_calendarMonth.year, _calendarMonth.month + 1, 1)
        .subtract(const Duration(days: 1))
        .day;
    final firstWeekday = DateTime(_calendarMonth.year, _calendarMonth.month, 1).weekday;
    final emptySlots = firstWeekday - 1;
    final totalGridItems = emptySlots + daysInMonth;

    final lang = _currentLang;
    List<String> weekdayHeaders;
    if (lang == 'hy') {
      weekdayHeaders = ['Երկ', 'Երք', 'Չոր', 'Հնգ', 'Ուրբ', 'Շբթ', 'Կիր'];
    } else if (lang == 'ru') {
      weekdayHeaders = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    } else {
      weekdayHeaders = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    }

    final selectedDate = _dates.isNotEmpty && _selectedDateIndex >= 0 && _selectedDateIndex < _dates.length
        ? _dates[_selectedDateIndex]['date'] as DateTime
        : null;

    return Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                InkWell(
                  onTap: isPrevDisabled ? null : _previousMonth,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Icon(
                      Icons.chevron_left_rounded,
                      color: isPrevDisabled ? Colors.grey[300] : Colors.grey[700],
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB02A5B),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.calendar_today_outlined, color: Colors.white, size: 12),
                      const SizedBox(width: 6),
                      Text(
                        '${_getMonthName(_calendarMonth.month)} ${_calendarMonth.year}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: isNextDisabled ? null : _nextMonth,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: isNextDisabled ? Colors.grey[300] : Colors.grey[700],
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: weekdayHeaders
                  .map(
                    (w) => Expanded(
                      child: Center(
                        child: Text(
                          w,
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1.0,
              ),
              itemCount: totalGridItems,
              itemBuilder: (context, index) {
                if (index < emptySlots) {
                  return const SizedBox.shrink();
                }
                final dayNum = index - emptySlots + 1;
                final cellDate = DateTime(_calendarMonth.year, _calendarMonth.month, dayNum);
                final isPast = cellDate.isBefore(today);

                final isSelected = selectedDate != null &&
                    selectedDate.year == cellDate.year &&
                    selectedDate.month == cellDate.month &&
                    selectedDate.day == cellDate.day;

                return InkWell(
                  onTap: isPast
                      ? null
                      : () {
                          setState(() {
                            _selectedDateIndex = _getOrAddDateIndex(cellDate);
                            _selectedTimeIndex = -1;
                          });
                        },
                  borderRadius: BorderRadius.circular(24),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : (isPast ? Colors.transparent : Colors.white),
                      shape: BoxShape.circle,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.3),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : (isPast
                              ? []
                              : [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ]),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : (isPast ? Colors.transparent : Colors.grey[200]!),
                        width: 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$dayNum',
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : (isPast ? Colors.grey[300] : AppColors.textPrimary),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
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
  Widget _buildConfirmDetailTile({
    required IconData icon,
    required String label,
    required String value,
    String? badgeText,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey[500]),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
          if (badgeText != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                badgeText,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ),
        ],
      ),
    );
  }

  void _onConfirmBooking() {
    final selectedDateObj = (_dates.isNotEmpty && _selectedDateIndex >= 0 && _selectedDateIndex < _dates.length)
        ? _dates[_selectedDateIndex]
        : null;
    final selectedDate = selectedDateObj != null ? (selectedDateObj['date'] as DateTime) : null;
    final selectedTimeStr = (_selectedTimeIndex >= 0 && _selectedTimeIndex < _timeSlots.length)
        ? _timeSlots[_selectedTimeIndex]
        : null;

    final validation = BookingLogicHelper.validateBookingData(
      services: _availableServices,
      selectedService: _selectedService,
      selectedDate: selectedDate,
      timeSlot: selectedTimeStr,
      specialistId: _spec['id']?.toString() ?? _spec['Id']?.toString(),
      specialistName: _spec['name']?.toString() ?? _spec['Name']?.toString(),
      existingBookings: _specialistBookings,
      salonBookings: _salonBookings,
    );

    if (!validation.isValid || selectedDate == null || selectedTimeStr == null || selectedDateObj == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(validation.errorMessage ?? 'Անվավեր ամրագրում'),
          backgroundColor: const Color(0xFFFF4D4D),
        ),
      );
      return;
    }

    final locTitle = _getLocalizedField(_selectedService, 'title');
    final serviceName = locTitle.isNotEmpty
        ? locTitle
        : (_selectedService['name'] ?? _selectedService['titleHy'] ?? _selectedService['titleEn'] ?? 'Ծառայություն').toString();
    final price = _parsePrice(_selectedService['price'] ?? _selectedService['Price']);
    final activeWorkplace = _workplaces.isNotEmpty
        ? _workplaces[_selectedWorkplaceIndex.clamp(0, _workplaces.length - 1)]
        : null;

    final locSalonName = _getLocalizedField(_spec, 'salonName');
    final salonName = activeWorkplace?['salonName']?.toString() ??
        (locSalonName.isNotEmpty
            ? locSalonName
            : (_spec['salonName']?.toString() ?? _spec['SalonName']?.toString() ?? 'Անհատ'));
    final specName = _getLocalizedField(_spec, 'name').isNotEmpty
        ? _getLocalizedField(_spec, 'name')
        : (_spec['name']?.toString() ?? 'Specialist');
    final selectedDateStr = '${selectedDateObj['day']} ${selectedDateObj['num']}';

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.event_available_rounded, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _t('confirmBookingTitle', fallback: 'Հաստատել ամրագրումը'),
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Խնդրում ենք ստուգել ամրագրման տվյալները',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Details Summary Card
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FE),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFEDEFF8)),
                ),
                child: Column(
                  children: [
                    _buildConfirmDetailTile(
                      icon: Icons.person_rounded,
                      label: 'Մասնագետ',
                      value: specName,
                    ),
                    const Divider(height: 1, indent: 48, endIndent: 12, color: Color(0xFFEBECEF)),
                    _buildConfirmDetailTile(
                      icon: Icons.storefront_rounded,
                      label: 'Սրահ / Աշխատավայր',
                      value: salonName,
                    ),
                    const Divider(height: 1, indent: 48, endIndent: 12, color: Color(0xFFEBECEF)),
                    _buildConfirmDetailTile(
                      icon: Icons.content_cut_rounded,
                      label: 'Ծառայություն',
                      value: serviceName,
                      badgeText: '${price.toInt()} ֏',
                    ),
                    const Divider(height: 1, indent: 48, endIndent: 12, color: Color(0xFFEBECEF)),
                    _buildConfirmDetailTile(
                      icon: Icons.calendar_month_rounded,
                      label: 'Օր և Ժամ',
                      value: '$selectedDateStr • $selectedTimeStr',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Action Buttons Side-by-Side
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.grey[300]!),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          backgroundColor: const Color(0xFFF3F4F6),
                        ),
                        child: Text(
                          _t('cancel', fallback: 'Չեղարկել'),
                          style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _processBookingSubmission(
                            selectedDate: selectedDate,
                            selectedTimeStr: selectedTimeStr,
                            selectedDateObj: selectedDateObj,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          elevation: 3,
                          shadowColor: AppColors.primary.withOpacity(0.4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(
                          _t('confirm', fallback: 'Հաստատել'),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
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

  void _processBookingSubmission({
    required DateTime selectedDate,
    required String selectedTimeStr,
    required Map<String, dynamic> selectedDateObj,
  }) async {
    setState(() {
      _isBooking = true;
    });

    try {
      final rawSpecId = _spec['id']?.toString() ?? _spec['Id']?.toString() ?? '';
      String specId = rawSpecId;
      final isGuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(specId);
      if (!isGuid) {
        specId = '00000000-0000-0000-0000-000000000001';
      }

      final locTitle = _getLocalizedField(_selectedService, 'title');
      final serviceName = locTitle.isNotEmpty
          ? locTitle
          : (_selectedService['name'] ?? _selectedService['titleHy'] ?? _selectedService['titleEn'] ?? 'Ծառայություն').toString();
      
      final price = _parsePrice(_selectedService['price'] ?? _selectedService['Price']);
      final rawDur = _selectedService['durationMinutes'] ?? _selectedService['DurationMinutes'] ?? _selectedService['duration'] ?? _selectedService['Duration'];
      final duration = _parseDurationMinutes(rawDur);

      final activeWorkplace = _workplaces.isNotEmpty
          ? _workplaces[_selectedWorkplaceIndex.clamp(0, _workplaces.length - 1)]
          : null;

      String? salonId = activeWorkplace?['salonId']?.toString() ?? _spec['salonId']?.toString() ?? _spec['SalonId']?.toString();
      if (salonId != null && salonId.isNotEmpty) {
        final isSalonGuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(salonId);
        if (!isSalonGuid) salonId = null;
      } else {
        salonId = null;
      }
      final locSalonName = _getLocalizedField(_spec, 'salonName');
      final salonName = activeWorkplace?['salonName']?.toString() ??
          (locSalonName.isNotEmpty
              ? locSalonName
              : (_spec['salonName']?.toString() ?? _spec['SalonName']?.toString() ?? 'Անհատ'));
      final specName = _getLocalizedField(_spec, 'name').isNotEmpty
          ? _getLocalizedField(_spec, 'name')
          : (_spec['name']?.toString() ?? 'Specialist');

      final serviceId = _selectedService['id']?.toString() ?? _selectedService['Id']?.toString() ?? serviceName;

      await sl<BookingRemoteDataSource>().createBooking(
        specialistId: specId,
        specialistName: specName,
        serviceId: serviceId,
        serviceName: serviceName,
        price: price,
        durationMinutes: duration,
        bookingDate: selectedDate,
        timeSlot: selectedTimeStr,
        salonId: salonId,
        salonName: salonName,
      );

      await _loadSpecialistBookings();

      setState(() {
        _isBooking = false;
      });

      final selectedDateStr = '${selectedDateObj['day']} ${selectedDateObj['num']}';

      if (!mounted) return;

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
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _selectedTimeIndex = -1;
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        'Ամրագրել ևս մեկը',
                        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('OK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _isBooking = false;
      });
      String errorMsg = e is ServerException ? e.message : e.toString();
      if (e is DioException && e.response?.data != null) {
        if (e.response!.data is Map) {
          final mapData = e.response!.data as Map;
          if (mapData['message'] != null) {
            errorMsg = mapData['message'].toString();
          } else if (mapData['detail'] != null) {
            errorMsg = mapData['detail'].toString();
          }
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    String name = _getLocalizedField(_spec, 'name');
    if (name.isEmpty) name = _spec['name']?.toString() ?? 'Anna Harutyunyan';

    String jobTitleStr = _getLocalizedField(_spec, 'jobTitle');
    if (jobTitleStr.isEmpty) jobTitleStr = _spec['jobTitle']?.toString() ?? 'Hair stylist';

    final serviceTitle = _currentLang == 'en'
        ? (_selectedService['titleEn'] ?? _selectedService['titleHy'])
        : (_currentLang == 'ru' ? (_selectedService['titleRu'] ?? _selectedService['titleHy']) : _selectedService['titleHy']);

    final activeWorkplace = _workplaces.isNotEmpty
        ? _workplaces[_selectedWorkplaceIndex.clamp(0, _workplaces.length - 1)]
        : null;
    final activeWorkplaceName = activeWorkplace?['salonName']?.toString() ?? 'Անհատ';
    final activeWorkplaceHours = activeWorkplace?['workingHours']?.toString() ?? '';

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
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          _buildAvatar(_spec['avatarUrl'], width: 60, height: 60),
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
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          AnimatedBuilder(
                            animation: FavoritesService.instance,
                            builder: (context, _) {
                              final isFav = FavoritesService.instance.isSpecialistFavorite((_spec['id'] ?? _spec['Id'] ?? '').toString());
                              return IconButton(
                                icon: Icon(
                                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  color: isFav ? Colors.red : Colors.grey[400],
                                  size: 24,
                                ),
                                onPressed: () => FavoritesService.instance.toggleSpecialistFavorite((_spec['id'] ?? _spec['Id'] ?? '').toString()),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    if (_workplaces.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Text(
                        'Ընտրեք Աշխատավայրը / Սրահը',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: _showSelectWorkplacePicker,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey[200]!),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _isIndependentWorkplace(activeWorkplaceName)
                                    ? Icons.person_outline_rounded
                                    : Icons.storefront_outlined,
                                color: AppColors.primary,
                                size: 22,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      activeWorkplaceName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    if (activeWorkplaceHours.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        activeWorkplaceHours,
                                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey[500]),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    Text(
                      _t('selectService'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _showSelectServicePicker,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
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
                                    _availableServices.isEmpty
                                        ? 'Ծառայություններ դեռ ավելացված չեն'
                                        : (serviceTitle != null && serviceTitle.toString().isNotEmpty ? serviceTitle.toString() : 'Ընտրեք Ծառայությունը'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: _availableServices.isEmpty ? AppColors.textSecondary : AppColors.textPrimary,
                                    ),
                                  ),
                                  if (_availableServices.isNotEmpty && _selectedService.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_selectedService['duration'] ?? ''} ${_selectedService['price'] != null ? "• ${_selectedService['price']}" : ""}'.trim(),
                                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey[500]),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Select Date Section
                    Text(
                      _t('selectDate'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    _buildCalendarSection(),

                    const SizedBox(height: 24),

                    // Select Time Section
                    Text(
                      _t('selectTime'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 10),

                    // Time Slots Grid or Loading state
                    if (_isLoadingBookings)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 20.0),
                          child: CircularProgressIndicator(color: AppColors.primary),
                        ),
                      )
                    else if (_timeSlots.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 20.0),
                          child: Text(
                            'Աշխատանքային ժամերից դուրս',
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ),
                      )
                    else
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: List.generate(_timeSlots.length, (i) {
                          final isSelected = _selectedTimeIndex == i;
                          final timeStr = _timeSlots[i];
                          final activeDate = _dates.isNotEmpty ? _dates[_selectedDateIndex]['date'] as DateTime : DateTime.now();
                          final isAvailable = _isTimeSlotAvailableForDate(timeStr, activeDate);

                          return InkWell(
                            onTap: isAvailable ? () => setState(() => _selectedTimeIndex = i) : null,
                            borderRadius: BorderRadius.circular(12),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: (MediaQuery.of(context).size.width - 62) / 4,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected 
                                    ? AppColors.primary 
                                    : (isAvailable ? Colors.white : Colors.grey[100]),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected 
                                      ? AppColors.primary 
                                      : (isAvailable ? Colors.grey[200]! : Colors.transparent),
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: AppColors.primary.withValues(alpha: 0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : [],
                              ),
                              child: Text(
                                timeStr,
                                style: TextStyle(
                                  color: isSelected 
                                      ? Colors.white 
                                      : (isAvailable ? AppColors.textPrimary : Colors.grey[400]),
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  fontSize: 12,
                                  decoration: isAvailable ? TextDecoration.none : TextDecoration.lineThrough,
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
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (_isBooking || _availableServices.isEmpty) ? null : _onConfirmBooking,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                    elevation: 3,
                  ),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: _availableServices.isEmpty
                          ? const LinearGradient(colors: [Colors.grey, Colors.grey])
                          : const LinearGradient(
                              colors: [Color(0xFF7557FF), Color(0xFFFF6B9A)],
                            ),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      child: _isBooking
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              _availableServices.isEmpty
                                  ? _t('No services available')
                                  : _t('continueBtn'),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 0.5),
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

  void _showSelectWorkplacePicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Ընտրեք Աշխատավայրը / Սրահը',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _workplaces.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final wp = _workplaces[i];
                  final isSelected = _selectedWorkplaceIndex == i;
                  final sName = wp['salonName']?.toString() ?? 'Անհատ';
                  final wHours = wp['workingHours']?.toString() ?? '';

                  return ListTile(
                    onTap: () {
                      setState(() {
                        _selectedWorkplaceIndex = i;
                        _selectedTimeIndex = -1;
                      });
                      Navigator.pop(ctx);
                    },
                    leading: Icon(
                      _isIndependentWorkplace(sName) ? Icons.person_outline_rounded : Icons.storefront_outlined,
                      color: isSelected ? AppColors.primary : Colors.grey[600],
                    ),
                    title: Text(
                      sName,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                        color: isSelected ? AppColors.primary : AppColors.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: wHours.isNotEmpty
                        ? Text(wHours, style: TextStyle(fontSize: 12, color: Colors.grey[600]))
                        : null,
                    trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: AppColors.primary) : null,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSelectServicePicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _t('selectService'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),
            _availableServices.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Center(
                      child: Text(
                        'Տվյալ մասնագետի համար ծառայություններ դեռ ավելացված չեն',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _availableServices.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (ctx, i) {
                        final s = _availableServices[i];
                        final title = _getLocalizedField(s, 'titleHy').isNotEmpty
                            ? _getLocalizedField(s, 'titleHy')
                            : (s['titleEn'] ?? s['titleHy'] ?? 'Service');
                        final isSelected = _selectedService == s;

                        return ListTile(
                          onTap: () {
                            setState(() {
                              _selectedService = s;
                              _selectedTimeIndex = -1;
                            });
                            Navigator.pop(ctx);
                          },
                          title: Text(
                            title,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                              color: isSelected ? AppColors.primary : AppColors.textPrimary,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text('${s['duration']} • ${s['price']}', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                          trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: AppColors.primary) : null,
                        );
                      },
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}


