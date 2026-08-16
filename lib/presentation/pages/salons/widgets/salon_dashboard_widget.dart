import 'package:flutter/material.dart';
import '../../../../core/services/auth_token_service.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../features/home/data/datasources/home_remote_datasource.dart';
import '../../../../features/home/data/models/salon_model.dart';
import '../salon_details_page.dart';


class SalonDashboardWidget extends StatefulWidget {
  const SalonDashboardWidget({super.key});

  @override
  State<SalonDashboardWidget> createState() => _SalonDashboardWidgetState();
}

class _SalonDashboardWidgetState extends State<SalonDashboardWidget> {
  String _selectedBranch = 'All Branches';
  String _selectedPeriod = 'May 12 – May 18, 2025';
  String _chartPeriod = 'This Week';
  String _salonName = 'Beauty House';

  List<String> _branchOptions = ['All Branches', 'Komitas Branch', 'Kentron Branch', 'Arabkir Branch'];
  final List<String> _periodOptions = ['May 12 – May 18, 2025', 'Today', 'This Week', 'This Month', '3 Months'];
  final List<String> _chartPeriodOptions = ['This Week', 'This Month', '3 Months'];

  List<Map<String, dynamic>> _branchesData = [];

  @override
  void initState() {
    super.initState();
    _loadSalonData();
  }

  Future<void> _loadSalonData() async {
    try {
      final userData = await AuthTokenService.getUserData();
      if (userData != null) {
        _salonName = userData['name'] ?? userData['fullName'] ?? userData['organizationName'] ?? 'Beauty House';
      }

      // Load remote salons if available
      try {
        final salons = await sl<HomeRemoteDataSource>().getSalons();
        if (salons.isNotEmpty) {
          final loadedBranches = salons.map((s) {
            final revenue = 900000 + (s.name.hashCode.abs() % 1500000);
            final bookings = 25 + (s.name.hashCode.abs() % 40);
            return {
              'id': s.id,
              'name': s.name,
              'address': (s.address != null && s.address!.isNotEmpty) ? s.address! : 'Yerevan',
              'revenue': '֏ ${revenue.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}',
              'revenueGrowth': '+${(8 + (s.name.hashCode % 10)) / 10 + 8}%',
              'bookings': '$bookings',
              'completionRate': '${80 + (s.name.hashCode % 15)}%',
              'specialists': '${5 + (s.name.hashCode % 5)}',
              'services': '${18 + (s.name.hashCode % 12)}',
              'status': 'Active',
              'model': s,
            };
          }).toList();

          if (mounted) {
            setState(() {
              _branchesData = loadedBranches;
              _branchOptions = ['All Branches', ...loadedBranches.map((b) => b['name'].toString())];
            });
          }
        }
      } catch (_) {}

      // Fallback default branches if empty
      if (_branchesData.isEmpty) {
        _branchesData = [
          {
            'id': 'b1',
            'name': 'Komitas Branch',
            'address': 'Komitas 15, Yerevan',
            'revenue': '֏ 1,850,000',
            'revenueGrowth': '↑ 12.5%',
            'bookings': '42',
            'completionRate': '88%',
            'specialists': '6',
            'services': '24',
            'status': 'Active',
          },
          {
            'id': 'b2',
            'name': 'Kentron Branch',
            'address': 'Tumanyan 8, Yerevan',
            'revenue': '֏ 2,100,000',
            'revenueGrowth': '↑ 15.3%',
            'bookings': '51',
            'completionRate': '90%',
            'specialists': '7',
            'services': '28',
            'status': 'Active',
          },
          {
            'id': 'b3',
            'name': 'Arabkir Branch',
            'address': 'Komitas 45, Yerevan',
            'revenue': '֏ 900,000',
            'revenueGrowth': '↑ 8.1%',
            'bookings': '28',
            'completionRate': '82%',
            'specialists': '5',
            'services': '20',
            'status': 'Active',
          },
        ];
      }
    } catch (_) {
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isDesktop = width >= 1024;
        final isTablet = width >= 700 && width < 1024;
        final isMobileSmall = width < 400;

        return Container(
          color: const Color(0xFFF8F9FD),
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 28 : (isTablet ? 20 : 12),
              vertical: isDesktop ? 24 : 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. TOP HEADER & CONTEXT SWITCHER BAR
                _buildTopHeader(isDesktop, isTablet, isMobileSmall),
                const SizedBox(height: 20),

                // 2. GREETING BANNER
                _buildGreetingSection(isDesktop),
                const SizedBox(height: 20),

                // 3. STAT CARDS GRID (4 KPI Cards)
                _buildStatCardsGrid(width),
                const SizedBox(height: 24),

                // 4. MAIN DASHBOARD CONTENT (Charts + Bookings Feed + Top Performer/Quick Actions)
                if (isDesktop)
                  _buildDesktopMiddleSection()
                else
                  _buildMobileMiddleSection(width),

                const SizedBox(height: 28),

                // 5. BRANCH PERFORMANCE TABLE
                _buildBranchPerformanceSection(width),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }

  // ------------------ TOP HEADER ------------------
  Widget _buildTopHeader(bool isDesktop, bool isTablet, bool isMobileSmall) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        // Left: Logo & Brand Title
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7557FF), Color(0xFF5A3AE0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7557FF).withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _salonName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                    letterSpacing: -0.3,
                  ),
                ),
                const Text(
                  'Salon Management',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),

        // Right Controls: Branch Dropdown, Date Picker, Bell, Owner Avatar
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            // Branch Dropdown Selector
            Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE5E7EB)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _branchOptions.contains(_selectedBranch) ? _selectedBranch : _branchOptions.first,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF6B7280), size: 18),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1F2937)),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedBranch = val);
                  },
                  items: _branchOptions.map((b) {
                    return DropdownMenuItem<String>(
                      value: b,
                      child: Text(b),
                    );
                  }).toList(),
                ),
              ),
            ),

            // Date Range Dropdown Picker
            Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE5E7EB)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedPeriod,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF6B7280), size: 18),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1F2937)),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedPeriod = val);
                  },
                  items: _periodOptions.map((p) {
                    return DropdownMenuItem<String>(
                      value: p,
                      child: Text(p),
                    );
                  }).toList(),
                ),
              ),
            ),

            // Notifications Bell Icon
            Stack(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: const Icon(Icons.notifications_none_rounded, color: Color(0xFF4B5563), size: 20),
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),

            // Owner Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircleAvatar(
                    radius: 14,
                    backgroundImage: NetworkImage('https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=150'),
                    backgroundColor: Color(0xFF7557FF),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Owner',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
                      ),
                      Text(
                        _salonName,
                        style: const TextStyle(fontSize: 10, color: Color(0xFF6B7280)),
                      ),
                    ],
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF6B7280)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ------------------ GREETING SECTION ------------------
  Widget _buildGreetingSection(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Good morning, $_salonName! ',
              style: TextStyle(
                fontSize: isDesktop ? 24 : 20,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF111827),
                letterSpacing: -0.5,
              ),
            ),
            const Text('👋', style: TextStyle(fontSize: 22)),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          "Here's what's happening with your business today.",
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFF6B7280),
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  // ------------------ STAT CARDS GRID ------------------
  Widget _buildStatCardsGrid(double screenWidth) {
    int crossAxisCount = 4;
    if (screenWidth < 600) {
      crossAxisCount = 1;
    } else if (screenWidth < 1100) {
      crossAxisCount = 2;
    }

    final cards = [
      _buildStatCard(
        title: 'Total Revenue',
        value: '֏ 4,850,000',
        subtitle: '↑ 14.2% vs last month',
        subtitleColor: const Color(0xFF16A34A),
        icon: Icons.attach_money_rounded,
        iconBg: const Color(0xFFF3E8FF),
        iconColor: const Color(0xFF7557FF),
      ),
      _buildStatCard(
        title: 'Total Bookings',
        value: '412',
        subtitle: '88% completed',
        subtitleColor: const Color(0xFF16A34A),
        icon: Icons.calendar_today_rounded,
        iconBg: const Color(0xFFEFF6FF),
        iconColor: const Color(0xFF3B82F6),
      ),
      _buildStatCard(
        title: 'Services Provided',
        value: '528',
        subtitle: 'Top: Hair Coloring',
        subtitleColor: const Color(0xFF6B7280),
        icon: Icons.content_cut_rounded,
        iconBg: const Color(0xFFDCFCE7),
        iconColor: const Color(0xFF16A34A),
      ),
      _buildStatCard(
        title: 'Active Specialists',
        value: '18',
        subtitle: 'Across 3 branches',
        subtitleColor: const Color(0xFF6B7280),
        icon: Icons.people_outline_rounded,
        iconBg: const Color(0xFFFFEDD5),
        iconColor: const Color(0xFFEA580C),
      ),
    ];

    if (crossAxisCount == 1) {
      return Column(
        children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 12), child: c)).toList(),
      );
    }

    return GridView.count(
      crossAxisCount: crossAxisCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: screenWidth > 1200 ? 2.4 : (screenWidth > 800 ? 2.1 : 1.8),
      children: cards,
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required String subtitle,
    required Color subtitleColor,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F0F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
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
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF6B7280),
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111827),
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: subtitleColor,
            ),
          ),
        ],
      ),
    );
  }

  // ------------------ DESKTOP MIDDLE SECTION ------------------
  Widget _buildDesktopMiddleSection() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column (Chart + Today's Bookings)
        Expanded(
          flex: 7,
          child: Column(
            children: [
              _buildRevenueChartCard(),
              const SizedBox(height: 20),
              _buildTodaysBookingsCard(),
            ],
          ),
        ),

        const SizedBox(width: 20),

        // Right Column (Top Performer + Quick Actions)
        Expanded(
          flex: 3,
          child: Column(
            children: [
              _buildTopPerformerCard(),
              const SizedBox(height: 20),
              _buildQuickActionsCard(),
            ],
          ),
        ),
      ],
    );
  }

  // ------------------ MOBILE MIDDLE SECTION ------------------
  Widget _buildMobileMiddleSection(double width) {
    return Column(
      children: [
        _buildRevenueChartCard(),
        const SizedBox(height: 16),
        _buildTodaysBookingsCard(),
        const SizedBox(height: 16),
        _buildTopPerformerCard(),
        const SizedBox(height: 16),
        _buildQuickActionsCard(),
      ],
    );
  }

  // ------------------ REVENUE CHART CARD ------------------
  Widget _buildRevenueChartCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0F0F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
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
              const Text(
                'Revenue Overview',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _chartPeriod,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF6B7280)),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF374151)),
                    onChanged: (val) {
                      if (val != null) setState(() => _chartPeriod = val);
                    },
                    items: _chartPeriodOptions.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Custom Painted Smooth Line Chart
          SizedBox(
            height: 220,
            width: double.infinity,
            child: CustomPaint(
              painter: SmoothRevenueChartPainter(),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------ TODAY'S BOOKINGS CARD ------------------
  Widget _buildTodaysBookingsCard() {
    final bookings = [
      {
        'time': '10:00 AM',
        'name': 'Anna S.',
        'avatar': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=150',
        'service': 'Hair Coloring',
        'branch': 'Komitas Branch',
        'status': 'Pending',
        'statusColor': const Color(0xFFF59E0B),
        'statusBg': const Color(0xFFFEF3C7),
      },
      {
        'time': '11:30 AM',
        'name': 'Mariam H.',
        'avatar': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
        'service': 'Manicure',
        'branch': 'Kentron Branch',
        'status': 'Confirmed',
        'statusColor': const Color(0xFF16A34A),
        'statusBg': const Color(0xFFDCFCE7),
      },
      {
        'time': '01:00 PM',
        'name': 'Lilit M.',
        'avatar': 'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=150',
        'service': 'Facial Treatment',
        'branch': 'Arabkir Branch',
        'status': 'Confirmed',
        'statusColor': const Color(0xFF16A34A),
        'statusBg': const Color(0xFFDCFCE7),
      },
      {
        'time': '02:30 PM',
        'name': 'Nune A.',
        'avatar': 'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=150',
        'service': 'Haircut & Styling',
        'branch': 'Komitas Branch',
        'status': 'Completed',
        'statusColor': const Color(0xFF2563EB),
        'statusBg': const Color(0xFFDBEAFE),
      },
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0F0F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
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
              const Text(
                "Today's Bookings",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              TextButton(
                onPressed: () {},
                style: TextButton.styleFrom(padding: EdgeInsets.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                child: const Text(
                  'View Calendar',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF7557FF)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: bookings.length,
            separatorBuilder: (_, __) => const Divider(height: 20, color: Color(0xFFF3F4F6)),
            itemBuilder: (ctx, idx) {
              final b = bookings[idx];
              return Row(
                children: [
                  // Time
                  SizedBox(
                    width: 68,
                    child: Text(
                      b['time'] as String,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF374151)),
                    ),
                  ),

                  // Avatar
                  CircleAvatar(
                    radius: 16,
                    backgroundImage: NetworkImage(b['avatar'] as String),
                  ),
                  const SizedBox(width: 10),

                  // Name & Service & Branch
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b['name'] as String,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                        ),
                        Text(
                          '${b['service']} • ${b['branch']}',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: b['statusBg'] as Color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      b['status'] as String,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: b['statusColor'] as Color,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),

          // Footer link
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {},
              icon: const Text('View all bookings', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF7557FF))),
              label: const Icon(Icons.arrow_forward_rounded, size: 14, color: Color(0xFF7557FF)),
              style: TextButton.styleFrom(padding: EdgeInsets.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------ TOP PERFORMER CARD ------------------
  Widget _buildTopPerformerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0F0F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: const [
              Icon(Icons.emoji_events_rounded, color: Color(0xFF7557FF), size: 18),
              SizedBox(width: 6),
              Text(
                'Top Performer',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          const CircleAvatar(
            radius: 36,
            backgroundImage: NetworkImage('https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=200'),
          ),
          const SizedBox(height: 12),

          const Text(
            'Anna Sargsyan',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
          ),
          const SizedBox(height: 4),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFF4EEFF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Top Specialist',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF7557FF)),
            ),
          ),
          const SizedBox(height: 14),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: const [
              Column(
                children: [
                  Text('94 bookings', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF374151))),
                  SizedBox(height: 2),
                  Text('Completed', style: TextStyle(fontSize: 10, color: Color(0xFF9CA3AF))),
                ],
              ),
              SizedBox(height: 24, child: VerticalDivider(color: Color(0xFFE5E7EB))),
              Column(
                children: [
                  Text('֏ 780,000 revenue', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF374151))),
                  SizedBox(height: 2),
                  Text('Generated', style: TextStyle(fontSize: 10, color: Color(0xFF9CA3AF))),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------ QUICK ACTIONS CARD ------------------
  Widget _buildQuickActionsCard() {
    final actions = [
      {'title': 'Add New Specialist', 'icon': Icons.add_rounded},
      {'title': 'Add New Branch', 'icon': Icons.add_rounded},
      {'title': 'Add New Service', 'icon': Icons.add_rounded},
      {'title': 'Create Discount', 'icon': Icons.add_rounded},
      {'title': 'Manage Resources', 'icon': Icons.add_rounded},
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0F0F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.bolt_rounded, color: Color(0xFF7557FF), size: 18),
              SizedBox(width: 6),
              Text(
                'Quick Actions',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          ...actions.map((act) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${act['title']} action triggered'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4EEFF).withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF7557FF).withValues(alpha: 0.15)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        act['title'] as String,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF5A3AE0)),
                      ),
                      Icon(act['icon'] as IconData, size: 16, color: const Color(0xFF7557FF)),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ------------------ BRANCH PERFORMANCE TABLE ------------------
  Widget _buildBranchPerformanceSection(double screenWidth) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0F0F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Branch Performance',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 18),

          // Scrollable table for small screens
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: screenWidth < 800 ? 700 : screenWidth - 80),
              child: DataTable(
                columnSpacing: 24,
                horizontalMargin: 0,
                headingRowHeight: 40,
                dataRowMinHeight: 64,
                dataRowMaxHeight: 64,
                headingRowColor: WidgetStateProperty.all(Colors.transparent),
                columns: const [
                  DataColumn(label: Text('Branch', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6B7280)))),
                  DataColumn(label: Text('Revenue', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6B7280)))),
                  DataColumn(label: Text('Bookings', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6B7280)))),
                  DataColumn(label: Text('Specialists', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6B7280)))),
                  DataColumn(label: Text('Services', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6B7280)))),
                  DataColumn(label: Text('Status', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6B7280)))),
                  DataColumn(label: Text('Action', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6B7280)))),
                ],
                rows: _branchesData.map((b) {
                  return DataRow(
                    cells: [
                      // Branch Name & Address
                      DataCell(
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                image: const DecorationImage(
                                  image: NetworkImage('https://images.unsplash.com/photo-1560066984-138dadb4c035?w=150'),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b['name'] as String,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                                ),
                                Text(
                                  b['address'] as String,
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Revenue
                      DataCell(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b['revenue'] as String,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                            ),
                            Text(
                              b['revenueGrowth'] as String,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF16A34A)),
                            ),
                          ],
                        ),
                      ),

                      // Bookings
                      DataCell(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b['bookings'] as String,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                            ),
                            Text(
                              b['completionRate'] as String,
                              style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                            ),
                          ],
                        ),
                      ),

                      // Specialists
                      DataCell(
                        Text(
                          b['specialists'] as String,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF374151)),
                        ),
                      ),

                      // Services
                      DataCell(
                        Text(
                          b['services'] as String,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF374151)),
                        ),
                      ),

                      // Status
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            b['status'] as String,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF16A34A)),
                          ),
                        ),
                      ),

                      // Action Button
                      DataCell(
                        OutlinedButton(
                          onPressed: () {
                            final model = b['model'] as SalonModel?;
                            final salonMap = model != null
                                ? (model.rawJson.isNotEmpty
                                    ? model.rawJson
                                    : {
                                        'id': model.id,
                                        'name': model.name,
                                        'address': model.address,
                                        'phone': model.phone,
                                        'email': model.email,
                                        'logoUrl': model.logoUrl,
                                        'rating': model.rating,
                                        'reviewCount': model.reviewCount,
                                      })
                                : b;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SalonDetailsPage(salon: salonMap),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF7557FF)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Manage',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF7557FF)),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =------------------ CUSTOM REVENUE SMOOTH LINE CHART PAINTER =------------------
class SmoothRevenueChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    final gridPaint = Paint()
      ..color = const Color(0xFFF3F4F6)
      ..strokeWidth = 1;

    // Draw horizontal grid lines (1M, 2M, 3M, 4M, 5M)
    final yLabels = ['5M', '4M', '3M', '2M', '1M'];
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    for (int i = 0; i < 5; i++) {
      final y = (height - 30) * (i / 4);
      canvas.drawLine(Offset(35, y), Offset(width, y), gridPaint);

      textPainter.text = TextSpan(
        text: yLabels[i],
        style: const TextStyle(fontSize: 10, color: Color(0xFF9CA3AF), fontWeight: FontWeight.w500),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(0, y - 6));
    }

    // X-axis labels
    final xLabels = ['May 12', 'May 13', 'May 14', 'May 15', 'May 16', 'May 17', 'May 18'];
    final chartWidth = width - 40;
    final stepX = chartWidth / (xLabels.length - 1);

    for (int i = 0; i < xLabels.length; i++) {
      final x = 40 + (i * stepX);
      textPainter.text = TextSpan(
        text: xLabels[i],
        style: const TextStyle(fontSize: 10, color: Color(0xFF9CA3AF), fontWeight: FontWeight.w500),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(x - (textPainter.width / 2), height - 15));
    }

    // Points normalized to chart (0..1)
    final points = [
      const Offset(0.0, 0.65), // May 12: ~2.2M
      const Offset(0.166, 0.55), // May 13: ~2.8M
      const Offset(0.333, 0.45), // May 14: ~3.4M
      const Offset(0.50, 0.52), // May 15: ~3.0M
      const Offset(0.666, 0.20), // May 16: ~4.4M
      const Offset(0.833, 0.30), // May 17: ~3.9M
      const Offset(1.0, 0.22), // May 18: ~4.3M
    ];

    // Compute pixel points
    final chartHeight = height - 30;
    final pixelPoints = points.map((p) {
      return Offset(40 + (p.dx * chartWidth), p.dy * chartHeight);
    }).toList();

    // Create Smooth Bezier Path
    final path = Path();
    final fillPath = Path();

    path.moveTo(pixelPoints.first.dx, pixelPoints.first.dy);
    fillPath.moveTo(pixelPoints.first.dx, chartHeight);
    fillPath.lineTo(pixelPoints.first.dx, pixelPoints.first.dy);

    for (int i = 0; i < pixelPoints.length - 1; i++) {
      final p1 = pixelPoints[i];
      final p2 = pixelPoints[i + 1];
      final controlPoint1 = Offset(p1.dx + (p2.dx - p1.dx) / 2, p1.dy);
      final controlPoint2 = Offset(p1.dx + (p2.dx - p1.dx) / 2, p2.dy);

      path.cubicTo(controlPoint1.dx, controlPoint1.dy, controlPoint2.dx, controlPoint2.dy, p2.dx, p2.dy);
      fillPath.cubicTo(controlPoint1.dx, controlPoint1.dy, controlPoint2.dx, controlPoint2.dy, p2.dx, p2.dy);
    }

    fillPath.lineTo(pixelPoints.last.dx, chartHeight);
    fillPath.close();

    // Fill Gradient
    final fillGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFF7557FF).withValues(alpha: 0.25),
        const Color(0xFF7557FF).withValues(alpha: 0.0),
      ],
    );
    final fillPaint = Paint()
      ..shader = fillGradient.createShader(Rect.fromLTRB(40, 0, width, chartHeight))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    // Line Paint
    final linePaint = Paint()
      ..color = const Color(0xFF7557FF)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, linePaint);

    // Draw Data Dots
    final dotOuterPaint = Paint()..color = const Color(0xFF7557FF);
    final dotInnerPaint = Paint()..color = Colors.white;

    for (final pt in pixelPoints) {
      canvas.drawCircle(pt, 5, dotOuterPaint);
      canvas.drawCircle(pt, 2.5, dotInnerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
