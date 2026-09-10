import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/l10n/language_model.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/auth_token_service.dart';
import '../../../features/home/data/datasources/booking_remote_datasource.dart';
import '../../../features/home/data/datasources/home_remote_datasource.dart';
import '../../../features/home/data/models/booking_model.dart';
import '../../../features/home/data/models/specialist_model.dart';
import '../../widgets/booking/booking_logic_helper.dart';
import '../../widgets/booking/unified_booking_selector.dart';
import '../specialists/specialist_details_page.dart';

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({super.key});

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage> {
  bool _isLoading = true;
  List<BookingModel> _bookings = [];
  int _selectedTab =
      0; // 0: All, 1: Today, 2: Upcoming, 3: Completed, 4: Cancelled
  String _sortBy = 'date_asc'; // 'date_asc', 'date_desc', 'price_desc'
  bool _isSpecialist = false;
  bool _isSalon = false;
  String? _mySalonId;
  String? _mySalonName;
  List<Map<String, dynamic>> _branches = [];
  List<Map<String, dynamic>> _salonSpecialists = [];
  String _selectedBranchFilter = 'all'; // 'all' or branchId / branchName
  String _selectedSpecialistFilter =
      'all'; // 'all' or specific specialistId / specialistName
  String _selectedDateRangeFilter = 'all'; // 'all', 'today', 'week', 'months3'
  final Map<String, Map<String, String>> _customClientInfo = {};

  @override
  void initState() {
    super.initState();
    LanguageController.instance.addListener(_onLanguageChanged);
    _loadBookingsData();
  }

  @override
  void dispose() {
    LanguageController.instance.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  String _tr(String hy, String en, String ru) {
    final lang = LanguageController.instance.currentLanguageCode;
    if (lang == 'en') return en;
    if (lang == 'ru') return ru;
    return hy;
  }

  Future<void> _loadBookingsData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final userData = await AuthTokenService.getUserData();
      final role = (userData?['role'] ?? '').toString().toLowerCase();
      final isSalonRole = role == 'salon' ||
          role == 'organization' ||
          (userData?['isSalon'] == true);
      final isSpecRole = role == 'specialist' ||
          isSalonRole ||
          (userData?['isSpecialist'] == true);

      _mySalonId = (userData?['salonId'] ??
              userData?['organizationId'] ??
              userData?['id'] ??
              '')
          .toString();
      _mySalonName = (userData?['name'] ??
              userData?['fullName'] ??
              userData?['organizationName'] ??
              userData?['salonName'] ??
              '')
          .toString();
      _isSalon = isSalonRole;

      String specialistId = userData?['specialistId']?.toString() ??
          userData?['id']?.toString() ??
          userData?['userId']?.toString() ??
          '';
      String userEmail =
          (userData?['email'] ?? '').toString().trim().toLowerCase();
      String userPhone =
          (userData?['phone'] ?? '').toString().replaceAll(RegExp(r'\D'), '');
      String userName = (userData?['name'] ?? userData?['fullName'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      // If salon account, fetch salon branches & specialists list
      if (_isSalon && _mySalonId != null && _mySalonId!.isNotEmpty) {
        try {
          final branchRes =
              await sl<DioClient>().get('/salons/$_mySalonId/branches');
          if (branchRes.statusCode == 200 && branchRes.data is List) {
            _branches = List<Map<String, dynamic>>.from(branchRes.data);
          }
        } catch (e) {
          debugPrint('Error fetching salon branches for bookings: $e');
        }

        try {
          final res = await sl<DioClient>().get('/specialists',
              queryParameters: {'salonId': _mySalonId, 'activeOnly': false});
          if (res.statusCode == 200 && res.data is List) {
            _salonSpecialists = List<Map<String, dynamic>>.from(res.data);
          }
        } catch (e) {
          debugPrint('Error fetching salon specialists for bookings: $e');
        }
      }

      SpecialistModel? matchedSpecialist;
      try {
        final specialists = await sl<HomeRemoteDataSource>().getSpecialists();
        for (final sp in specialists) {
          final spPhone = (sp.phone ?? '').replaceAll(RegExp(r'\D'), '');
          final spEmail =
              (sp.rawJson['email'] ?? '').toString().trim().toLowerCase();
          final spName = sp.name.trim().toLowerCase();
          if ((specialistId.isNotEmpty && sp.id == specialistId) ||
              (userEmail.isNotEmpty && spEmail == userEmail) ||
              (userPhone.isNotEmpty &&
                  spPhone.isNotEmpty &&
                  spPhone.contains(userPhone)) ||
              (userName.isNotEmpty && spName == userName)) {
            matchedSpecialist = sp;
            specialistId = sp.id;
            break;
          }
        }
      } catch (e) {
        debugPrint('Error matching specialist in my_bookings_page: $e');
      }

      _isSpecialist = isSpecRole || matchedSpecialist != null;

      List<BookingModel> fetchedBookings = [];

      if (_isSalon && _mySalonId != null && _mySalonId!.isNotEmpty) {
        try {
          fetchedBookings =
              await sl<BookingRemoteDataSource>().getSalonBookings(_mySalonId!);
        } catch (_) {}

        if (fetchedBookings.isEmpty) {
          try {
            final allBookings =
                await sl<BookingRemoteDataSource>().getUserBookings();
            final Map<String, BookingModel> uniqueMap = {};
            final salonNameLower = _mySalonName?.toLowerCase() ?? '';

            for (final b in allBookings) {
              final bSalonId = b.salonId ?? '';
              final bSalonName = (b.salonName ?? '').toLowerCase();

              final matchSalonId =
                  _mySalonId!.isNotEmpty && bSalonId == _mySalonId;
              final matchSalonName = salonNameLower.isNotEmpty &&
                  bSalonName.contains(salonNameLower);

              bool matchSpec = false;
              for (final sp in _salonSpecialists) {
                final spId = (sp['id'] ?? sp['Id'] ?? '').toString();
                final spName =
                    (sp['name'] ?? sp['Name'] ?? '').toString().toLowerCase();
                if ((spId.isNotEmpty && b.specialistId == spId) ||
                    (spName.isNotEmpty &&
                        b.specialistName.toLowerCase() == spName)) {
                  matchSpec = true;
                  break;
                }
              }

              if (matchSalonId || matchSalonName || matchSpec) {
                uniqueMap[b.id] = b;
              }
            }

            fetchedBookings =
                uniqueMap.isNotEmpty ? uniqueMap.values.toList() : allBookings;
          } catch (e) {
            debugPrint('Error fetching fallback salon bookings: $e');
          }
        }
      } else if (_isSpecialist) {
        if (specialistId.isNotEmpty) {
          try {
            fetchedBookings = await sl<BookingRemoteDataSource>()
                .getSpecialistBookings(specialistId);
          } catch (e) {
            debugPrint('Error fetching specialist bookings by ID: $e');
          }
        }

        if (fetchedBookings.isEmpty) {
          try {
            final allBookings =
                await sl<BookingRemoteDataSource>().getUserBookings();
            final filtered = allBookings.where((b) {
              final bSpecId = b.specialistId.trim();
              final bSpecName = b.specialistName.trim().toLowerCase();
              final matchId =
                  specialistId.isNotEmpty && bSpecId == specialistId;
              final matchName = matchedSpecialist != null &&
                  bSpecName == matchedSpecialist.name.trim().toLowerCase();
              final matchUserName =
                  userName.isNotEmpty && bSpecName == userName;
              return matchId || matchName || matchUserName;
            }).toList();

            fetchedBookings = filtered.isNotEmpty ? filtered : allBookings;
          } catch (e) {
            debugPrint('Error fetching fallback specialist bookings: $e');
          }
        }
      } else {
        try {
          fetchedBookings =
              await sl<BookingRemoteDataSource>().getUserBookings();
        } catch (e) {
          debugPrint('Error fetching user bookings: $e');
        }
      }

      if (mounted) {
        setState(() {
          _bookings = fetchedBookings.map((b) {
            final dateKey = '${b.timeSlot}_${b.bookingDate.year}_${b.bookingDate.month}_${b.bookingDate.day}';
            final bPhone = b.userPhone.trim();
            final custom = _customClientInfo[b.id] ??
                (bPhone.isNotEmpty ? _customClientInfo[bPhone] : null) ??
                _customClientInfo[dateKey];

            final cName = custom?['userName']?.trim() ?? '';
            final cPhone = custom?['userPhone']?.trim() ?? '';

            String finalName = b.userName.trim();
            if (finalName.isEmpty && cName.isNotEmpty) {
              finalName = cName;
            }

            String finalPhone = bPhone;
            if (cPhone.isNotEmpty) {
              finalPhone = cPhone;
            }

            if (finalName.isEmpty) {
              finalName = _tr('Հաճախորդ', 'Client', 'Клиент');
            }

            return BookingModel(
              id: b.id,
              specialistId: b.specialistId,
              specialistName: b.specialistName,
              serviceName: b.serviceName,
              price: b.price,
              durationMinutes: b.durationMinutes,
              bookingDate: b.bookingDate,
              timeSlot: b.timeSlot,
              userId: b.userId,
              userEmail: b.userEmail,
              userName: finalName,
              userPhone: finalPhone,
              createdAt: b.createdAt,
              isNoShow: b.isNoShow,
              salonId: b.salonId,
              salonName: b.salonName,
              status: b.status,
              rawJson: b.rawJson,
            );
          }).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading bookings: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _rebookSpecialist(BookingModel b) {
    Map<String, dynamic>? fullSpec;
    if (_salonSpecialists.isNotEmpty) {
      final match = _salonSpecialists.firstWhere(
        (s) => (s['id'] ?? s['Id'])?.toString() == b.specialistId,
        orElse: () => {},
      );
      if (match.isNotEmpty) {
        fullSpec = match;
      }
    }

    final Map<String, dynamic> spMap = fullSpec ?? {
      'id': b.specialistId,
      'Id': b.specialistId,
      'name': b.specialistName,
      'Name': b.specialistName,
      'salonId': b.salonId,
      'SalonId': b.salonId,
      'salonName': b.salonName,
      'SalonName': b.salonName,
    };
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SpecialistDetailsPage(specialist: spMap),
      ),
    );
  }

  // Helper categorization methods
  bool _isCancelled(BookingModel b) {
    return b.isNoShow || b.status.toLowerCase() == 'cancelled';
  }

  bool _isToday(BookingModel b) {
    if (_isCancelled(b)) return false;
    final now = DateTime.now();
    return b.bookingDate.year == now.year &&
        b.bookingDate.month == now.month &&
        b.bookingDate.day == now.day;
  }

  bool _isUpcoming(BookingModel b) {
    if (_isCancelled(b)) return false;
    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return b.bookingDate.isAfter(todayEnd);
  }

  bool _isCompleted(BookingModel b) {
    if (_isCancelled(b)) return false;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return b.bookingDate.isBefore(todayStart) ||
        b.status.toLowerCase() == 'completed';
  }

  bool _isWithinDateRange(BookingModel b) {
    if (_selectedDateRangeFilter == 'all') return true;
    final now = DateTime.now();

    if (_selectedDateRangeFilter == 'today') {
      return b.bookingDate.year == now.year &&
          b.bookingDate.month == now.month &&
          b.bookingDate.day == now.day;
    } else if (_selectedDateRangeFilter == 'week') {
      final monday = now.subtract(Duration(days: now.weekday - 1));
      final startOfWeek = DateTime(monday.year, monday.month, monday.day);
      final endOfWeek = startOfWeek.add(const Duration(days: 7));
      return b.bookingDate
              .isAfter(startOfWeek.subtract(const Duration(seconds: 1))) &&
          b.bookingDate.isBefore(endOfWeek);
    } else if (_selectedDateRangeFilter == 'months3') {
      final start = now.subtract(const Duration(days: 90));
      final end = now.add(const Duration(days: 90));
      return b.bookingDate.isAfter(start) && b.bookingDate.isBefore(end);
    }

    return true;
  }

  bool _matchesSpecialistFilter(BookingModel b) {
    if (_selectedSpecialistFilter == 'all') return true;
    final target = _selectedSpecialistFilter.trim().toLowerCase();
    final specId = b.specialistId.trim().toLowerCase();
    final specName = b.specialistName.trim().toLowerCase();
    return specId == target ||
        specName.contains(target) ||
        target.contains(specName);
  }

  List<Map<String, dynamic>> get _effectiveBranches {
    if (_branches.isNotEmpty) return _branches;
    if (_isSalon) {
      return [
        {
          'id': 'all',
          'name': _tr('Բոլոր մասնաճյուղերը', 'All Branches', 'Все филиалы')
        },
        {
          'id': 'main',
          'name': _tr('Գլխավոր մասնաճյուղ', 'Main Branch', 'Главный филиал')
        },
        {'id': 'branch_2', 'name': _tr('Մասնաճյուղ 2', 'Branch 2', 'Филиал 2')},
      ];
    }
    return [];
  }

  List<Map<String, dynamic>> get _filteredBranchSpecialists {
    if (_selectedBranchFilter == 'all') return _salonSpecialists;

    final selectedBranch = _effectiveBranches.firstWhere(
      (b) =>
          (b['id'] ?? b['Id'] ?? b['name'] ?? '').toString() ==
          _selectedBranchFilter,
      orElse: () => {},
    );
    final specIds = List<String>.from(selectedBranch['specialistIds'] ?? []);

    final matched = _salonSpecialists.where((sp) {
      final spId = (sp['id'] ?? sp['Id'] ?? '').toString();
      final bId = (sp['branchId'] ?? sp['BranchId'] ?? '').toString();
      final bName =
          (sp['branchName'] ?? sp['BranchName'] ?? '').toString().toLowerCase();

      if (bId.isNotEmpty && bId == _selectedBranchFilter) return true;
      if (bName.isNotEmpty && bName == _selectedBranchFilter.toLowerCase()) {
        return true;
      }
      if (specIds.contains(spId)) return true;

      return false;
    }).toList();

    return matched.isNotEmpty ? matched : _salonSpecialists;
  }

  bool _matchesBranchFilter(BookingModel b) {
    if (_selectedBranchFilter == 'all') return true;

    final branchSpecs = _filteredBranchSpecialists;
    final specIds =
        branchSpecs.map((s) => (s['id'] ?? s['Id'] ?? '').toString()).toSet();
    final specNames = branchSpecs
        .map((s) => (s['name'] ?? s['Name'] ?? '').toString().toLowerCase())
        .toSet();

    final bSpecId = b.specialistId.trim();
    final bSpecName = b.specialistName.trim().toLowerCase();

    return specIds.contains(bSpecId) || specNames.contains(bSpecName);
  }

  List<BookingModel> get _filteredBookings {
    List<BookingModel> result = List.from(_bookings);

    // 1. Branch Filter
    if (_selectedBranchFilter != 'all') {
      result = result.where((b) => _matchesBranchFilter(b)).toList();
    }

    // 2. Date Range Filter (Today, This Week, Within 3 Months)
    result = result.where((b) => _isWithinDateRange(b)).toList();

    // 3. Specialist Filter (Salon Manager)
    result = result.where((b) => _matchesSpecialistFilter(b)).toList();

    // 4. Tab Filter
    if (_selectedTab == 1) {
      result = result.where((b) => _isToday(b)).toList();
    } else if (_selectedTab == 2) {
      result = result.where((b) => _isUpcoming(b)).toList();
    } else if (_selectedTab == 3) {
      result = result.where((b) => _isCompleted(b)).toList();
    } else if (_selectedTab == 4) {
      result = result.where((b) => _isCancelled(b)).toList();
    }

    // 5. Sorting (Closest date & time slot first by default)
    if (_sortBy == 'date_asc') {
      result.sort((a, b) {
        final dateCmp = a.bookingDate.compareTo(b.bookingDate);
        if (dateCmp != 0) return dateCmp;
        final timeCmp = a.timeSlot.compareTo(b.timeSlot);
        if (timeCmp != 0) return timeCmp;
        return a.createdAt.compareTo(b.createdAt);
      });
    } else if (_sortBy == 'date_desc') {
      result.sort((a, b) {
        final dateCmp = b.bookingDate.compareTo(a.bookingDate);
        if (dateCmp != 0) return dateCmp;
        final timeCmp = b.timeSlot.compareTo(a.timeSlot);
        if (timeCmp != 0) return timeCmp;
        return b.createdAt.compareTo(a.createdAt);
      });
    } else if (_sortBy == 'price_desc') {
      result.sort((a, b) => b.price.compareTo(a.price));
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    List<BookingModel> branchBookings = List.from(_bookings);
    if (_selectedBranchFilter != 'all') {
      branchBookings =
          branchBookings.where((b) => _matchesBranchFilter(b)).toList();
    }

    final allCount = branchBookings.length;
    final todayCount = branchBookings.where((b) => _isToday(b)).length;
    final upcomingCount = branchBookings.where((b) => _isUpcoming(b)).length;
    final completedCount = branchBookings.where((b) => _isCompleted(b)).length;
    final cancelledCount = branchBookings.where((b) => _isCancelled(b)).length;

    return Container(
      color: const Color(0xFFF9FAFB),
      child: SafeArea(
        child: Column(
          children: [
            // ── TOP HEADER ──
            _buildHeaderBanner(branchBookings),

            // ── SEARCH & FILTER BAR ──
            _buildSearchAndFilterSection(
              allCount: allCount,
              todayCount: todayCount,
              upcomingCount: upcomingCount,
              completedCount: completedCount,
              cancelledCount: cancelledCount,
            ),

            // ── BOOKINGS LIST / CONTENT ──
            Expanded(
              child: _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFF6E4AFF)))
                  : RefreshIndicator(
                      onRefresh: _loadBookingsData,
                      color: const Color(0xFF6E4AFF),
                      child: _filteredBookings.isEmpty
                          ? _buildEmptyState()
                          : ListView.separated(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 12, 16, 100),
                              itemCount: _filteredBookings.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (ctx, index) =>
                                  _buildBookingCard(_filteredBookings[index]),
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ── EMPTY STATE ──
  Widget _buildEmptyState() {
    final tabLabels = [
      _tr('Բոլորը', 'All', 'Все'),
      _tr('Այսօր', 'Today', 'Сегодня'),
      _tr('Առաջիկա', 'Upcoming', 'Предстоящие'),
      _tr('Ավարտված', 'Completed', 'Завершённые'),
      _tr('Չեղարկված', 'Cancelled', 'Отменённые'),
    ];
    final String tabLabel = tabLabels[_selectedTab];

    final String title = _tr('Ամրագրումներ չկան', 'No bookings', 'Нет записей');

    final String subtitle = _selectedTab == 0
        ? _tr(
            'Դուք դեռ ամրագրումներ չունեք։',
            'You don\'t have any bookings yet.',
            'У вас ещё нет записей.',
          )
        : _tr(
            '«$tabLabel» բաժնում ամրագրումներ չկան։',
            'No "$tabLabel" bookings found.',
            'Нет записей в категории «$tabLabel».',
          );

    return ListView(
      // Wrap in ListView so RefreshIndicator can pull-to-refresh even when empty
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: 340,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: const Color(0xFF6E4AFF).withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.calendar_today_rounded,
                      size: 40,
                      color: Color(0xFF6E4AFF),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A2E),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF6B7280),
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── 1. HEADER BANNER WITH STATS, LANGUAGE SWITCHER & ACTIONS ──
  Widget _buildHeaderBanner(List<BookingModel> currentBookings) {
    double totalRevenue = 0;
    for (final b in currentBookings) {
      if (!_isCancelled(b)) totalRevenue += b.price;
    }
    final formattedTotal =
        '${totalRevenue.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} ֏';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6E4AFF), Color(0xFF906CFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6E4AFF).withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.calendar_month_rounded,
                          color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isSalon
                            ? _tr('Սրահի Ամրագրումները', 'Salon Bookings',
                                'Записи Салона')
                            : _tr('Իմ Ամրագրումները', 'My Bookings',
                                'Мои Записи'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Add Booking Action Button (For Salon Admins / Specialists)
              if (_isSalon || _isSpecialist) ...[
                ElevatedButton.icon(
                  onPressed: () => _showAddEditBookingModal(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                    _tr('Ավելացնել', 'Add Booking', 'Добавить'),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 12.5),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF6E4AFF),
                    minimumSize: const Size(0, 36),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    elevation: 0,
                  ),
                ),
                const SizedBox(width: 8),
              ],

              // Language Selector Menu
              ValueListenableBuilder<Locale>(
                valueListenable: LanguageController.instance,
                builder: (context, locale, _) {
                  final currentLang =
                      LanguageController.instance.currentLanguage;
                  return PopupMenuButton<LanguageModel>(
                    onSelected: (lang) =>
                        LanguageController.instance.changeLanguage(lang.code),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    itemBuilder: (context) =>
                        LanguageModel.supportedLanguages.map((lang) {
                      final isSelected = lang.code == currentLang.code;
                      return PopupMenuItem<LanguageModel>(
                        value: lang,
                        child: Row(
                          children: [
                            Text(lang.flag,
                                style: const TextStyle(fontSize: 18)),
                            const SizedBox(width: 10),
                            Text(
                              lang.name,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? const Color(0xFF6E4AFF)
                                    : const Color(0xFF1F2937),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(currentLang.flag,
                              style: const TextStyle(fontSize: 14)),
                          const SizedBox(width: 4),
                          Text(
                            currentLang.code.toUpperCase(),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.keyboard_arrow_down_rounded,
                              color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Subtitle and quick stats
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _isSalon
                      ? _tr(
                          'Սրահի բոլոր մասնագետների ամրագրումները',
                          'All bookings for salon specialists',
                          'Все записи специалистов салона')
                      : _tr(
                          'Բոլոր այցելություններն ու ամրագրումները',
                          'All your visits & schedules',
                          'Все ваши записи и визиты'),
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9), fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  formattedTotal,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 2. WORKPLACE / PERIOD FILTER & STATUS TABS ──
  Widget _buildSearchAndFilterSection({
    required int allCount,
    required int todayCount,
    required int upcomingCount,
    required int completedCount,
    required int cancelledCount,
  }) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── DATE RANGE / PERIOD FILTER CHIPS (Today, Week, 3 Months, All) ──
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildPeriodChip(
                    'all',
                    _tr('Բոլոր ժամկետները', 'All Time', 'Всё время'),
                    Icons.event_rounded),
                const SizedBox(width: 8),
                _buildPeriodChip('today', _tr('Այսօր', 'Today', 'Сегодня'),
                    Icons.today_rounded,
                    activeColor: const Color(0xFF10B981)),
                const SizedBox(width: 8),
                _buildPeriodChip(
                    'week',
                    _tr('Այս շաբաթ', 'This Week', 'На этой неделе'),
                    Icons.date_range_rounded,
                    activeColor: const Color(0xFF3B82F6)),
                const SizedBox(width: 8),
                _buildPeriodChip(
                    'months3',
                    _tr('3 Ամիս', 'Within 3 Months', 'За 3 месяца'),
                    Icons.calendar_month_rounded,
                    activeColor: const Color(0xFF8B5CF6)),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // ── BRANCHES SELECTOR (For Salon Account) ──
          _buildBranchFilterSection(),

          // ── SPECIALIST SELECTOR (For Salon Account) ──
          _buildSpecialistFilterSection(),

          const SizedBox(height: 6),

          // ── SORT BUTTON & STATUS FILTER CHIPS ──
          Row(
            children: [
              PopupMenuButton<String>(
                onSelected: (val) => setState(() => _sortBy = val),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                icon: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: const Icon(Icons.tune_rounded,
                      color: Color(0xFF6E4AFF), size: 18),
                ),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'date_asc',
                    child: Text(_tr('📅 Ամենամոտ ամսաթիվը', '📅 Nearest date',
                        '📅 Ближайшая дата')),
                  ),
                  PopupMenuItem(
                    value: 'date_desc',
                    child: Text(_tr('⏳ Վերջին ավելացվածները', '⏳ Latest date',
                        '⏳ Сначала новые')),
                  ),
                  PopupMenuItem(
                    value: 'price_desc',
                    child: Text(_tr('💲 Ըստ գնի (բարձրից)', '💲 Highest price',
                        '💲 По цене (высокая)')),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildTabChip(
                          index: 0,
                          label: _tr('Բոլորը', 'All', 'Все'),
                          count: allCount,
                          icon: Icons.grid_view_rounded),
                      const SizedBox(width: 8),
                      _buildTabChip(
                          index: 1,
                          label: _tr('Այսօր', 'Today', 'Сегодня'),
                          count: todayCount,
                          icon: Icons.bolt_rounded,
                          highlightColor: const Color(0xFF10B981)),
                      const SizedBox(width: 8),
                      _buildTabChip(
                          index: 2,
                          label: _tr('Առաջիկա', 'Upcoming', 'Предстоящие'),
                          count: upcomingCount,
                          icon: Icons.schedule_rounded,
                          highlightColor: const Color(0xFF3B82F6)),
                      const SizedBox(width: 8),
                      _buildTabChip(
                          index: 3,
                          label: _tr('Ավարտված', 'Completed', 'Завершенные'),
                          count: completedCount,
                          icon: Icons.check_circle_outline_rounded),
                      const SizedBox(width: 8),
                      _buildTabChip(
                          index: 4,
                          label: _tr('Չեղարկված', 'Cancelled', 'Отмененные'),
                          count: cancelledCount,
                          icon: Icons.cancel_outlined,
                          highlightColor: const Color(0xFFEF4444)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── BRANCH FILTER SECTION ──
  Widget _buildBranchFilterSection() {
    final branches = _effectiveBranches;
    if (branches.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF2F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_rounded,
                  size: 14, color: Color(0xFF6E4AFF)),
              const SizedBox(width: 6),
              Text(
                _tr('Մասնաճյուղեր', 'Branches', 'Филиалы'),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF374151),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: branches.map((b) {
                final bId = (b['id'] ?? b['Id'] ?? b['name'] ?? '').toString();
                final bName = (b['name'] ??
                        b['Name'] ??
                        _tr('Մասնաճյուղ', 'Branch', 'Филиал'))
                    .toString();
                final isSelected = _selectedBranchFilter == bId ||
                    (bId == 'all' && _selectedBranchFilter == 'all');

                String label = bId == 'all'
                    ? _tr('🏢 Բոլոր մասնաճյուղերը', '🏢 All Branches',
                        '🏢 Все филиалы')
                    : '🏢 $bName';

                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedBranchFilter = bId;
                        _selectedSpecialistFilter = 'all';
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color:
                            isSelected ? const Color(0xFF6E4AFF) : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF6E4AFF)
                              : const Color(0xFFE5E7EB),
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: const Color(0xFF6E4AFF)
                                      .withValues(alpha: 0.2),
                                  blurRadius: 5,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF374151),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ── SPECIALIST FILTER SECTION ──
  Widget _buildSpecialistFilterSection() {
    if (!_isSalon && _salonSpecialists.isEmpty) return const SizedBox.shrink();

    final specList = _filteredBranchSpecialists;
    if (specList.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.people_alt_rounded,
                  size: 14, color: Color(0xFF6E4AFF)),
              const SizedBox(width: 6),
              Text(
                _tr('Մասնագետներ', 'Specialists', 'Специалисты'),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF374151),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildSpecialistChip(
                    'all',
                    _tr('👥 Բոլոր մասնագետները', '👥 All Specialists',
                        '👥 Все специалисты')),
                ...specList.map((sp) {
                  final specId = (sp['id'] ?? sp['Id'] ?? '').toString();
                  final specName =
                      (sp['name'] ?? sp['Name'] ?? 'Մասնագետ').toString();
                  return Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: _buildSpecialistChip(
                        specId.isNotEmpty ? specId : specName, '👤 $specName'),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodChip(String filterKey, String label, IconData icon,
      {Color? activeColor}) {
    final isSelected = _selectedDateRangeFilter == filterKey;
    final color = activeColor ?? const Color(0xFF6E4AFF);

    return GestureDetector(
      onTap: () => setState(() => _selectedDateRangeFilter = filterKey),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFE5E7EB),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: isSelected ? Colors.white : color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF374151),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecialistChip(String specKey, String label) {
    final isSelected = _selectedSpecialistFilter == specKey;

    return GestureDetector(
      onTap: () => setState(() => _selectedSpecialistFilter = specKey),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6E4AFF) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                isSelected ? const Color(0xFF6E4AFF) : const Color(0xFFE5E7EB),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF374151),
          ),
        ),
      ),
    );
  }

  Widget _buildTabChip({
    required int index,
    required String label,
    required int count,
    required IconData icon,
    Color? highlightColor,
  }) {
    final isSelected = _selectedTab == index;
    final activeColor = highlightColor ?? const Color(0xFF6E4AFF);

    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? activeColor : const Color(0xFFE5E7EB),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 15,
                color: isSelected ? Colors.white : const Color(0xFF6B7280)),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFF374151),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.25)
                    : const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFF4B5563),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── 3. BOOKING CARD WIDGET ──
  Widget _buildBookingCard(BookingModel b) {
    final isCancelled = _isCancelled(b);
    final isToday = _isToday(b);
    final isUpcoming = _isUpcoming(b);

    // Status styling
    Color statusBgColor = const Color(0xFFF3F4F6);
    Color statusTextColor = const Color(0xFF6B7280);
    String statusText = _tr('Ավարտված', 'Completed', 'Завершено');
    IconData statusIcon = Icons.check_circle_rounded;

    if (isCancelled) {
      statusBgColor = const Color(0xFFFEE2E2);
      statusTextColor = const Color(0xFFDC2626);
      statusText = b.isNoShow
          ? _tr('Չներկայացած', 'No Show', 'Не явился')
          : _tr('Չեղարկված', 'Cancelled', 'Отменено');
      statusIcon = Icons.cancel_rounded;
    } else if (isToday) {
      statusBgColor = const Color(0xFFD1FAE5);
      statusTextColor = const Color(0xFF059669);
      statusText = _tr('Այսօր', 'Today', 'Сегодня');
      statusIcon = Icons.bolt_rounded;
    } else if (isUpcoming) {
      statusBgColor = const Color(0xFFDBEAFE);
      statusTextColor = const Color(0xFF2563EB);
      statusText = _tr('Առաջիկա', 'Upcoming', 'Предстоит');
      statusIcon = Icons.schedule_rounded;
    }

    final dateFormatted =
        '${b.bookingDate.day}/${b.bookingDate.month}/${b.bookingDate.year}';
    final priceStr = b.price.toInt().toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
    final priceFormatted = '$priceStr ֏';

    final salonStr = b.salonName;
    final hasSalon = salonStr != null &&
        salonStr.trim().isNotEmpty &&
        salonStr.trim().toLowerCase() != 'null';
    final displaySalonName = hasSalon
        ? AppDictionary.translate(salonStr.trim(), LanguageController.instance.currentLanguageCode)
        : _tr('Անկախ մասնագետ / Տանը', 'Independent / At Home',
            'Частный / На дому');

    final serviceDisplayName = AppDictionary.translate(
        b.serviceName, LanguageController.instance.currentLanguageCode);

    String clientName = b.userName.trim();
    if (clientName.isEmpty) {
      clientName = _tr('Հաճախորդ', 'Client', 'Клиент');
    }

    String clientPhone = b.userPhone.trim();
    if (clientPhone.isEmpty) {
      final emailStr = b.userEmail;
      if (emailStr.contains('@')) {
        final prefix = emailStr.split('@').first;
        if (RegExp(r'^\d+$').hasMatch(prefix)) {
          clientPhone = '+$prefix';
        }
      }
    }

    final specStr = b.specialistName.trim();
    final displaySpecName = specStr.isNotEmpty
        ? specStr
        : _tr('Մասնագետ', 'Specialist', 'Специалист');

    final avatarLetter = clientName.isNotEmpty
        ? clientName.substring(0, 1).toUpperCase()
        : 'C';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isToday
              ? const Color(0xFF10B981).withValues(alpha: 0.5)
              : const Color(0xFFF3F4F6),
          width: isToday ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isToday
                ? const Color(0xFF10B981).withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Specialist & Client info + Status Badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: isToday
                      ? const Color(0xFFD1FAE5)
                      : const Color(0xFFEDE9FE),
                  child: Text(
                    avatarLetter,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isToday
                          ? const Color(0xFF059669)
                          : const Color(0xFF6E4AFF),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Client Name
                      Row(
                        children: [
                          const Icon(Icons.person_rounded,
                              size: 14, color: Color(0xFF111827)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              clientName,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF111827),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (clientPhone.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.phone_outlined,
                                size: 13, color: Color(0xFF4B5563)),
                            const SizedBox(width: 4),
                            Text(
                              clientPhone,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF4B5563),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 3),

                      // Specialist Name
                      Row(
                        children: [
                          const Icon(Icons.badge_outlined,
                              size: 13, color: Color(0xFF6E4AFF)),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              displaySpecName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6E4AFF),
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                      // Salon Name (if present)
                      if (hasSalon) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.storefront_rounded,
                                size: 13, color: Color(0xFF10B981)),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                displaySalonName,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF10B981),
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Status Badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 12, color: statusTextColor),
                      const SizedBox(width: 4),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: statusTextColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(color: Color(0xFFF3F4F6), height: 1),
            ),

            // Service Title & Price
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    serviceDisplayName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F2937),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  priceFormatted,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF6E4AFF),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Date, Time Slot & Duration Info
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF3F4F6)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          size: 14, color: Color(0xFF6E4AFF)),
                      const SizedBox(width: 6),
                      Text(
                        dateFormatted,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF374151)),
                      ),
                    ],
                  ),
                  Container(
                      height: 14, width: 1, color: const Color(0xFFE5E7EB)),
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded,
                          size: 14, color: Color(0xFF6E4AFF)),
                      const SizedBox(width: 6),
                      Text(
                        b.timeSlot,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF374151)),
                      ),
                    ],
                  ),
                  Container(
                      height: 14, width: 1, color: const Color(0xFFE5E7EB)),
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined,
                          size: 14, color: Color(0xFF6E4AFF)),
                      const SizedBox(width: 6),
                      Text(
                        '${b.durationMinutes} ${_tr('ր', 'min', 'мин')}',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF374151)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Action Buttons Row (Edit & Cancel for Salon Manager / Specialist / User)
            const SizedBox(height: 12),
            Builder(
              builder: (context) {
                final isCompletedOrCancelled =
                    b.status == 'Completed' || b.status == 'Cancelled';
                final now = DateTime.now();
                final today = DateTime(now.year, now.month, now.day);
                final bDateLocal = b.bookingDate.toLocal();
                final bDay =
                    DateTime(bDateLocal.year, bDateLocal.month, bDateLocal.day);
                final isPastBooking = bDay.isBefore(today);

                return Row(
                  children: [
                    if (!isCompletedOrCancelled && !isPastBooking) ...[
                      if (_isSalon || _isSpecialist) ...[
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _showAddEditBookingModal(booking: b),
                              icon: const Icon(Icons.edit_rounded,
                                  size: 16, color: Color(0xFF6E4AFF)),
                              label: Text(
                                _tr('Խմբագրել', 'Edit', 'Изменить'),
                                style: const TextStyle(
                                    color: Color(0xFF6E4AFF),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13),
                              ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                side: const BorderSide(color: Color(0xFF6E4AFF)),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: TextButton.icon(
                            onPressed: () => _confirmCancelBooking(b.id),
                            icon: const Icon(Icons.cancel_outlined,
                                size: 16, color: Color(0xFFEF4444)),
                            label: Text(
                              _tr('Չեղարկել', 'Cancel', 'Отменить'),
                              style: const TextStyle(
                                color: Color(0xFFEF4444),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              backgroundColor: const Color(0xFFFEE2E2),
                              minimumSize: const Size(0, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton.icon(
                          onPressed: () => _rebookSpecialist(b),
                          icon: const Icon(Icons.calendar_month_rounded,
                              size: 16, color: Colors.white),
                          label: Text(
                            _tr('Ամրագրել կրկին', 'Book Again', 'Записаться снова'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6E4AFF),
                            elevation: 0,
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }



  List<Map<String, dynamic>> _getServicesForSpecialist(Map<String, dynamic>? spec) {
    if (spec == null || spec.isEmpty) return [];

    dynamic rawServices = spec['servicesJson'] ??
        spec['ServicesJson'] ??
        spec['services'] ??
        spec['Services'] ??
        spec['servicesList'];

    if (rawServices is String && rawServices.trim().isNotEmpty && rawServices.trim() != '[]') {
      try {
        rawServices = jsonDecode(rawServices);
      } catch (_) {}
    }

    final List<Map<String, dynamic>> result = [];
    final langCode = LanguageController.instance.currentLanguageCode;

    if (rawServices is List && rawServices.isNotEmpty) {
      for (final item in rawServices) {
        if (item is Map) {
          final mapItem = Map<String, dynamic>.from(item);
          final sName = AppDictionary.getLocalizedText(
            mapItem,
            baseKey: 'title',
            langCode: langCode,
            fallback: (mapItem['name'] ?? mapItem['serviceName'] ?? mapItem['title'] ?? '').toString(),
          );

          final rawPrice = mapItem['price'] ?? mapItem['Price'] ?? mapItem['priceValue'] ?? mapItem['cost'];
          final sPrice = BookingLogicHelper.parsePrice(rawPrice).toInt();
          final rawDur = mapItem['durationMinutes'] ?? mapItem['DurationMinutes'] ?? mapItem['duration'] ?? mapItem['Duration'] ?? mapItem['durationMin'];
          final sDur = BookingLogicHelper.parseDurationMinutes(rawDur);

          if (sName.isNotEmpty) {
            result.add({
              'name': sName,
              'titleHy': mapItem['titleHy'] ?? mapItem['nameHy'] ?? sName,
              'titleEn': mapItem['titleEn'] ?? mapItem['nameEn'] ?? sName,
              'titleRu': mapItem['titleRu'] ?? mapItem['nameRu'] ?? sName,
              'price': sPrice,
              'duration': sDur,
            });
          }
        }
      }
    }

    return result;
  }

  // ── ADD / EDIT BOOKING MODAL FOR SALON MANAGER ──
  Future<void> _showAddEditBookingModal({BookingModel? booking}) async {
    final isEditing = booking != null;

    String initialClientName = booking?.userName ?? '';
    if (initialClientName == 'Հաճախորդ' ||
        initialClientName == 'Client' ||
        initialClientName == 'Клиент') {
      initialClientName = '';
    }

    final clientNameCtrl = TextEditingController(text: initialClientName);
    final clientPhoneCtrl = TextEditingController(text: booking?.userPhone ?? '');

    String? selectedSpecId = booking?.specialistId;
    String selectedSpecName = booking?.specialistName ?? '';
    String selectedStatus = booking?.status ?? 'Confirmed';

    if (selectedSpecId == null && _salonSpecialists.isNotEmpty) {
      selectedSpecId = (_salonSpecialists.first['id'] ?? _salonSpecialists.first['Id'] ?? '').toString();
      selectedSpecName = (_salonSpecialists.first['name'] ?? _salonSpecialists.first['Name'] ?? 'Մասնագետ').toString();
    }

    Map<String, dynamic>? selectedSpecObj = _salonSpecialists.firstWhere(
      (s) => (s['id'] ?? s['Id'])?.toString() == selectedSpecId,
      orElse: () => {},
    );

    List<Map<String, dynamic>> specServices = _getServicesForSpecialist(selectedSpecObj);

    Map<String, dynamic>? selectedServiceObj;
    if (booking != null) {
      selectedServiceObj = {
        'name': booking.serviceName,
        'price': booking.price,
        'duration': booking.durationMinutes,
      };
    } else if (specServices.isNotEmpty) {
      selectedServiceObj = specServices.first;
    }

    DateTime selectedDate = booking?.bookingDate ?? DateTime.now();
    String? selectedTimeSlotStr = booking?.timeSlot;
    String serviceName = booking?.serviceName ?? '';
    double priceVal = booking?.price ?? 10000.0;
    int durationVal = booking?.durationMinutes ?? 45;

    bool isSelectionValid = false;
    bool isSubmitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final selectedSpec = _salonSpecialists.firstWhere(
              (s) => (s['id'] ?? s['Id'])?.toString() == selectedSpecId,
              orElse: () => {},
            );
            final currentSpecServices = _getServicesForSpecialist(selectedSpec);
            final workingHours = selectedSpec['workingHours']?.toString() ??
                selectedSpec['WorkingHours']?.toString() ??
                '09:00 - 20:00';

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              titlePadding: EdgeInsets.zero,
              contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              title: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF6E4AFF), Color(0xFF906CFF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isEditing ? Icons.edit_calendar_rounded : Icons.add_task_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isEditing
                            ? _tr('Խմբագրել Ամրագրումը', 'Edit Booking', 'Редактировать Запись')
                            : _tr('Ավելացնել Ամրագրում', 'Add New Booking', 'Добавить Запись'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 480,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Specialist Selector Dropdown
                      Text(
                        _tr('Մասնագետ *', 'Specialist *', 'Специалист *'),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Color(0xFF374151)),
                      ),
                      const SizedBox(height: 6),
                      if (_salonSpecialists.isNotEmpty)
                        DropdownButtonFormField<String>(
                          initialValue: _salonSpecialists.any((s) =>
                                  (s['id'] ?? s['Id'])?.toString() == selectedSpecId)
                              ? selectedSpecId
                              : (_salonSpecialists.first['id'] ??
                                      _salonSpecialists.first['Id'])
                                  ?.toString(),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xFFF9FAFB),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    const BorderSide(color: Color(0xFFE5E7EB))),
                          ),
                          items: _salonSpecialists.map((sp) {
                            final id = (sp['id'] ?? sp['Id'] ?? '').toString();
                            final name = (sp['name'] ?? sp['Name'] ?? 'Մասնագետ').toString();
                            final title = (sp['jobTitle'] ?? sp['JobTitle'] ?? '').toString();
                            return DropdownMenuItem<String>(
                              value: id,
                              child: Text(title.isNotEmpty ? '$name ($title)' : name),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(() {
                                selectedSpecId = val;
                                final found = _salonSpecialists.firstWhere(
                                    (s) => (s['id'] ?? s['Id'])?.toString() == val,
                                    orElse: () => {});
                                selectedSpecName = (found['name'] ?? found['Name'] ?? '').toString();
                              });
                            }
                          },
                        )
                      else
                        TextFormField(
                          initialValue: selectedSpecName,
                          onChanged: (v) => selectedSpecName = v,
                          decoration: InputDecoration(
                            hintText: _tr('Մասնագետի անուն', 'Specialist Name', 'Имя специалиста'),
                            filled: true,
                            fillColor: const Color(0xFFF9FAFB),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
                          ),
                        ),
                      const SizedBox(height: 14),

                      // 2. Client Info (Manager Specific)
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _tr('Հաճախորդի Անուն', 'Client Name', 'Имя клиента'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: Color(0xFF374151)),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: clientNameCtrl,
                                  decoration: InputDecoration(
                                    hintText: _tr('Անուն Ազգանուն', 'Full Name', 'Имя Фамилия'),
                                    filled: true,
                                    fillColor: const Color(0xFFF9FAFB),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _tr('Հեռախոսահամար', 'Phone', 'Телефон'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: Color(0xFF374151)),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: clientPhoneCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: InputDecoration(
                                    hintText: '+374 XX XXXXXX',
                                    filled: true,
                                    fillColor: const Color(0xFFF9FAFB),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 3. UNIFIED BOOKING SELECTOR (Service, Date, Time)
                      UnifiedBookingSelectorWidget(
                        key: ValueKey(selectedSpecId),
                        services: currentSpecServices,
                        initialSelectedService: selectedServiceObj,
                        initialSelectedDate: selectedDate,
                        initialSelectedTimeSlot: selectedTimeSlotStr,
                        specialistId: selectedSpecId,
                        specialistName: selectedSpecName,
                        workingHours: workingHours,
                        specialistBookings: _bookings,
                        excludeBookingId: booking?.id,
                        onSelectionChanged: (data) {
                          setModalState(() {
                            selectedServiceObj = data.selectedService;
                            serviceName = data.serviceName;
                            priceVal = data.price;
                            durationVal = data.durationMinutes;
                            selectedDate = data.selectedDate;
                            selectedTimeSlotStr = data.selectedTimeSlot;
                            isSelectionValid = data.isValid;
                          });
                        },
                      ),
                      const SizedBox(height: 14),

                      if (isEditing) ...[
                        Text(
                          _tr('Կարգավիճակ', 'Status', 'Статус'),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Color(0xFF374151)),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: selectedStatus,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xFFF9FAFB),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
                          ),
                          items: [
                            DropdownMenuItem(
                                value: 'Confirmed',
                                child: Text(_tr('Ակտիվ / Առաջիկա', 'Confirmed', 'Подтверждено'))),
                            DropdownMenuItem(
                                value: 'Completed',
                                child: Text(_tr('Ավարտված', 'Completed', 'Завершено'))),
                            DropdownMenuItem(
                                value: 'Cancelled',
                                child: Text(_tr('Չեղարկված', 'Cancelled', 'Отменено'))),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(() => selectedStatus = val);
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                      ],
                      const SizedBox(height: 10),

                      // Action buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                            child: Text(
                              _tr('Չեղարկել', 'Cancel', 'Отмена'),
                              style: const TextStyle(
                                  color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: (isSubmitting || !isSelectionValid || currentSpecServices.isEmpty)
                                  ? Colors.grey
                                  : const Color(0xFF6E4AFF),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                              minimumSize: const Size(0, 44),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                            onPressed: (isSubmitting || !isSelectionValid || currentSpecServices.isEmpty)
                                ? null
                                : () async {
                                    final clientNameVal = clientNameCtrl.text.trim();
                                    final clientPhoneVal = clientPhoneCtrl.text.trim();

                                    final validation = BookingLogicHelper.validateBookingData(
                                      services: currentSpecServices,
                                      selectedService: selectedServiceObj,
                                      selectedDate: selectedDate,
                                      timeSlot: selectedTimeSlotStr,
                                      specialistId: selectedSpecId,
                                      specialistName: selectedSpecName,
                                      existingBookings: _bookings,
                                      excludeBookingId: booking?.id,
                                    );

                                    if (!validation.isValid) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(validation.errorMessage ??
                                              _tr('Անվավեր ամրագրում', 'Invalid booking', 'Неверная запись')),
                                          backgroundColor: const Color(0xFFFF4D4D),
                                        ),
                                      );
                                      return;
                                    }

                                    setModalState(() => isSubmitting = true);
                                    try {
                                      if (isEditing) {
                                        final info = {
                                          'userName': clientNameVal,
                                          'userPhone': clientPhoneVal,
                                        };
                                        _customClientInfo[booking.id] = info;
                                        if (clientPhoneVal.isNotEmpty) _customClientInfo[clientPhoneVal] = info;
                                        if (selectedTimeSlotStr != null) {
                                          _customClientInfo['${selectedTimeSlotStr}_${selectedDate.year}_${selectedDate.month}_${selectedDate.day}'] = info;
                                        }

                                        final payload = {
                                          'specialistId': selectedSpecId,
                                          'specialistName': selectedSpecName,
                                          'serviceName': serviceName,
                                          'price': priceVal,
                                          'durationMinutes': durationVal,
                                          'bookingDate': selectedDate.toIso8601String(),
                                          'timeSlot': selectedTimeSlotStr,
                                          'userName': clientNameVal,
                                          'clientName': clientNameVal,
                                          'userPhone': clientPhoneVal,
                                          'clientPhone': clientPhoneVal,
                                          'status': selectedStatus,
                                          'salonId': _mySalonId,
                                          'salonName': _mySalonName,
                                        };
                                        try {
                                          await sl<DioClient>().put('/bookings/${booking.id}', data: payload);
                                        } catch (_) {
                                          try {
                                            await sl<DioClient>().patch('/bookings/${booking.id}', data: payload);
                                          } catch (e) {
                                            debugPrint('Backend booking update endpoint fallback: $e');
                                          }
                                        }

                                        final index = _bookings.indexWhere((b) => b.id == booking.id);
                                        if (index != -1) {
                                          final updated = BookingModel(
                                            id: booking.id,
                                            specialistId: selectedSpecId ?? booking.specialistId,
                                            specialistName: selectedSpecName.isNotEmpty ? selectedSpecName : booking.specialistName,
                                            serviceName: serviceName,
                                            price: priceVal,
                                            durationMinutes: durationVal,
                                            bookingDate: selectedDate,
                                            timeSlot: selectedTimeSlotStr!,
                                            userId: booking.userId,
                                            userEmail: booking.userEmail,
                                            userName: clientNameVal.isNotEmpty ? clientNameVal : booking.userName,
                                            userPhone: clientPhoneVal.isNotEmpty ? clientPhoneVal : booking.userPhone,
                                            createdAt: booking.createdAt,
                                            isNoShow: booking.isNoShow,
                                            salonId: _mySalonId ?? booking.salonId,
                                            salonName: _mySalonName ?? booking.salonName,
                                            status: selectedStatus,
                                            rawJson: booking.rawJson,
                                          );
                                         final info = {'userName': clientNameVal, 'userPhone': clientPhoneVal};
                                          if (updated.id.isNotEmpty) _customClientInfo[updated.id] = info;
                                         if (clientPhoneVal.isNotEmpty) _customClientInfo[clientPhoneVal] = info;
                                         if (selectedTimeSlotStr != null) _customClientInfo['${selectedTimeSlotStr}_${selectedDate.year}_${selectedDate.month}_${selectedDate.day}'] = info;
                                          setState(() {
                                            _bookings[index] = updated;
                                          });
                                        }
                                      } else {
                                        final newBooking = await sl<BookingRemoteDataSource>().createBooking(
                                          specialistId: selectedSpecId ?? 'sp-default',
                                          specialistName: selectedSpecName.isNotEmpty ? selectedSpecName : 'Մասնագետ',
                                          serviceName: serviceName,
                                          price: priceVal,
                                          durationMinutes: durationVal,
                                          bookingDate: selectedDate,
                                          timeSlot: selectedTimeSlotStr!,
                                          salonId: _mySalonId,
                                          salonName: _mySalonName,
                                          userName: clientNameVal,
                                          userPhone: clientPhoneVal,
                                        );
                                         final nInfo = {'userName': clientNameVal, 'userPhone': clientPhoneVal};
                                         if (newBooking.id.isNotEmpty) _customClientInfo[newBooking.id] = nInfo;
                                         if (clientPhoneVal.isNotEmpty) _customClientInfo[clientPhoneVal] = nInfo;
                                         if (selectedTimeSlotStr != null) _customClientInfo['${selectedTimeSlotStr}_${selectedDate.year}_${selectedDate.month}_${selectedDate.day}'] = nInfo;
                                      }

                                      if (ctx.mounted) Navigator.pop(ctx);
                                      await _loadBookingsData();

                                      if (ctx.mounted) {
                                        ScaffoldMessenger.of(ctx).showSnackBar(
                                          SnackBar(
                                            content: Text(isEditing
                                                ? _tr('Ամրագրումը հաջողությամբ փոփոխվեց', 'Booking updated successfully', 'Запись обновлена')
                                                : _tr('Ամրագրումը հաջողությամբ ավելացվեց', 'Booking added successfully', 'Запись добавлена')),
                                            backgroundColor: const Color(0xFF10B981),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (ctx.mounted) {
                                        setModalState(() => isSubmitting = false);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(_tr('Պահպանումը ձախողվեց: $e', 'Save failed: $e', 'Ошибка сохранения: $e')),
                                            backgroundColor: const Color(0xFFFF4D4D),
                                          ),
                                        );
                                      }
                                    }
                                  },
                            icon: isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.check_rounded, size: 20),
                            label: Text(
                              isEditing
                                  ? _tr('Պահպանել', 'Save', 'Сохранить')
                                  : _tr('Ավելացնել', 'Add', 'Добавить'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ── 5. CANCEL BOOKING DIALOG ──
  void _confirmCancelBooking(String bookingId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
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
                  border:
                      Border.all(color: const Color(0xFFFFD6D6), width: 1.5),
                ),
                child: const Icon(
                  Icons.event_busy_rounded,
                  color: Color(0xFFFF4D4D),
                  size: 30,
                ),
              ),
              const SizedBox(height: 18),

              // Title
              Text(
                _tr('Չեղարկե՞լ ամրագրումը', 'Cancel Booking?',
                    'Отменить запись?'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827), // AppColors.textPrimary
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // Subtitle
              Text(
                _tr(
                  'Վստա՞հ եք, որ ցանկանում եք չեղարկել այս ամրագրումը։ Այս գործողությունը անդառնալի է:',
                  'Are you sure you want to cancel this booking? This action cannot be undone.',
                  'Вы уверены, что хотите отменить эту запись? Это действие необратимо.',
                ),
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
                  // Keep button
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
                          _tr('Ոչ, պահել', 'No, Keep', 'Нет, оставить'),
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

                  // Cancel Confirm Button
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          try {
                            await sl<BookingRemoteDataSource>()
                                .cancelBooking(bookingId);
                            _loadBookingsData();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(_tr(
                                      'Ամրագրումը հաջողությամբ չեղարկվեց',
                                      'Booking cancelled successfully',
                                      'Запись успешно отменена')),
                                  backgroundColor: const Color(0xFF10B981),
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(_tr(
                                      'Չեղարկումը ձախողվեց: $e',
                                      'Cancellation failed: $e',
                                      'Ошибка отмены: $e')),
                                  backgroundColor: const Color(0xFFFF4D4D),
                                ),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF4D4D),
                          elevation: 0,
                          shadowColor:
                              const Color(0xFFFF4D4D).withValues(alpha: 0.3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          _tr('Չեղարկել', 'Cancel', 'Отменить'),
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
}


