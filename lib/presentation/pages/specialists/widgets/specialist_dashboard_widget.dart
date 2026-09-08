import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/app_dictionary.dart';
import '../../../../core/l10n/language_controller.dart';
import '../../../../core/l10n/language_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/auth_token_service.dart';
import '../../../../features/home/data/datasources/booking_remote_datasource.dart';
import '../../../../features/home/data/datasources/home_remote_datasource.dart';
import '../../../../features/home/data/models/booking_model.dart';
import '../../../../features/home/data/models/specialist_model.dart';

class SpecialistDashboardWidget extends StatefulWidget {
  const SpecialistDashboardWidget({super.key});

  @override
  State<SpecialistDashboardWidget> createState() => _SpecialistDashboardWidgetState();
}

class _SpecialistDashboardWidgetState extends State<SpecialistDashboardWidget> {
  String _selectedPeriod = '3months'; // 'today', 'week', 'month', '3months'
  bool _isLoading = true;
  String _specialistName = 'Մասնագետ';
  List<BookingModel> _allBookings = [];
  Set<String> _activeServiceNames = {};
  Map<String, Map<String, String>> _activeServiceTranslations = {};

  @override
  void initState() {
    super.initState();
    LanguageController.instance.addListener(_onLanguageChanged);
    _loadDashboardData();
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

  String _getDisplayServiceName(String rawName) {
    final lang = LanguageController.instance.currentLanguageCode;
    final key = rawName.trim().toLowerCase();

    if (_activeServiceTranslations.containsKey(key)) {
      final map = _activeServiceTranslations[key]!;
      return map[lang] ?? map['hy'] ?? rawName;
    }

    return AppDictionary.translate(rawName, lang);
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);
    try {
      final userData = await AuthTokenService.getUserData();
      String specialistId = '';
      String userEmail = '';
      String userPhone = '';
      if (userData != null) {
        _specialistName = userData['name'] ?? userData['fullName'] ?? userData['email']?.toString().split('@').first ?? 'Մասնագետ';
        specialistId = userData['specialistId']?.toString() ?? userData['id']?.toString() ?? userData['userId']?.toString() ?? '';
        userEmail = (userData['email'] ?? '').toString().trim().toLowerCase();
        userPhone = (userData['phone'] ?? '').toString().replaceAll(RegExp(r'\D'), '');
      }

      // Try matching exact Specialist record ID from HomeRemoteDataSource
      try {
        final specialists = await sl<HomeRemoteDataSource>().getSpecialists();
        SpecialistModel? match;
        for (final sp in specialists) {
          final spPhone = (sp.phone ?? '').replaceAll(RegExp(r'\D'), '');
          final spEmail = (sp.rawJson['email'] ?? '').toString().trim().toLowerCase();
          if (sp.id == specialistId ||
              (userEmail.isNotEmpty && spEmail == userEmail) ||
              (userPhone.isNotEmpty && spPhone.isNotEmpty && spPhone.contains(userPhone))) {
            match = sp;
            break;
          }
        }
        if (match != null) {
          specialistId = match.id;
          _specialistName = match.name;

          final jsonStr = match.rawJson['servicesJson'] ?? match.rawJson['ServicesJson'];
          if (jsonStr != null && jsonStr.toString().trim().isNotEmpty) {
            try {
              final list = List<Map<String, dynamic>>.from(jsonDecode(jsonStr.toString()));
              _activeServiceNames = {};
              _activeServiceTranslations = {};
              for (final s in list) {
                if (s['isActive'] == false) continue;
                final hy = (s['titleHy'] ?? s['nameHy'] ?? s['title'] ?? s['name'] ?? '').toString().trim();
                final en = (s['titleEn'] ?? s['nameEn'] ?? hy).toString().trim();
                final ru = (s['titleRu'] ?? s['nameRu'] ?? hy).toString().trim();

                if (hy.isNotEmpty || en.isNotEmpty || ru.isNotEmpty) {
                  final langMap = {
                    'hy': hy.isNotEmpty ? hy : (en.isNotEmpty ? en : ru),
                    'en': en.isNotEmpty ? en : (hy.isNotEmpty ? hy : ru),
                    'ru': ru.isNotEmpty ? ru : (hy.isNotEmpty ? hy : en),
                  };
                  for (final k in [hy, en, ru, s['title']?.toString(), s['name']?.toString()]) {
                    if (k != null && k.trim().isNotEmpty) {
                      final keyLower = k.trim().toLowerCase();
                      _activeServiceNames.add(keyLower);
                      _activeServiceTranslations[keyLower] = langMap;
                    }
                  }
                }
              }
            } catch (_) {}
          }
        }
      } catch (e) {
        debugPrint('Error matching specialist profile in dashboard: $e');
      }

      List<BookingModel> loadedBookings = [];
      // 1. Try to fetch specialist-specific bookings if specialistId exists
      if (specialistId.isNotEmpty) {
        try {
          loadedBookings = await sl<BookingRemoteDataSource>().getSpecialistBookings(specialistId);
        } catch (e) {
          debugPrint('Error getting specialist bookings by ID: $e');
        }
      }

      // 2. Fallback to getUserBookings if empty or not found by ID
      if (loadedBookings.isEmpty) {
        try {
          loadedBookings = await sl<BookingRemoteDataSource>().getUserBookings();
        } catch (e) {
          debugPrint('Error getting user bookings fallback: $e');
        }
      }

      // 3. Strictly enforce the 3-month (90 days) rolling window filter rule (excluding cancelled bookings)
      final cutoffDate = DateTime.now().subtract(const Duration(days: 90));
      _allBookings = loadedBookings
          .where((b) => b.bookingDate.isAfter(cutoffDate) && b.status.toLowerCase() != 'cancelled')
          .toList();

    } catch (e) {
      debugPrint('Error loading specialist dashboard: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── FILTERED BOOKINGS BASED ON SELECTED PERIOD ──
  List<BookingModel> get _filteredBookings {
    final now = DateTime.now();
    if (_selectedPeriod == 'today') {
      return _allBookings.where((b) =>
        b.bookingDate.year == now.year &&
        b.bookingDate.month == now.month &&
        b.bookingDate.day == now.day
      ).toList();
    } else if (_selectedPeriod == 'week') {
      final weekAgo = now.subtract(const Duration(days: 7));
      return _allBookings.where((b) => b.bookingDate.isAfter(weekAgo)).toList();
    } else if (_selectedPeriod == 'month') {
      return _allBookings.where((b) =>
        b.bookingDate.year == now.year &&
        b.bookingDate.month == now.month
      ).toList();
    }
    // Default '3months' tab - includes all 3-month rolling window bookings
    return _allBookings;
  }

  // ── REAL DATA CALCULATIONS ──
  double get _totalRevenue {
    return _filteredBookings.fold<double>(0.0, (sum, b) => sum + b.price);
  }

  int get _totalBookingsCount {
    return _filteredBookings.length;
  }

  double get _avgTicketPrice {
    if (_totalBookingsCount == 0) return 0.0;
    return _totalRevenue / _totalBookingsCount;
  }

  double get _occupancyRate {
    if (_filteredBookings.isEmpty) return 0.0;
    final totalMinutesBooked = _filteredBookings.fold<int>(0, (sum, b) => sum + b.durationMinutes);

    // Standard available work hours: 8 hours (480 mins) per day
    double availableMins = 480;
    if (_selectedPeriod == 'week') availableMins = 480 * 6; // 6 working days
    if (_selectedPeriod == 'month') availableMins = 480 * 24; // 24 working days
    if (_selectedPeriod == '3months') availableMins = 480 * 72; // 72 working days (3 months)

    final rate = (totalMinutesBooked / availableMins) * 100;
    return rate > 100 ? 100.0 : rate;
  }

  // Calculate real client retention rate (repeat clients / total unique clients)
  double get _clientRetentionRate {
    if (_filteredBookings.isEmpty) return 0.0;
    final clientMap = <String, int>{};
    for (final b in _filteredBookings) {
      final key = b.userEmail.isNotEmpty ? b.userEmail : b.userId;
      clientMap[key] = (clientMap[key] ?? 0) + 1;
    }
    final totalUnique = clientMap.length;
    if (totalUnique == 0) return 0.0;
    final repeatClients = clientMap.values.where((count) => count > 1).length;
    return (repeatClients / totalUnique) * 100;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    return Material(
      type: MaterialType.transparency,
      child: RefreshIndicator(
        onRefresh: _loadDashboardData,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderBanner(),
              const SizedBox(height: 20),
              _buildPeriodSelector(),
              const SizedBox(height: 20),
              _buildKpiGrid(),
              const SizedBox(height: 24),
              _buildRevenueChartSection(),
              const SizedBox(height: 24),
              _buildOccupancyHeatmap(),
              const SizedBox(height: 24),
              _buildTopServicesSection(),
              const SizedBox(height: 24),
              _buildTopClientsSection(),
              const SizedBox(height: 24),
              _buildAdditionalInsightsSection(),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  // ── 1. HEADER BANNER ──
  Widget _buildHeaderBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6E4AFF), Color(0xFF906CFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6E4AFF).withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const CircleAvatar(
              radius: 28,
              backgroundColor: Colors.white24,
              child: Icon(Icons.person_rounded, size: 32, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _tr('Բարև, ', 'Hello, ', 'Привет, '),
                      style: const TextStyle(color: Colors.white70, fontSize: 15),
                    ),
                    Flexible(
                      child: Text(
                        _specialistName,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _tr('Անալիտիկա և վիճակագրություն (3 ամիս)', 'Analytics & Stats (3 months)', 'Аналитика и статистика (3 мес)'),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<Locale>(
            valueListenable: LanguageController.instance,
            builder: (context, currentLocale, _) {
              final currentLang = LanguageModel.fromCode(currentLocale.languageCode);
              return Material(
                type: MaterialType.transparency,
                child: PopupMenuButton<String>(
                  onSelected: (code) {
                    LanguageController.instance.changeLanguage(code);
                  },
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  offset: const Offset(0, 44),
                  itemBuilder: (context) => LanguageModel.supportedLanguages.map((lang) {
                    final isSelected = lang.code == currentLang.code;
                    return PopupMenuItem<String>(
                      value: lang.code,
                      child: Row(
                        children: [
                          Text(lang.flag, style: const TextStyle(fontSize: 18)),
                          const SizedBox(width: 10),
                          Text(
                            lang.nativeName,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? const Color(0xFF6E4AFF) : const Color(0xFF1F2937),
                              fontSize: 13,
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
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── 2. PERIOD SELECTOR ──
  Widget _buildPeriodSelector() {
    final periods = [
      {'key': 'today', 'hy': 'Այսօր', 'en': 'Today', 'ru': 'Сегодня'},
      {'key': 'week', 'hy': 'Այս շաբաթ', 'en': 'This Week', 'ru': 'На этой неделе'},
      {'key': 'month', 'hy': 'Այս ամիս', 'en': 'This Month', 'ru': 'В этом месяце'},
      {'key': '3months', 'hy': '3 Ամիս (Ընդհանուր)', 'en': '3 Months', 'ru': '3 Месяца'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: periods.map((p) {
          final isSelected = _selectedPeriod == p['key'];
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () => setState(() => _selectedPeriod = p['key']!),
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF6E4AFF) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: isSelected ? null : Border.all(color: const Color(0xFFE5E7EB)),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: const Color(0xFF6E4AFF).withValues(alpha: 0.25),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    _tr(p['hy']!, p['en']!, p['ru']!),
                    style: TextStyle(
                      color: isSelected ? Colors.white : const Color(0xFF4B5563),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── 3. KPI CARDS GRID (REAL DATA) ──
  Widget _buildKpiGrid() {
    final revenueFormatted = '${_totalRevenue.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} ֏';
    final avgPriceFormatted = '${_avgTicketPrice.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} ֏';
    final retentionFormatted = '${_clientRetentionRate.toStringAsFixed(0)}%';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth <= 360;
        return GridView.count(
          crossAxisCount: isNarrow ? 1 : 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: isNarrow ? 2.4 : 1.1,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            // Revenue Card
            _buildKpiCard(
              title: _tr('Եկամուտ (Կանխիկ)', 'Revenue (Cash)', 'Доход (Наличные)'),
              value: revenueFormatted,
              subtitle: '${_tr('Միջին չեկ', 'Avg ticket', 'Средний чек')}: $avgPriceFormatted',
              icon: Icons.payments_rounded,
              iconColor: const Color(0xFF10B981),
              badgeText: _tr('Կանխիկ', 'Cash', 'Наличные'),
              badgeColor: const Color(0xFFD1FAE5),
              badgeTextColor: const Color(0xFF047857),
            ),
            // Occupancy Card
            _buildKpiCard(
              title: _tr('Զբաղվածություն', 'Occupancy', 'Занятость'),
              value: '${_occupancyRate.toStringAsFixed(0)}%',
              subtitle: _tr('Ծանրաբեռնվածություն', 'Workload', 'Нагрузка'),
              icon: Icons.pie_chart_rounded,
              iconColor: const Color(0xFFF59E0B),
              badgeText: _occupancyRate >= 70 ? 'High' : 'Normal',
              badgeColor: const Color(0xFFFEF3C7),
              badgeTextColor: const Color(0xFFB45309),
            ),
            // Total Appointments
            _buildKpiCard(
              title: _tr('Ամրագրումներ', 'Appointments', 'Записи'),
              value: '$_totalBookingsCount',
              subtitle: _tr('Ամրագրումների քանակ', 'Total count', 'Количество записей'),
              icon: Icons.calendar_month_rounded,
              iconColor: const Color(0xFF6E4AFF),
              badgeText: _tr('Իրական', 'Real', 'Реальные'),
              badgeColor: const Color(0xFFEDE9FE),
              badgeTextColor: const Color(0xFF6D28D9),
            ),
            // Retention Rate
            _buildKpiCard(
              title: _tr('Վերադարձելիություն', 'Retention', 'Возвратность'),
              value: retentionFormatted,
              subtitle: _tr('Կրկնվող հաճախորդներ', 'Repeat clients', 'Постоянные клиенты'),
              icon: Icons.repeat_rounded,
              iconColor: const Color(0xFF3B82F6),
              badgeText: _tr('Հաճախորդներ', 'Clients', 'Клиенты'),
              badgeColor: const Color(0xFFDBEAFE),
              badgeTextColor: const Color(0xFF1D4ED8),
            ),
          ],
        );
      },
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required String badgeText,
    required Color badgeColor,
    required Color badgeTextColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(color: badgeTextColor, fontSize: 9.5, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 1),
              Text(
                title,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF6B7280)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 9.5, color: Color(0xFF9CA3AF)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ── 4. REVENUE VISUAL CHART SECTION (REAL DATA) ──
  Widget _buildRevenueChartSection() {
    // Calculate actual revenue per weekday (1..7)
    final weekdayRev = <int, double>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0};
    for (final b in _filteredBookings) {
      final wd = b.bookingDate.weekday; // 1=Mon, 7=Sun
      weekdayRev[wd] = (weekdayRev[wd] ?? 0) + b.price;
    }

    double maxVal = 1;
    for (final val in weekdayRev.values) {
      if (val > maxVal) maxVal = val;
    }

    final dayLabels = [
      {'wd': 1, 'label': _tr('Երկ', 'Mon', 'Пн')},
      {'wd': 2, 'label': _tr('Երք', 'Tue', 'Вт')},
      {'wd': 3, 'label': _tr('Չրք', 'Wed', 'Ср')},
      {'wd': 4, 'label': _tr('Հնգ', 'Thu', 'Чт')},
      {'wd': 5, 'label': _tr('Ուրբ', 'Fri', 'Пт')},
      {'wd': 6, 'label': _tr('Շբթ', 'Sat', 'Сб')},
      {'wd': 7, 'label': _tr('Կիր', 'Sun', 'Вс')},
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _tr('Եկամտի դինամիկան', 'Revenue Overview', 'Динамика доходов'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _tr('Իրական տվյալներ ըստ շաբաթվա օրերի', 'Real data by weekday', 'Реальные данные по дням'),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.bar_chart_rounded, size: 20, color: Color(0xFF6E4AFF)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 140,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: dayLabels.map((d) {
                final wd = d['wd'] as int;
                final rev = weekdayRev[wd] ?? 0.0;
                final double h = maxVal == 0 ? 0.05 : (rev / maxVal).clamp(0.05, 1.0);
                final bool isPeak = rev > 0 && rev == maxVal;

                final amountStr = rev >= 1000 ? '${(rev / 1000).toStringAsFixed(0)}k' : '${rev.toInt()}';

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      rev > 0 ? amountStr : '0',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isPeak ? const Color(0xFF6E4AFF) : const Color(0xFF9CA3AF),
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      width: 22,
                      height: 90 * h,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isPeak
                              ? [const Color(0xFF6E4AFF), const Color(0xFF906CFF)]
                              : [const Color(0xFFE5E7EB), const Color(0xFFD1D5DB)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      d['label'] as String,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isPeak ? FontWeight.bold : FontWeight.w500,
                        color: isPeak ? const Color(0xFF111827) : const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: Color(0xFFF3F4F6)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.payments_outlined, size: 16, color: Color(0xFF10B981)),
              const SizedBox(width: 8),
              Text(
                _tr('💵 100% Կանխիկ / Տեղում վճարում', '💵 100% Cash / In-person payment', '💵 100% Наличный расчет'),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 5. OCCUPANCY HEATMAP (REAL DATA BY TIME SLOTS) ──
  Widget _buildOccupancyHeatmap() {
    int morningCount = 0;
    int afternoonCount = 0;
    int eveningCount = 0;

    for (final b in _filteredBookings) {
      final hour = b.bookingDate.hour;
      // Also try parsing timeSlot if present (e.g., "10:30")
      int slotHour = hour;
      if (b.timeSlot.isNotEmpty && b.timeSlot.contains(':')) {
        final parts = b.timeSlot.split(':');
        final parsed = int.tryParse(parts[0]);
        if (parsed != null) slotHour = parsed;
      }

      if (slotHour >= 8 && slotHour < 12) {
        morningCount++;
      } else if (slotHour >= 12 && slotHour < 16) {
        afternoonCount++;
      } else {
        eveningCount++;
      }
    }

    final total = _totalBookingsCount == 0 ? 1 : _totalBookingsCount;
    final morningPct = _totalBookingsCount == 0 ? 0 : ((morningCount / total) * 100).round();
    final afternoonPct = _totalBookingsCount == 0 ? 0 : ((afternoonCount / total) * 100).round();
    final eveningPct = _totalBookingsCount == 0 ? 0 : ((eveningCount / total) * 100).round();

    final slots = [
      {'time': '09:00 - 12:00', 'label': _tr('Առավոտ', 'Morning', 'Утро'), 'pct': morningPct, 'icon': Icons.wb_twilight_rounded},
      {'time': '12:00 - 16:00', 'label': _tr('Կեսօր (Պիկ)', 'Afternoon (Peak)', 'День (Пик)'), 'pct': afternoonPct, 'icon': Icons.wb_sunny_rounded},
      {'time': '16:00 - 20:00', 'label': _tr('Երեկո', 'Evening', 'Вечер'), 'pct': eveningPct, 'icon': Icons.nightlight_round},
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _tr('Զբաղվածություն ըստ ժամերի', 'Workload & Time Slots', 'Занятость по часам'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _tr('Իրական ամրագրումներ ըստ ժամային միջակայքերի', 'Real booking time distribution', 'Распределение реальных записей'),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.access_time_filled_rounded, size: 14, color: Color(0xFFD97706)),
                    const SizedBox(width: 4),
                    Text(
                      '${_occupancyRate.toStringAsFixed(0)}% Occupied',
                      style: const TextStyle(color: Color(0xFFB45309), fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...slots.map((s) {
            final int pct = s['pct'] as int;
            final bool isMax = pct > 0 && pct == [morningPct, afternoonPct, eveningPct].reduce((a, b) => a > b ? a : b);
            return Padding(
              padding: const EdgeInsets.only(bottom: 14.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(s['icon'] as IconData, size: 16, color: isMax ? const Color(0xFFF59E0B) : const Color(0xFF6B7280)),
                          const SizedBox(width: 8),
                          Text(
                            s['time'] as String,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '(${s['label']})',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                          ),
                        ],
                      ),
                      Text(
                        '$pct%',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isMax ? const Color(0xFFD97706) : const Color(0xFF4B5563),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: pct == 0 ? 0.02 : pct / 100.0,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFF3F4F6),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isMax ? const Color(0xFFF59E0B) : const Color(0xFF6E4AFF),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── 6. TOP REQUESTED SERVICES (REAL DATA CALCULATION) ──
  Widget _buildTopServicesSection() {
    // Group real bookings by serviceName
    final serviceStats = <String, Map<String, dynamic>>{};
    for (final b in _filteredBookings) {
      final sName = b.serviceName.isEmpty ? _tr('Ծառայություն', 'Service', 'Услуга') : b.serviceName;

      // Skip services that have been deleted by the specialist from their active services list
      if (_activeServiceNames.isNotEmpty) {
        final sNameLower = sName.trim().toLowerCase();
        final isMatchingActive = _activeServiceNames.any((active) =>
            active == sNameLower ||
            AppDictionary.translate(active, 'hy').toLowerCase() == AppDictionary.translate(sNameLower, 'hy').toLowerCase());
        if (!isMatchingActive) continue;
      }

      if (!serviceStats.containsKey(sName)) {
        serviceStats[sName] = {'name': sName, 'count': 0, 'revenue': 0.0};
      }
      serviceStats[sName]!['count'] = (serviceStats[sName]!['count'] as int) + 1;
      serviceStats[sName]!['revenue'] = (serviceStats[sName]!['revenue'] as double) + b.price;
    }

    final sortedServices = serviceStats.values.toList()
      ..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));

    final medals = ['🥇', '🥈', '🥉', '4', '5'];
    final colors = [const Color(0xFFEC4899), const Color(0xFF6E4AFF), const Color(0xFF10B981), const Color(0xFFF59E0B), const Color(0xFF3B82F6)];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _tr('Ամենապահանջված ծառայություններ', 'Top Requested Services', 'Самые популярные услуги'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _tr('Հիմնված իրական ամրագրումների վրա', 'Based on real bookings', 'На основе реальных записей'),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.workspace_premium_rounded, color: Color(0xFFF59E0B), size: 24),
            ],
          ),
          const SizedBox(height: 18),
          if (sortedServices.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Column(
                  children: [
                    const Icon(Icons.design_services_outlined, size: 40, color: Color(0xFFD1D5DB)),
                    const SizedBox(height: 8),
                    Text(
                      _tr('Այս ժամանակահատվածում ամրագրված ծառայություններ չկան', 'No services booked in this period', 'Нет записей за этот период'),
                      style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ...sortedServices.take(5).toList().asMap().entries.map((entry) {
              final idx = entry.key;
              final serv = entry.value;
              final String name = serv['name'] as String;
              final int count = serv['count'] as int;
              final double rev = serv['revenue'] as double;
              final double pct = _totalRevenue == 0 ? 0.0 : (rev / _totalRevenue).clamp(0.05, 1.0);
              final rank = idx < medals.length ? medals[idx] : '${idx + 1}';
              final color = colors[idx % colors.length];

              final revFormatted = '${rev.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} ֏';

              return Padding(
                padding: const EdgeInsets.only(bottom: 14.0),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFC),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            rank,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _getDisplayServiceName(name),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                revFormatted,
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
                              ),
                              Text(
                                '$count ${_tr('ամրագրում', 'bookings', 'записей')}',
                                style: const TextStyle(fontSize: 10, color: Color(0xFF6B7280)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 6,
                          backgroundColor: const Color(0xFFE5E7EB),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  // ── 7. TOP REGULAR CLIENTS (REAL DATA CALCULATION) ──
  Widget _buildTopClientsSection() {
    // Group real bookings by client (userEmail or userId)
    final clientStats = <String, Map<String, dynamic>>{};
    for (final b in _filteredBookings) {
      final key = b.userEmail.isNotEmpty ? b.userEmail : b.userId;
      if (key.isEmpty) continue;

      if (!clientStats.containsKey(key)) {
        String displayName = key.contains('@') ? key.split('@').first : 'Հաճախորդ';
        if (displayName.length > 1) {
          displayName = '${displayName[0].toUpperCase()}${displayName.substring(1)}';
        }
        clientStats[key] = {
          'email': b.userEmail,
          'name': displayName,
          'visits': 0,
          'spent': 0.0,
          'lastDate': b.bookingDate,
        };
      }
      clientStats[key]!['visits'] = (clientStats[key]!['visits'] as int) + 1;
      clientStats[key]!['spent'] = (clientStats[key]!['spent'] as double) + b.price;
      if ((b.bookingDate).isAfter(clientStats[key]!['lastDate'] as DateTime)) {
        clientStats[key]!['lastDate'] = b.bookingDate;
      }
    }

    final sortedClients = clientStats.values.toList()
      ..sort((a, b) => (b['visits'] as int).compareTo(a['visits'] as int));

    final avatarColors = [const Color(0xFF6E4AFF), const Color(0xFFEC4899), const Color(0xFF10B981), const Color(0xFFF59E0B)];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _tr('Ամենաշատ եկող հաճախորդներ', 'Top Regular Clients', 'Постоянные клиенты'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _tr('Իրական հաճախորդների վիճակագրություն (3 ամիս)', 'Real client statistics (3 months)', 'Реальная статистика клиентов (3 мес)'),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.stars_rounded, color: Color(0xFF6E4AFF), size: 24),
            ],
          ),
          const SizedBox(height: 16),
          if (sortedClients.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Column(
                  children: [
                    const Icon(Icons.people_outline_rounded, size: 40, color: Color(0xFFD1D5DB)),
                    const SizedBox(height: 8),
                    Text(
                      _tr('Այս ժամանակահատվածում հաճախորդներ չկան', 'No client data for this period', 'Нет данных о клиентах'),
                      style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ...sortedClients.take(5).toList().asMap().entries.map((entry) {
              final idx = entry.key;
              final c = entry.value;
              final String name = c['name'] as String;
              final int visits = c['visits'] as int;
              final double spent = c['spent'] as double;
              final DateTime lastDate = c['lastDate'] as DateTime;
              final color = avatarColors[idx % avatarColors.length];

              final initials = name.length >= 2 ? name.substring(0, 2).toUpperCase() : name.toUpperCase();
              final spentFormatted = '${spent.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} ֏';
              final dateFormatted = '${lastDate.day}/${lastDate.month}/${lastDate.year}';

              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFC),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: color.withValues(alpha: 0.15),
                        child: Text(
                          initials,
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$visits ${_tr('այցելություն', 'visits', 'визитов')} • ${_tr('Վերջինը', 'Last', 'Posl')}: $dateFormatted',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            spentFormatted,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              visits >= 3 ? 'Regular' : 'Client',
                              style: const TextStyle(color: Color(0xFFB45309), fontSize: 9, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  // ── 8. ADDITIONAL SUGGESTIONS & INSIGHTS ──
  Widget _buildAdditionalInsightsSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E2337), Color(0xFF2A2E45)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb_rounded, color: Color(0xFFF59E0B), size: 22),
              const SizedBox(width: 8),
              Text(
                _tr('Վերլուծություն և Խորհուրդներ', 'Insights & Recommendations', 'Анализ и рекомендация'),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildInsightRow(
            icon: Icons.history_rounded,
            iconColor: const Color(0xFF3B82F6),
            title: _tr('3 ամսվա ռոտացիայի պահպանում', '3-month history retained', 'Хранение за 3 месяца'),
            desc: _tr('Տվյալները ինքնաշխատ պահպանվում են վերջին 90 օրերի համար', 'Bookings and statistics are stored for 90 rolling days.', 'Данные хранятся за последние 90 дней.'),
          ),
          const SizedBox(height: 12),
          _buildInsightRow(
            icon: Icons.payments_rounded,
            iconColor: const Color(0xFF10B981),
            title: _tr('100% Կանխիկ/Տեղում վճարումներ', '100% Cash / In-person payment', '100% Наличный расчет'),
            desc: _tr('Բոլոր գումարները ստացվում են անմիջապես հաճախորդներից', 'All transactions are collected in person.', 'Все оплаты принимаются на месте.'),
          ),
          const SizedBox(height: 12),
          _buildInsightRow(
            icon: Icons.trending_up_rounded,
            iconColor: const Color(0xFF6E4AFF),
            title: _tr('Ծանրաբեռնվածության օպտիմալացում', 'Workload Optimization', 'Оптимизация нагрузки'),
            desc: _tr('Ավելացրեք ազատ տեղեր պիկ ժամերին եկամուտը մեծացնելու համար', 'Add slots during peak hours to maximize earnings.', 'Добавьте места в пиковые часы.'),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightRow({required IconData icon, required Color iconColor, required String title, required String desc}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: iconColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 3),
              Text(
                desc,
                style: const TextStyle(fontSize: 11, color: Colors.white70, height: 1.3),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
