import 'package:flutter/material.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/l10n/language_model.dart';
import '../../../core/services/auth_token_service.dart';
import '../../../features/home/data/datasources/booking_remote_datasource.dart';
import '../../../features/home/data/datasources/home_remote_datasource.dart';
import '../../../features/home/data/models/booking_model.dart';
import '../../../features/home/data/models/specialist_model.dart';

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({super.key});

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage> {
  bool _isLoading = true;
  List<BookingModel> _bookings = [];
  int _selectedTab = 0; // 0: All, 1: Today, 2: Upcoming, 3: Completed, 4: Cancelled
  String _sortBy = 'date_asc'; // 'date_asc', 'date_desc', 'price_desc'
  bool _isSpecialist = false;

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
      final isSpecRole = role == 'specialist' || role == 'salon' || role == 'organization' || (userData?['isSpecialist'] == true) || (userData?['isSalon'] == true);

      String specialistId = userData?['specialistId']?.toString() ?? userData?['id']?.toString() ?? userData?['userId']?.toString() ?? '';
      String userEmail = (userData?['email'] ?? '').toString().trim().toLowerCase();
      String userPhone = (userData?['phone'] ?? '').toString().replaceAll(RegExp(r'\D'), '');
      String userName = (userData?['name'] ?? userData?['fullName'] ?? '').toString().trim().toLowerCase();

      SpecialistModel? matchedSpecialist;
      try {
        final specialists = await sl<HomeRemoteDataSource>().getSpecialists();
        for (final sp in specialists) {
          final spPhone = (sp.phone ?? '').replaceAll(RegExp(r'\D'), '');
          final spEmail = (sp.rawJson['email'] ?? '').toString().trim().toLowerCase();
          final spName = sp.name.trim().toLowerCase();
          if ((specialistId.isNotEmpty && sp.id == specialistId) ||
              (userEmail.isNotEmpty && spEmail == userEmail) ||
              (userPhone.isNotEmpty && spPhone.isNotEmpty && spPhone.contains(userPhone)) ||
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

      if (_isSpecialist) {
        if (specialistId.isNotEmpty) {
          try {
            fetchedBookings = await sl<BookingRemoteDataSource>().getSpecialistBookings(specialistId);
          } catch (e) {
            debugPrint('Error fetching specialist bookings by ID: $e');
          }
        }

        if (fetchedBookings.isEmpty) {
          try {
            final allBookings = await sl<BookingRemoteDataSource>().getUserBookings();
            final filtered = allBookings.where((b) {
              final bSpecId = b.specialistId.trim();
              final bSpecName = b.specialistName.trim().toLowerCase();
              final matchId = specialistId.isNotEmpty && bSpecId == specialistId;
              final matchName = matchedSpecialist != null && bSpecName == matchedSpecialist.name.trim().toLowerCase();
              final matchUserName = userName.isNotEmpty && bSpecName == userName;
              return matchId || matchName || matchUserName;
            }).toList();

            fetchedBookings = filtered.isNotEmpty ? filtered : allBookings;
          } catch (e) {
            debugPrint('Error fetching fallback specialist bookings: $e');
          }
        }
      } else {
        try {
          fetchedBookings = await sl<BookingRemoteDataSource>().getUserBookings();
        } catch (e) {
          debugPrint('Error fetching user bookings: $e');
        }
      }

      if (mounted) {
        setState(() {
          _bookings = fetchedBookings;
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
    return b.bookingDate.isBefore(todayStart) || b.status.toLowerCase() == 'completed';
  }

  String _selectedWorkplaceFilter = 'all'; // 'all', 'independent', or specific salon name

  List<String> get _workplacesList {
    final Set<String> places = {'all', 'independent'};
    for (final b in _bookings) {
      if (b.salonName != null &&
          b.salonName!.trim().isNotEmpty &&
          b.salonName!.trim().toLowerCase() != 'null' &&
          b.salonName!.trim() != 'Անկախ մասնագետ') {
        places.add(b.salonName!.trim());
      }
    }
    return places.toList();
  }

  List<BookingModel> get _filteredBookings {
    List<BookingModel> result = List.from(_bookings);

    // 1. Workplace / Location Filter
    if (_selectedWorkplaceFilter != 'all') {
      if (_selectedWorkplaceFilter == 'independent') {
        result = result.where((b) {
          return b.salonName == null ||
              b.salonName!.trim().isEmpty ||
              b.salonName!.trim().toLowerCase() == 'null' ||
              b.salonName!.trim() == 'Անկախ մասնագետ';
        }).toList();
      } else {
        result = result.where((b) => (b.salonName ?? '').trim() == _selectedWorkplaceFilter).toList();
      }
    }

    // 2. Tab Filter
    if (_selectedTab == 1) {
      result = result.where((b) => _isToday(b)).toList();
    } else if (_selectedTab == 2) {
      result = result.where((b) => _isUpcoming(b)).toList();
    } else if (_selectedTab == 3) {
      result = result.where((b) => _isCompleted(b)).toList();
    } else if (_selectedTab == 4) {
      result = result.where((b) => _isCancelled(b)).toList();
    }

    // 3. Sorting
    if (_sortBy == 'date_asc') {
      result.sort((a, b) => a.bookingDate.compareTo(b.bookingDate));
    } else if (_sortBy == 'date_desc') {
      result.sort((a, b) => b.bookingDate.compareTo(a.bookingDate));
    } else if (_sortBy == 'price_desc') {
      result.sort((a, b) => b.price.compareTo(a.price));
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    List<BookingModel> workplaceBookings = List.from(_bookings);
    if (_selectedWorkplaceFilter != 'all') {
      if (_selectedWorkplaceFilter == 'independent') {
        workplaceBookings = workplaceBookings.where((b) {
          return b.salonName == null ||
              b.salonName!.trim().isEmpty ||
              b.salonName!.trim().toLowerCase() == 'null' ||
              b.salonName!.trim() == 'Անկախ մասնագետ';
        }).toList();
      } else {
        workplaceBookings = workplaceBookings.where((b) => (b.salonName ?? '').trim() == _selectedWorkplaceFilter).toList();
      }
    }

    final allCount = workplaceBookings.length;
    final todayCount = workplaceBookings.where((b) => _isToday(b)).length;
    final upcomingCount = workplaceBookings.where((b) => _isUpcoming(b)).length;
    final completedCount = workplaceBookings.where((b) => _isCompleted(b)).length;
    final cancelledCount = workplaceBookings.where((b) => _isCancelled(b)).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Column(
          children: [
            // ── TOP HEADER ──
            _buildHeaderBanner(workplaceBookings),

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
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF6E4AFF)))
                  : RefreshIndicator(
                      onRefresh: _loadBookingsData,
                      color: const Color(0xFF6E4AFF),
                      child: _filteredBookings.isEmpty
                          ? _buildEmptyState()
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                              itemCount: _filteredBookings.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 14),
                              itemBuilder: (ctx, index) => _buildBookingCard(_filteredBookings[index]),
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

  // ── 1. HEADER BANNER WITH STATS, LANGUAGE SWITCHER & SEARCH BAR ──
  Widget _buildHeaderBanner(List<BookingModel> currentBookings) {
    double totalRevenue = 0;
    for (final b in currentBookings) {
      if (!_isCancelled(b)) totalRevenue += b.price;
    }
    final formattedTotal = '${totalRevenue.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} ֏';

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
            color: const Color(0xFF6E4AFF)..withValues(alpha: 0.25),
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
                      child: const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _tr('Իմ Ամրագրումները', 'My Bookings', 'Мои Записи'),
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

              // Language Selector Menu
              ValueListenableBuilder<Locale>(
                valueListenable: LanguageController.instance,
                builder: (context, locale, _) {
                  final currentLang = LanguageController.instance.currentLanguage;
                  return PopupMenuButton<LanguageModel>(
                    onSelected: (lang) => LanguageController.instance.changeLanguage(lang.code),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    itemBuilder: (context) => LanguageModel.supportedLanguages.map((lang) {
                      final isSelected = lang.code == currentLang.code;
                      return PopupMenuItem<LanguageModel>(
                        value: lang,
                        child: Row(
                          children: [
                            Text(lang.flag, style: const TextStyle(fontSize: 18)),
                            const SizedBox(width: 10),
                            Text(
                              lang.name,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? const Color(0xFF6E4AFF) : const Color(0xFF1F2937),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(currentLang.flag, style: const TextStyle(fontSize: 14)),
                          const SizedBox(width: 4),
                          Text(
                            currentLang.code.toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 16),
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
                  _tr('Բոլոր այցելություններն ու ամրագրումները', 'All your visits & schedules', 'Все ваши записи и визиты'),
                  style: TextStyle(color: Colors.white..withValues(alpha: 0.9), fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  formattedTotal,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 2. WORKPLACE / LOCATION FILTER & STATUS TABS ──
  Widget _buildSearchAndFilterSection({
    required int allCount,
    required int todayCount,
    required int upcomingCount,
    required int completedCount,
    required int cancelledCount,
  }) {
    final workplaces = _workplacesList;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── WORKPLACE / LOCATION FILTER CHIPS ──
          if (workplaces.length > 1) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: workplaces.map((wp) {
                  final isSelected = _selectedWorkplaceFilter == wp;
                  String label;
                  IconData icon;
                  if (wp == 'all') {
                    label = _tr('Բոլոր վայրերը', 'All Locations', 'Все места');
                    icon = Icons.grid_view_rounded;
                  } else if (wp == 'independent') {
                    label = _tr('Անկախ / Տանը', 'Independent / Home', 'Частный / На дому');
                    icon = Icons.home_rounded;
                  } else {
                    label = wp;
                    icon = Icons.storefront_rounded;
                  }

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedWorkplaceFilter = wp),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF6E4AFF) : const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF6E4AFF) : const Color(0xFFE5E7EB),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon, size: 13, color: isSelected ? Colors.white : const Color(0xFF6E4AFF)),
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
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // ── SORT BUTTON & STATUS FILTER CHIPS ──
          Row(
            children: [
              PopupMenuButton<String>(
                onSelected: (val) => setState(() => _sortBy = val),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                icon: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: const Icon(Icons.tune_rounded, color: Color(0xFF6E4AFF), size: 18),
                ),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'date_asc',
                    child: Text(_tr('📅 Ամենամոտ ամսաթիվը', '📅 Nearest date', '📅 Ближайшая дата')),
                  ),
                  PopupMenuItem(
                    value: 'date_desc',
                    child: Text(_tr('⏳ Վերջին ավելացվածները', '⏳ Latest date', '⏳ Сначала новые')),
                  ),
                  PopupMenuItem(
                    value: 'price_desc',
                    child: Text(_tr('💲 Ըստ գնի (բարձրից)', '💲 Highest price', '💲 По цене (высокая)')),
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
                      _buildTabChip(index: 0, label: _tr('Բոլորը', 'All', 'Все'), count: allCount, icon: Icons.grid_view_rounded),
                      const SizedBox(width: 8),
                      _buildTabChip(index: 1, label: _tr('Այսօր', 'Today', 'Сегодня'), count: todayCount, icon: Icons.bolt_rounded, highlightColor: const Color(0xFF10B981)),
                      const SizedBox(width: 8),
                      _buildTabChip(index: 2, label: _tr('Առաջիկա', 'Upcoming', 'Предстоящие'), count: upcomingCount, icon: Icons.schedule_rounded, highlightColor: const Color(0xFF3B82F6)),
                      const SizedBox(width: 8),
                      _buildTabChip(index: 3, label: _tr('Ավարտված', 'Completed', 'Завершенные'), count: completedCount, icon: Icons.check_circle_outline_rounded),
                      const SizedBox(width: 8),
                      _buildTabChip(index: 4, label: _tr('Չեղարկված', 'Cancelled', 'Отмененные'), count: cancelledCount, icon: Icons.cancel_outlined, highlightColor: const Color(0xFFEF4444)),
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
            Icon(icon, size: 15, color: isSelected ? Colors.white : const Color(0xFF6B7280)),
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
                color: isSelected ? Colors.white.withValues(alpha: 0.25) : const Color(0xFFE5E7EB),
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
      statusText = b.isNoShow ? _tr('Չներկայացած', 'No Show', 'Не явился') : _tr('Չեղարկված', 'Cancelled', 'Отменено');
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

    final dateFormatted = '${b.bookingDate.day}/${b.bookingDate.month}/${b.bookingDate.year}';
    final priceStr = b.price.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
    final priceFormatted = '$priceStr ֏';

    final salonStr = b.salonName;
    final hasSalon = salonStr != null && salonStr.trim().isNotEmpty && salonStr.trim().toLowerCase() != 'null';
    final displaySalonName = hasSalon ? salonStr.trim() : _tr('Անկախ մասնագետ / Տանը', 'Independent / At Home', 'Частный / На дому');

    final serviceDisplayName = AppDictionary.translate(b.serviceName, LanguageController.instance.currentLanguageCode);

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

    final specStr = b.specialistName;
    final avatarLetter = _isSpecialist 
        ? clientName.substring(0, 1).toUpperCase()
        : (specStr.isNotEmpty ? specStr.substring(0, 1).toUpperCase() : 'S');
    final displayRoleName = _isSpecialist
        ? clientName
        : (specStr.isNotEmpty ? specStr : 'Specialist');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isToday ? const Color(0xFF10B981).withValues(alpha: 0.5) : const Color(0xFFF3F4F6),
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
            // Top Row: Specialist/Client info + Status Badge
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
                      color: isToday ? const Color(0xFF059669) : const Color(0xFF6E4AFF),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayRoleName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111827),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (_isSpecialist && clientPhone.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.phone_outlined, size: 13, color: Color(0xFF4B5563)),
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
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            hasSalon ? Icons.storefront_rounded : Icons.home_work_outlined,
                            size: 13,
                            color: hasSalon ? const Color(0xFF6E4AFF) : const Color(0xFF10B981),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              displaySalonName,
                              style: TextStyle(
                                fontSize: 11,
                                color: hasSalon ? const Color(0xFF6E4AFF) : const Color(0xFF10B981),
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                      const Icon(Icons.calendar_today_rounded, size: 14, color: Color(0xFF6E4AFF)),
                      const SizedBox(width: 6),
                      Text(
                        dateFormatted,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF374151)),
                      ),
                    ],
                  ),
                  Container(height: 14, width: 1, color: const Color(0xFFE5E7EB)),
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded, size: 14, color: Color(0xFF6E4AFF)),
                      const SizedBox(width: 6),
                      Text(
                        b.timeSlot,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF374151)),
                      ),
                    ],
                  ),
                  Container(height: 14, width: 1, color: const Color(0xFFE5E7EB)),
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 14, color: Color(0xFF6E4AFF)),
                      const SizedBox(width: 6),
                      Text(
                        '${b.durationMinutes} ${_tr('ր', 'min', 'мин')}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF374151)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Action Buttons Row (if active booking)
            if (!isCancelled && (isToday || isUpcoming)) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: TextButton(
                        onPressed: () => _confirmCancelBooking(b.id),
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFF2F3F8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          _tr('Չեղարկել', 'Cancel', 'Отменить'),
                          style: const TextStyle(
                            color: Color(0xFF505068),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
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
                  border: Border.all(color: const Color(0xFFFFD6D6), width: 1.5),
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
                _tr('Չեղարկե՞լ ամրագրումը', 'Cancel Booking?', 'Отменить запись?'),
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
                            await sl<BookingRemoteDataSource>().cancelBooking(bookingId);
                            _loadBookingsData();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(_tr('Ամրագրումը հաջողությամբ չեղարկվեց', 'Booking cancelled successfully', 'Запись успешно отменена')),
                                  backgroundColor: const Color(0xFF10B981),
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(_tr('Չեղարկումը ձախողվեց: $e', 'Cancellation failed: $e', 'Ошибка отмены: $e')),
                                  backgroundColor: const Color(0xFFFF4D4D),
                                ),
                              );
                            }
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

