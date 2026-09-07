import 'package:flutter/material.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../features/home/data/models/booking_model.dart';
import 'booking_logic_helper.dart';

class BookingSelectionData {
  final Map<String, dynamic>? selectedService;
  final String serviceName;
  final double price;
  final int durationMinutes;
  final DateTime selectedDate;
  final String? selectedTimeSlot;
  final bool isSlotOccupied;
  final bool isValid;
  final String? validationError;

  const BookingSelectionData({
    required this.selectedService,
    required this.serviceName,
    required this.price,
    required this.durationMinutes,
    required this.selectedDate,
    required this.selectedTimeSlot,
    required this.isSlotOccupied,
    required this.isValid,
    this.validationError,
  });
}

class UnifiedBookingSelectorWidget extends StatefulWidget {
  final List<Map<String, dynamic>> services;
  final Map<String, dynamic>? initialSelectedService;
  final DateTime? initialSelectedDate;
  final String? initialSelectedTimeSlot;
  final String? specialistId;
  final String? specialistName;
  final String? workingHours;
  final List<BookingModel> specialistBookings;
  final List<BookingModel> salonBookings;
  final String? excludeBookingId;
  final ValueChanged<BookingSelectionData> onSelectionChanged;

  const UnifiedBookingSelectorWidget({
    super.key,
    required this.services,
    this.initialSelectedService,
    this.initialSelectedDate,
    this.initialSelectedTimeSlot,
    this.specialistId,
    this.specialistName,
    this.workingHours,
    required this.specialistBookings,
    this.salonBookings = const [],
    this.excludeBookingId,
    required this.onSelectionChanged,
  });

  @override
  State<UnifiedBookingSelectorWidget> createState() =>
      _UnifiedBookingSelectorWidgetState();
}

class _UnifiedBookingSelectorWidgetState
    extends State<UnifiedBookingSelectorWidget> {
  Map<String, dynamic>? _selectedService;
  late DateTime _selectedDate;
  String? _selectedTimeSlot;

  String _tr(String hy, String en, String ru) {
    final lang = LanguageController.instance.currentLanguageCode;
    if (lang == 'en') return en;
    if (lang == 'ru') return ru;
    return hy;
  }

  bool _isSameService(Map<String, dynamic>? a, Map<String, dynamic>? b) {
    if (a == null || b == null) return a == b;
    if (identical(a, b)) return true;
    final idA = (a['id'] ?? a['Id'])?.toString();
    final idB = (b['id'] ?? b['Id'])?.toString();
    if (idA != null && idB != null && idA.isNotEmpty && idB.isNotEmpty) {
      return idA == idB;
    }
    final nameA = (a['name'] ?? a['titleHy'] ?? a['titleEn'] ?? a['title'] ?? '').toString();
    final nameB = (b['name'] ?? b['titleHy'] ?? b['titleEn'] ?? b['title'] ?? '').toString();
    return nameA.isNotEmpty && nameA == nameB;
  }

  @override
  void initState() {
    super.initState();
    _initDefaults();
  }

  void _initDefaults() {
    if (widget.services.isNotEmpty) {
      final match = widget.services.cast<Map<String, dynamic>?>().firstWhere(
        (s) => _isSameService(s, widget.initialSelectedService),
        orElse: () => null,
      );
      _selectedService = match ?? widget.initialSelectedService ?? widget.services.first;
    } else {
      _selectedService = null;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (widget.initialSelectedDate != null &&
        !widget.initialSelectedDate!.isBefore(today)) {
      _selectedDate = DateTime(
        widget.initialSelectedDate!.year,
        widget.initialSelectedDate!.month,
        widget.initialSelectedDate!.day,
      );
    } else {
      _selectedDate = today;
    }

    _selectedTimeSlot = widget.initialSelectedTimeSlot;
    
    // Defer initial notification to after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notifyParent();
    });
  }

  @override
  void didUpdateWidget(covariant UnifiedBookingSelectorWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    bool shouldNotify = false;

    if (oldWidget.specialistId != widget.specialistId) {
      // Specialist changed -> reset service & time slot
      if (widget.services.isNotEmpty) {
        _selectedService = widget.services.first;
      } else {
        _selectedService = null;
      }
      _selectedTimeSlot = null;
      shouldNotify = true;
    } else if (widget.services.isNotEmpty) {
      // Specialist didn't change: match selected service by content
      final match = widget.services.cast<Map<String, dynamic>?>().firstWhere(
        (s) => _isSameService(s, _selectedService),
        orElse: () => null,
      );
      if (match != null) {
        _selectedService = match;
      } else if (_selectedService == null) {
        _selectedService = widget.services.first;
        shouldNotify = true;
      }
    }

    if (oldWidget.specialistBookings != widget.specialistBookings ||
        oldWidget.salonBookings != widget.salonBookings) {
      shouldNotify = true;
    }

    if (shouldNotify) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _notifyParent();
      });
    }
  }

  void _notifyParent() {
    if (!mounted) return;

    if (_selectedService == null || widget.services.isEmpty) {
      widget.onSelectionChanged(BookingSelectionData(
        selectedService: null,
        serviceName: '',
        price: 0,
        durationMinutes: 40,
        selectedDate: _selectedDate,
        selectedTimeSlot: null,
        isSlotOccupied: false,
        isValid: false,
        validationError: _tr(
          'Մասնագետը չունի ավելացված ծառայություններ',
          'Specialist has no services',
          'У специалиста нет услуг',
        ),
      ));
      return;
    }

    final langCode = LanguageController.instance.currentLanguageCode;
    final serviceName = AppDictionary.getLocalizedText(
      _selectedService,
      baseKey: 'title',
      langCode: langCode,
      fallback: (_selectedService!['name'] ?? _selectedService!['serviceName'] ?? _selectedService!['title'] ?? 'Ծառայություն').toString(),
    );

    final price = BookingLogicHelper.parsePrice(
      _selectedService!['price'] ?? _selectedService!['Price'] ?? _selectedService!['priceValue'] ?? _selectedService!['cost'],
    );
    final rawDur = _selectedService!['durationMinutes'] ??
        _selectedService!['DurationMinutes'] ??
        _selectedService!['duration'] ??
        _selectedService!['Duration'] ??
        _selectedService!['durationMin'];
    final durationMinutes = BookingLogicHelper.parseDurationMinutes(rawDur);

    final validation = BookingLogicHelper.validateBookingData(
      services: widget.services,
      selectedService: _selectedService,
      selectedDate: _selectedDate,
      timeSlot: _selectedTimeSlot,
      specialistId: widget.specialistId,
      specialistName: widget.specialistName,
      existingBookings: widget.specialistBookings,
      salonBookings: widget.salonBookings,
      excludeBookingId: widget.excludeBookingId,
    );

    final isOccupied = _selectedTimeSlot != null &&
        BookingLogicHelper.isSlotOccupied(
          timeSlot: _selectedTimeSlot!,
          date: _selectedDate,
          specialistId: widget.specialistId,
          specialistName: widget.specialistName,
          specialistBookings: widget.specialistBookings,
          salonBookings: widget.salonBookings,
          selectedServiceName: serviceName,
          excludeBookingId: widget.excludeBookingId,
        );

    widget.onSelectionChanged(BookingSelectionData(
      selectedService: _selectedService,
      serviceName: serviceName,
      price: price,
      durationMinutes: durationMinutes,
      selectedDate: _selectedDate,
      selectedTimeSlot: _selectedTimeSlot,
      isSlotOccupied: isOccupied,
      isValid: validation.isValid,
      validationError: validation.errorMessage,
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.services.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFCD34D)),
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                size: 24, color: Color(0xFFD97706)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _tr(
                  'Տվյալ մասնագետի համար ծառայություններ ավելացված չեն: Ամրագրումն անհնար է:',
                  'No services added for this specialist. Booking is unavailable.',
                  'Для этого специалиста нет добавленных услуг. Запись недоступна.',
                ),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFB45309),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final rawDur = _selectedService?['durationMinutes'] ??
        _selectedService?['DurationMinutes'] ??
        _selectedService?['duration'] ??
        _selectedService?['Duration'];
    final duration = BookingLogicHelper.parseDurationMinutes(rawDur);

    final dynamicSlots = BookingLogicHelper.generateDynamicTimeSlots(
      durationMinutes: duration,
      workingHours: widget.workingHours,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. SERVICE SELECTION CHIPS
        Text(
          _tr('Ծառայություն *', 'Service *', 'Услуга *'),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: widget.services.map((srv) {
            final langCode = LanguageController.instance.currentLanguageCode;
            final name = AppDictionary.getLocalizedText(
              srv,
              baseKey: 'title',
              langCode: langCode,
              fallback: (srv['name'] ?? srv['serviceName'] ?? srv['title'] ?? 'Service').toString(),
            );
            final pr = BookingLogicHelper.parsePrice(
                srv['price'] ?? srv['Price'] ?? srv['priceValue'] ?? srv['cost']);
            final dur = BookingLogicHelper.parseDurationMinutes(
                srv['durationMinutes'] ??
                    srv['DurationMinutes'] ??
                    srv['duration'] ??
                    srv['Duration'] ??
                    srv['durationMin']);

            final isSelected = _isSameService(_selectedService, srv);

            return ChoiceChip(
              label: Text(
                '$name (${dur}ր • ${pr.toInt()}֏)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                      isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : const Color(0xFF374151),
                ),
              ),
              selected: isSelected,
              selectedColor: const Color(0xFF6E4AFF),
              backgroundColor: const Color(0xFFF3F4F6),
              elevation: isSelected ? 2 : 0,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedService = srv;
                    _selectedTimeSlot = null; // Reset time slot on service change
                  });
                  _notifyParent();
                }
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // 2. DATE SELECTION
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _tr('Ամսաթիվ *', 'Date *', 'Дата *'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Color(0xFF374151),
                    ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () async {
                      final now = DateTime.now();
                      final today = DateTime(now.year, now.month, now.day);
                      final initial = _selectedDate.isBefore(today)
                          ? today
                          : _selectedDate;
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: initial,
                        firstDate: today,
                        lastDate: today.add(const Duration(days: 180)),
                      );
                      if (picked != null) {
                        setState(() {
                          _selectedDate =
                              DateTime(picked.year, picked.month, picked.day);
                          _selectedTimeSlot = null; // Reset time slot on date change
                        });
                        _notifyParent();
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                        border:
                            Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded,
                              size: 16, color: Color(0xFF6E4AFF)),
                          const SizedBox(width: 8),
                          Text(
                            '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 3. TIME SLOT SELECTION CHIPS
        Text(
          _tr('Ազատ Ժամեր *', 'Available Time Slots *', 'Свободное время *'),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 8),
        dynamicSlots.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  _tr(
                    'Այս ամսաթվին ազատ ժամեր չկան',
                    'No available time slots for this date',
                    'Нет свободного времени на эту дату',
                  ),
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              )
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: dynamicSlots.map((slot) {
                  final serviceName = (_selectedService?['name'] ??
                          _selectedService?['titleHy'] ??
                          _selectedService?['titleEn'] ??
                          '')
                      .toString();

                  final isOccupied = BookingLogicHelper.isSlotOccupied(
                    timeSlot: slot,
                    date: _selectedDate,
                    specialistId: widget.specialistId,
                    specialistName: widget.specialistName,
                    specialistBookings: widget.specialistBookings,
                    salonBookings: widget.salonBookings,
                    selectedServiceName: serviceName,
                    excludeBookingId: widget.excludeBookingId,
                  );

                  final isSelected = _selectedTimeSlot == slot;

                  return InkWell(
                    onTap: isOccupied
                        ? null
                        : () {
                            setState(() {
                              _selectedTimeSlot = slot;
                            });
                            _notifyParent();
                          },
                    borderRadius: BorderRadius.circular(10),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF6E4AFF)
                            : (isOccupied
                                ? const Color(0xFFF3F4F6)
                                : const Color(0xFFF9FAFB)),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF6E4AFF)
                              : (isOccupied
                                  ? const Color(0xFFE5E7EB)
                                  : const Color(0xFFD1D5DB)),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            slot,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : (isOccupied
                                      ? const Color(0xFF9CA3AF)
                                      : const Color(0xFF1F2937)),
                              decoration: isOccupied
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isOccupied ? '🔴' : '🟢',
                            style: const TextStyle(fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
      ],
    );
  }
}
