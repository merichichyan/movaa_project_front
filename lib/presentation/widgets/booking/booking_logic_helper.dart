import '../../../features/home/data/models/booking_model.dart';

class TimeRange {
  final int startMinutes;
  final int endMinutes;

  const TimeRange(this.startMinutes, this.endMinutes);

  static TimeRange? parse(String slot) {
    try {
      final normalized = slot.replaceAll('–', '-').replaceAll('—', '-');
      final parts = normalized.split('-');
      if (parts.length == 2) {
        final startParts = parts[0].trim().split(':');
        final endParts = parts[1].trim().split(':');

        final startH = int.parse(startParts[0]);
        final startM = int.parse(startParts[1]);
        final endH = int.parse(endParts[0]);
        final endM = int.parse(endParts[1]);

        return TimeRange(startH * 60 + startM, endH * 60 + endM);
      } else if (parts.length == 1) {
        final startParts = parts[0].trim().split(':');
        if (startParts.length == 2) {
          final startH = int.parse(startParts[0]);
          final startM = int.parse(startParts[1]);
          final startMin = startH * 60 + startM;
          return TimeRange(startMin, startMin + 40);
        }
      }
      return null;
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

class BookingValidationResult {
  final bool isValid;
  final String? errorMessage;

  const BookingValidationResult({required this.isValid, this.errorMessage});
}

class BookingLogicHelper {
  static int parseDurationMinutes(dynamic rawDuration) {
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

  static double parsePrice(dynamic rawPrice) {
    if (rawPrice == null) return 0.0;
    if (rawPrice is num) return rawPrice.toDouble();
    final str = rawPrice.toString().replaceAll(',', '');
    final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(str);
    if (match != null) {
      return double.tryParse(match.group(1)!) ?? 0.0;
    }
    return 0.0;
  }

  static List<String> generateDynamicTimeSlots({
    required int durationMinutes,
    String? workingHours,
  }) {
    String startStr = '09:00';
    String endStr = '18:00';

    if (workingHours != null && workingHours.isNotEmpty) {
      final regExp = RegExp(r'(\d{1,2}:\d{2})\s*(?:-|to)\s*(\d{1,2}:\d{2})', caseSensitive: false);
      final match = regExp.firstMatch(workingHours);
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
    final dur = durationMinutes > 0 ? durationMinutes : 40;

    while (currentMinutes + dur <= endTotalMinutes) {
      final slotStart = currentMinutes;
      final slotEnd = currentMinutes + dur;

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

  static bool isSlotOccupied({
    required String timeSlot,
    required DateTime date,
    required String? specialistId,
    String? specialistName,
    required List<BookingModel> specialistBookings,
    List<BookingModel> salonBookings = const [],
    String? selectedServiceName,
    String? excludeBookingId,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(date.year, date.month, date.day);

    if (targetDay.isBefore(today)) return true;

    // Past time slot check for today
    if (targetDay.year == today.year && targetDay.month == today.month && targetDay.day == today.day) {
      try {
        final parts = timeSlot.split('-');
        final startPart = parts[0].trim();
        final timeParts = startPart.split(':');
        final startHour = int.parse(timeParts[0]);
        final startMinute = int.parse(timeParts[1]);

        if (startHour < now.hour) return true;
        if (startHour == now.hour && startMinute <= now.minute) return true;
      } catch (_) {}
    }

    final slotRange = TimeRange.parse(timeSlot);
    if (slotRange == null) return true;

    // Check specialist bookings
    final daySpecBookings = specialistBookings.where((b) {
      if (excludeBookingId != null && b.id == excludeBookingId) return false;
      if (b.status == 'Cancelled') return false;
      final bDate = b.bookingDate.toLocal();
      final isSameDay = bDate.year == targetDay.year &&
          bDate.month == targetDay.month &&
          bDate.day == targetDay.day;

      if (!isSameDay) return false;

      // Filter by specialist ID or name match if provided
      if (specialistId != null && specialistId.isNotEmpty && b.specialistId.isNotEmpty) {
        if (b.specialistId != specialistId) return false;
      } else if (specialistName != null && specialistName.isNotEmpty && b.specialistName.isNotEmpty) {
        if (b.specialistName.toLowerCase() != specialistName.toLowerCase()) return false;
      }
      return true;
    }).toList();

    const int breakGapMinutes = 5;

    for (final b in daySpecBookings) {
      final bRange = TimeRange.parse(b.timeSlot);
      if (bRange != null) {
        final isSafe = (slotRange.endMinutes + breakGapMinutes <= bRange.startMinutes) ||
            (slotRange.startMinutes >= bRange.endMinutes + breakGapMinutes);
        if (!isSafe) {
          return true; // Occupied
        }
      }
    }

    // Check salon shared resource bookings
    if (salonBookings.isNotEmpty && selectedServiceName != null && selectedServiceName.isNotEmpty) {
      final targetServLower = selectedServiceName.toLowerCase();
      final daySalonBookings = salonBookings.where((b) {
        if (excludeBookingId != null && b.id == excludeBookingId) return false;
        if (b.status == 'Cancelled') return false;
        final bDate = b.bookingDate.toLocal();
        return bDate.year == targetDay.year &&
            bDate.month == targetDay.month &&
            bDate.day == targetDay.day;
      }).toList();

      for (final b in daySalonBookings) {
        final bServiceName = b.serviceName.toLowerCase();
        final isSharedResource = (targetServLower.contains('ոտնահարդար') && bServiceName.contains('ոտնահարդար')) ||
            (targetServLower.contains('pedicure') && bServiceName.contains('pedicure')) ||
            (targetServLower == bServiceName);

        if (isSharedResource) {
          final bRange = TimeRange.parse(b.timeSlot);
          if (bRange != null) {
            final isSafe = (slotRange.endMinutes + breakGapMinutes <= bRange.startMinutes) ||
                (slotRange.startMinutes >= bRange.endMinutes + breakGapMinutes);
            if (!isSafe) {
              return true; // Occupied
            }
          }
        }
      }
    }

    return false;
  }

  static BookingValidationResult validateBookingData({
    required List<Map<String, dynamic>> services,
    required Map<String, dynamic>? selectedService,
    required DateTime? selectedDate,
    required String? timeSlot,
    required String? specialistId,
    required String? specialistName,
    required List<BookingModel> existingBookings,
    List<BookingModel> salonBookings = const [],
    String? excludeBookingId,
  }) {
    if (services.isEmpty) {
      return const BookingValidationResult(
        isValid: false,
        errorMessage: 'Մասնագետը չունի ավելացված ծառայություններ: Ամրագրումն անհնար է:',
      );
    }

    if (selectedService == null || selectedService.isEmpty) {
      return const BookingValidationResult(
        isValid: false,
        errorMessage: 'Խնդրում ենք ընտրել ծառայությունը:',
      );
    }

    if (selectedDate == null) {
      return const BookingValidationResult(
        isValid: false,
        errorMessage: 'Խնդրում ենք ընտրել ամսաթիվը:',
      );
    }

    if (timeSlot == null || timeSlot.trim().isEmpty) {
      return const BookingValidationResult(
        isValid: false,
        errorMessage: 'Խնդրում ենք ընտրել ժամը:',
      );
    }

    final serviceName = (selectedService['name'] ??
            selectedService['titleHy'] ??
            selectedService['titleEn'] ??
            selectedService['title'] ??
            '')
        .toString();

    final occupied = isSlotOccupied(
      timeSlot: timeSlot,
      date: selectedDate,
      specialistId: specialistId,
      specialistName: specialistName,
      specialistBookings: existingBookings,
      salonBookings: salonBookings,
      selectedServiceName: serviceName,
      excludeBookingId: excludeBookingId,
    );

    if (occupied) {
      return BookingValidationResult(
        isValid: false,
        errorMessage: 'Ընտրված ժամը ($timeSlot) զբաղված է: Խնդրում ենք ընտրել ազատ ժամ:',
      );
    }

    return const BookingValidationResult(isValid: true);
  }
}
