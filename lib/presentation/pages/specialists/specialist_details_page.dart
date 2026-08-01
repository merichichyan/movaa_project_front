import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:movaa_project_front/core/di/injection_container.dart';
import 'package:movaa_project_front/features/home/data/datasources/booking_remote_datasource.dart';
import 'package:movaa_project_front/features/home/data/models/booking_model.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/services/favorites_service.dart';
import '../../../core/errors/exceptions.dart';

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
  int _selectedWorkplaceIndex = 0;
  int _selectedDateIndex = 0;
  int _selectedTimeIndex = -1;
  late Map<String, dynamic> _selectedService;

  List<Map<String, dynamic>> _availableServices = [];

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
    final jsonStr = widget.specialist['workplacesJson']?.toString() ?? widget.specialist['WorkplacesJson']?.toString();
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
    final sName = widget.specialist['salonName']?.toString() ?? widget.specialist['SalonName']?.toString();
    final sId = widget.specialist['salonId']?.toString() ?? widget.specialist['SalonId']?.toString();
    final wh = widget.specialist['workingHours']?.toString() ?? widget.specialist['WorkingHours']?.toString() ?? '';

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

  String _getWeekdayName(DateTime date) {
    final lang = _currentLang;
    if (lang == 'hy') {
      const hy = ['ԵՐԿ', 'ԵՐՔ', 'ՉՈՐ', 'ՀՆԳ', 'ՈՒՐ', 'ՇԲԹ', 'ԿԻՐ'];
      return hy[date.weekday - 1];
    } else if (lang == 'ru') {
      const ru = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];
      return ru[date.weekday - 1];
    }
    const en = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    return en[date.weekday - 1];
  }

  Future<void> _loadSpecialistBookings() async {
    if (_isLoadingBookings) return;
    setState(() {
      _isLoadingBookings = true;
    });

    try {
      final specId = widget.specialist['id']?.toString() ?? widget.specialist['Id']?.toString() ?? '';
      final activeWorkplace = _workplaces.isNotEmpty
          ? _workplaces[_selectedWorkplaceIndex.clamp(0, _workplaces.length - 1)]
          : null;
      final salonId = activeWorkplace?['salonId']?.toString() ?? widget.specialist['salonId']?.toString() ?? widget.specialist['SalonId']?.toString();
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
    if (rawDuration == null) return 40;
    if (rawDuration is int) return rawDuration;
    if (rawDuration is double) return rawDuration.toInt();

    final str = rawDuration.toString().trim();
    if (str.isEmpty) return 40;

    final directInt = int.tryParse(str);
    if (directInt != null) return directInt;

    final minMatch = RegExp(r'(\d+)\s*(?:min|mins|m)', caseSensitive: false).firstMatch(str);
    if (minMatch != null) {
      return int.parse(minMatch.group(1)!);
    }

    final hourMatch = RegExp(r'(\d+(?:\.\d+)?)\s*(?:hour|hours|h)', caseSensitive: false).firstMatch(str);
    if (hourMatch != null) {
      final hours = double.parse(hourMatch.group(1)!);
      return (hours * 60).round();
    }

    final digitsOnly = str.replaceAll(RegExp(r'[^\d]'), '');
    if (digitsOnly.isNotEmpty) {
      return int.tryParse(digitsOnly) ?? 40;
    }

    return 40;
  }

  List<String> get _timeSlots {
    final rawDuration = _selectedService['durationMinutes'] ??
                        _selectedService['DurationMinutes'] ??
                        _selectedService['duration'] ??
                        _selectedService['Duration'];
    final duration = _parseDurationMinutes(rawDuration);
    
    String startStr = '09:00';
    String endStr = '18:00';

    final activeWorkplace = _workplaces.isNotEmpty
        ? _workplaces[_selectedWorkplaceIndex.clamp(0, _workplaces.length - 1)]
        : null;
    final wh = activeWorkplace?['workingHours'] ?? widget.specialist['workingHours'] ?? widget.specialist['WorkingHours'];
    if (wh != null && wh.toString().isNotEmpty) {
      final regExp = RegExp(r'(\d{1,2}:\d{2})\s*(?:-|to)\s*(\d{1,2}:\d{2})', caseSensitive: false);
      final match = regExp.firstMatch(wh.toString());
      if (match != null) {
        startStr = match.group(1)!;
        endStr = match.group(2)!;
      }
    }
    
    int startHour = 9;
    int startMinute = 0;
    try {
      final startParts = startStr.split(':');
      startHour = int.parse(startParts[0]);
      startMinute = int.parse(startParts[1]);
    } catch (_) {}
    
    int endHour = 18;
    int endMinute = 0;
    try {
      final endParts = endStr.split(':');
      endHour = int.parse(endParts[0]);
      endMinute = int.parse(endParts[1]);
    } catch (_) {}
    
    final startTotalMinutes = startHour * 60 + startMinute;
    final endTotalMinutes = endHour * 60 + endMinute;
    
    final List<String> slots = [];
    int currentMinutes = startTotalMinutes;
    
    while (currentMinutes + duration <= endTotalMinutes) {
      final slotStart = currentMinutes;
      final slotEnd = currentMinutes + duration;
      
      final sh = slotStart ~/ 60;
      final sm = slotStart % 60;
      final eh = slotEnd ~/ 60;
      final em = slotEnd % 60;
      
      final startSlotStr = '${sh.toString().padLeft(2, '0')}:${sm.toString().padLeft(2, '0')}';
      final endSlotStr = '${eh.toString().padLeft(2, '0')}:${em.toString().padLeft(2, '0')}';
      
      slots.add('$startSlotStr-$endSlotStr');
      currentMinutes = slotEnd + 5;
    }
    
    return slots;
  }

  bool _isTimeSlotAvailableForDate(String slot, DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(date.year, date.month, date.day);
    
    if (targetDay.isBefore(today)) return false;
    
    // Check if slot is in the past for today
    if (targetDay.year == today.year && targetDay.month == today.month && targetDay.day == today.day) {
      try {
        final parts = slot.split('-');
        final startPart = parts[0].trim();
        final timeParts = startPart.split(':');
        final startHour = int.parse(timeParts[0]);
        final startMinute = int.parse(timeParts[1]);
        
        if (startHour < now.hour) return false;
        if (startHour == now.hour && startMinute <= now.minute) return false;
      } catch (_) {}
    }

    // Check if slot overlaps with any existing booking for this specialist on this date
    final slotRange = TimeRange.parse(slot);
    if (slotRange != null) {
      final dayBookings = _specialistBookings.where((booking) {
        final bDate = booking.bookingDate.toLocal();
        return bDate.year == targetDay.year &&
               bDate.month == targetDay.month &&
               bDate.day == targetDay.day;
      }).toList();

      for (final b in dayBookings) {
        final bRange = TimeRange.parse(b.timeSlot);
        if (bRange != null) {
          final isSafe = (slotRange.endMinutes <= bRange.startMinutes) || (slotRange.startMinutes >= bRange.endMinutes);
          if (!isSafe) {
            return false; // Occupied / Booked slot for specialist
          }
        }
      }

      // Check salon-wide shared resource bookings (e.g. Pedicure chair / ոտնահարդարում)
      final selectedServiceName = (_selectedService['name'] ?? _selectedService['titleHy'] ?? _selectedService['titleEn'] ?? '').toString().toLowerCase();

      final daySalonBookings = _salonBookings.where((booking) {
        final bDate = booking.bookingDate.toLocal();
        return bDate.year == targetDay.year &&
               bDate.month == targetDay.month &&
               bDate.day == targetDay.day;
      }).toList();

      for (final b in daySalonBookings) {
        final bServiceName = b.serviceName.toLowerCase();
        // Check if the service uses shared salon equipment/chairs (e.g. pedicure / ոտնահարդարում)
        final isSameSharedResourceService = (selectedServiceName.contains('ոտնահարդար') && bServiceName.contains('ոտնահարդար')) ||
                                            (selectedServiceName.contains('pedicure') && bServiceName.contains('pedicure')) ||
                                            (selectedServiceName.isNotEmpty && selectedServiceName == bServiceName);

        if (isSameSharedResourceService) {
          final bRange = TimeRange.parse(b.timeSlot);
          if (bRange != null) {
            final isSafe = (slotRange.endMinutes <= bRange.startMinutes) || (slotRange.startMinutes >= bRange.endMinutes);
            if (!isSafe) {
              return false; // Shared salon resource (e.g. pedicure chair) is occupied during overlapping interval
            }
          }
        }
      }
    }

    return true;
  }

  @override
  void initState() {
    super.initState();
    final rawServicesJson = widget.specialist['servicesJson'] ?? widget.specialist['ServicesJson'];
    if (rawServicesJson != null && rawServicesJson.toString().trim().isNotEmpty && rawServicesJson.toString() != '[]') {
      try {
        final decoded = List<Map<String, dynamic>>.from(jsonDecode(rawServicesJson.toString()));
        _availableServices = decoded;
      } catch (_) {}
    } else if (widget.specialist['services'] is List) {
      _availableServices = List<Map<String, dynamic>>.from(widget.specialist['services']);
    }
    _selectedService = widget.specialist['selectedService'] ?? (_availableServices.isNotEmpty ? _availableServices[0] : {});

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

    // Load actual bookings
    _loadSpecialistBookings();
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
                                color: AppColors.primary.withOpacity(0.3),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : (isPast
                              ? []
                              : [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.03),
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

  double _parsePrice(dynamic rawPrice) {
    if (rawPrice == null) return 0.0;
    if (rawPrice is num) return rawPrice.toDouble();
    final str = rawPrice.toString();
    final cleanStr = str.replaceAll(',', '').replaceAll(RegExp(r'[^\d.]'), '');
    return double.tryParse(cleanStr) ?? 0.0;
  }

  void _onConfirmBooking() async {
    if (_selectedTimeIndex < 0 || _selectedTimeIndex >= _timeSlots.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Խնդրում ենք ընտրել ժամը')),
      );
      return;
    }

    final selectedDateObj = _dates[_selectedDateIndex];
    final selectedDate = selectedDateObj['date'] as DateTime;
    final selectedTimeStr = _timeSlots[_selectedTimeIndex];

    if (!_isTimeSlotAvailableForDate(selectedTimeStr, selectedDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Այս ժամը զբաղված է')),
      );
      return;
    }

    setState(() {
      _isBooking = true;
    });

    try {
      final rawSpecId = widget.specialist['id']?.toString() ?? widget.specialist['Id']?.toString() ?? '';
      String specId = rawSpecId;
      final isGuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(specId);
      if (!isGuid) {
        specId = '00000000-0000-0000-0000-000000000001';
      }

      final hyTitle = _getLocalizedField(_selectedService, 'titleHy');
      final serviceName = hyTitle.isNotEmpty
          ? hyTitle
          : (_selectedService['titleEn'] ?? _selectedService['titleHy'] ?? _selectedService['name'] ?? 'Ծառայություն').toString();
      
      final price = _parsePrice(_selectedService['price'] ?? _selectedService['Price']);
      final rawDur = _selectedService['durationMinutes'] ?? _selectedService['DurationMinutes'] ?? _selectedService['duration'] ?? _selectedService['Duration'];
      final duration = _parseDurationMinutes(rawDur);

      final activeWorkplace = _workplaces.isNotEmpty
          ? _workplaces[_selectedWorkplaceIndex.clamp(0, _workplaces.length - 1)]
          : null;

      String? salonId = activeWorkplace?['salonId']?.toString() ?? widget.specialist['salonId']?.toString() ?? widget.specialist['SalonId']?.toString();
      if (salonId != null && salonId.isNotEmpty) {
        final isSalonGuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(salonId);
        if (!isSalonGuid) salonId = null;
      } else {
        salonId = null;
      }
      final locSalonName = _getLocalizedField(widget.specialist, 'salonName');
      final salonName = activeWorkplace?['salonName']?.toString() ??
          (locSalonName.isNotEmpty
              ? locSalonName
              : (widget.specialist['salonName']?.toString() ?? widget.specialist['SalonName']?.toString() ?? 'Անհատ'));
      final specName = _getLocalizedField(widget.specialist, 'name').isNotEmpty
          ? _getLocalizedField(widget.specialist, 'name')
          : (widget.specialist['name']?.toString() ?? 'Specialist');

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
                _t('bookingSuccess') ?? 'Ամրագրումը հաջողությամբ կատարվել է',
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
    String name = _getLocalizedField(widget.specialist, 'name');
    if (name.isEmpty) name = widget.specialist['name']?.toString() ?? 'Anna Harutyunyan';

    String jobTitleStr = _getLocalizedField(widget.specialist, 'jobTitle');
    if (jobTitleStr.isEmpty) jobTitleStr = widget.specialist['jobTitle']?.toString() ?? 'Hair stylist';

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
                          const SizedBox(width: 8),
                          AnimatedBuilder(
                            animation: FavoritesService.instance,
                            builder: (context, _) {
                              final isFav = FavoritesService.instance.isSpecialistFavorite(widget.specialist['id'].toString());
                              return IconButton(
                                icon: Icon(
                                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  color: isFav ? Colors.red : Colors.grey[400],
                                  size: 24,
                                ),
                                onPressed: () => FavoritesService.instance.toggleSpecialistFavorite(widget.specialist['id'].toString()),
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
                  onPressed: _isBooking ? null : _onConfirmBooking,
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
                      child: _isBooking
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              _t('continueBtn') ?? 'Շարունակել',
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

  void _showManageServicesModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _t('manageServices'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: AppColors.textPrimary),
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          _showAddEditServiceDialog(null, null, () {
                            setModalState(() {});
                            setState(() {});
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        icon: const Icon(Icons.add_rounded, color: Colors.white, size: 18),
                        label: Text(_t('addService'), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Expanded(
                    child: _availableServices.isEmpty
                        ? Center(
                            child: Text(
                              'Ծառայություններ չկան',
                              style: TextStyle(color: Colors.grey[600], fontSize: 13),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _availableServices.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final service = _availableServices[index];
                              final title = _getLocalizedField(service, 'titleHy').isNotEmpty
                                  ? _getLocalizedField(service, 'titleHy')
                                  : (service['titleEn'] ?? service['titleHy'] ?? 'Service');

                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.grey[50],
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: const Color(0xFFF0EFF5)),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            title,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${service['price']} • ${service['duration']}',
                                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_rounded, color: AppColors.primary, size: 20),
                                      onPressed: () {
                                        _showAddEditServiceDialog(service, index, () {
                                          setModalState(() {});
                                          setState(() {});
                                        });
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                                      onPressed: () {
                                        _confirmDeleteService(index, () {
                                          setModalState(() {});
                                          setState(() {});
                                        });
                                      },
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
  }

  void _showAddEditServiceDialog(Map<String, dynamic>? existingService, int? index, VoidCallback onUpdate) {
    final titleHyCtrl = TextEditingController(text: existingService?['titleHy'] ?? '');
    final titleEnCtrl = TextEditingController(text: existingService?['titleEn'] ?? '');
    final titleRuCtrl = TextEditingController(text: existingService?['titleRu'] ?? '');
    final priceCtrl = TextEditingController(text: existingService?['price'] ?? '');
    final durationCtrl = TextEditingController(text: existingService?['duration'] ?? '');

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            existingService == null ? _t('addService') : _t('editService'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleHyCtrl,
                  decoration: InputDecoration(
                    labelText: _t('serviceNameHy'),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleEnCtrl,
                  decoration: InputDecoration(
                    labelText: _t('serviceNameEn'),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleRuCtrl,
                  decoration: InputDecoration(
                    labelText: _t('serviceNameRu'),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceCtrl,
                  decoration: InputDecoration(
                    labelText: _t('servicePrice'),
                    hintText: '8,000',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: durationCtrl,
                  decoration: InputDecoration(
                    labelText: _t('serviceDuration'),
                    hintText: '60 min',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_t('cancel'), style: const TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                final hyName = titleHyCtrl.text.trim();
                final enName = titleEnCtrl.text.trim();
                final ruName = titleRuCtrl.text.trim();
                final priceStr = priceCtrl.text.trim();
                final durationStr = durationCtrl.text.trim();

                if (hyName.isEmpty && enName.isEmpty) return;

                final serviceMap = {
                  'titleHy': hyName.isNotEmpty ? hyName : (enName.isNotEmpty ? enName : 'Ծառայություն'),
                  'titleEn': enName.isNotEmpty ? enName : hyName,
                  'titleRu': ruName.isNotEmpty ? ruName : hyName,
                  'price': priceStr.isNotEmpty ? (priceStr.startsWith('AMD') ? priceStr : 'AMD $priceStr') : 'AMD 5,000',
                  'duration': durationStr.isNotEmpty ? durationStr : '60 min',
                };

                if (index != null && index >= 0 && index < _availableServices.length) {
                  _availableServices[index] = serviceMap;
                } else {
                  _availableServices.add(serviceMap);
                }

                _selectedService = serviceMap;
                onUpdate();
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(_t('save'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    ).then((_) {
      titleHyCtrl.dispose();
      titleEnCtrl.dispose();
      titleRuCtrl.dispose();
      priceCtrl.dispose();
      durationCtrl.dispose();
    });
  }

  void _confirmDeleteService(int index, VoidCallback onUpdate) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('deleteService'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: Text(_t('deleteConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_t('cancel'), style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              if (index >= 0 && index < _availableServices.length) {
                _availableServices.removeAt(index);
                if (_availableServices.isNotEmpty) {
                  _selectedService = _availableServices[0];
                } else {
                  _selectedService = {
                    'titleHy': 'Ծառայություն',
                    'titleEn': 'Service',
                    'titleRu': 'Услуга',
                    'price': 'AMD 0',
                    'duration': '—',
                  };
                }
                onUpdate();
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(_t('deleteService'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

class TimeRange {
  final int startMinutes;
  final int endMinutes;

  const TimeRange(this.startMinutes, this.endMinutes);

  static TimeRange? parse(String slot) {
    try {
      final parts = slot.split('-');
      if (parts.length != 2) return null;

      final startParts = parts[0].trim().split(':');
      final endParts = parts[1].trim().split(':');

      final startH = int.parse(startParts[0]);
      final startM = int.parse(startParts[1]);
      final endH = int.parse(endParts[0]);
      final endM = int.parse(endParts[1]);

      return TimeRange(startH * 60 + startM, endH * 60 + endM);
    } catch (_) {
      return null;
    }
  }

  bool overlaps(TimeRange other) {
    final maxStart = startMinutes > other.startMinutes ? startMinutes : other.startMinutes;
    final minEnd = endMinutes < other.endMinutes ? endMinutes : other.endMinutes;
    return maxStart < minEnd;
  }
}
