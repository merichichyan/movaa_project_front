import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/l10n/app_dictionary.dart';
import '../../../core/l10n/language_controller.dart';
import '../specialists/specialist_details_page.dart';

class SalonDetailsPage extends StatefulWidget {
  final Map<String, dynamic> salon;

  const SalonDetailsPage({
    Key? key,
    required this.salon,
  }) : super(key: key);

  @override
  State<SalonDetailsPage> createState() => _SalonDetailsPageState();
}

class _SalonDetailsPageState extends State<SalonDetailsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isFavorite = false;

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
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _buildImage(String? urlOrBase64, {double width = double.infinity, double height = 240, IconData icon = Icons.storefront_rounded}) {
    if (urlOrBase64 == null || urlOrBase64.trim().isEmpty) {
      return Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF8C76FF), Color(0xFF6C5CE7)],
          ),
        ),
        child: Center(
          child: Icon(icon, color: Colors.white70, size: 70),
        ),
      );
    }
    if (urlOrBase64.startsWith('data:image/')) {
      try {
        final base64Bytes = base64Decode(urlOrBase64.split(',').last);
        return Image.memory(base64Bytes, width: width, height: height, fit: BoxFit.cover);
      } catch (_) {
        return Container(
          width: width,
          height: height,
          color: Colors.grey[200],
          child: Icon(icon, color: Colors.grey, size: 50),
        );
      }
    }
    return Image.network(
      urlOrBase64,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        width: width,
        height: height,
        color: Colors.grey[200],
        child: Icon(icon, color: Colors.grey, size: 50),
      ),
    );
  }

  final List<Map<String, dynamic>> _sampleServices = [
    {
      'titleHy': 'Վարսահարդարում և Սթայլինգ',
      'titleEn': 'Haircut & Styling',
      'titleRu': 'Стрижка и укладка',
      'price': '8,000',
      'duration': '60 min',
    },
    {
      'titleHy': 'Մազերի Ներկում',
      'titleEn': 'Hair Coloring',
      'titleRu': 'Окрашивание волос',
      'price': '18,000',
      'duration': '120 min',
    },
    {
      'titleHy': 'Մատնահարդարում',
      'titleEn': 'Manicure',
      'titleRu': 'Маникюр',
      'price': '6,000',
      'duration': '60 min',
    },
    {
      'titleHy': 'Դիմահարդարում',
      'titleEn': 'Makeup',
      'titleRu': 'Макияж',
      'price': '12,000',
      'duration': '90 min',
    },
    {
      'titleHy': 'Ռելաքս Մերսում',
      'titleEn': 'Relaxing Massage',
      'titleRu': 'Расслабляющий массаж',
      'price': '15,000',
      'duration': '60 min',
    },
  ];

  void _onBookService(Map<String, dynamic> service) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SpecialistDetailsPage(
          specialist: {
            'name': _getLocalizedField(widget.salon, 'name'),
            'jobTitleHy': service['titleHy'],
            'jobTitleEn': service['titleEn'],
            'jobTitleRu': service['titleRu'],
            'salonName': _getLocalizedField(widget.salon, 'name'),
            'rating': widget.salon['rating'] ?? 4.9,
            'reviewCount': widget.salon['reviewCount'] ?? 128,
            'avatarUrl': widget.salon['logoUrl'],
            'selectedService': service,
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String name = _getLocalizedField(widget.salon, 'name');
    if (name.isEmpty) name = widget.salon['name']?.toString() ?? 'Glow Beauty Salon';

    String address = _getLocalizedField(widget.salon, 'address');
    if (address.isEmpty) address = widget.salon['address']?.toString() ?? 'Yerevan, Armenia';

    String category = _getLocalizedField(widget.salon, 'category');
    if (category.isEmpty) category = 'Beauty Salon';

    String ownerName = _getLocalizedField(widget.salon, 'ownerName');
    if (ownerName.isEmpty) ownerName = widget.salon['ownerName']?.toString() ?? widget.salon['ownerFullName']?.toString() ?? '—';

    String description = _getLocalizedField(widget.salon, 'description');
    if (description.isEmpty) description = widget.salon['description']?.toString() ?? '—';

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFC),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  // ROUNDED TOP COVER IMAGE CARD WITH INSET FLOATING BUTTONS
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 44, 16, 0),
                      child: Stack(
                        children: [
                          // Rounded Image Card
                          ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: SizedBox(
                              height: 240,
                              width: double.infinity,
                              child: _buildImage(widget.salon['logoUrl'], height: 240),
                            ),
                          ),

                          // Top-Left Floating Back Button
                          Positioned(
                            top: 14,
                            left: 14,
                            child: CircleAvatar(
                              backgroundColor: Colors.white,
                              radius: 20,
                              child: IconButton(
                                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 16),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ),
                          ),

                          // Top-Right Floating Action: Heart Favorite Button
                          Positioned(
                            top: 14,
                            right: 14,
                            child: CircleAvatar(
                              backgroundColor: Colors.white,
                              radius: 20,
                              child: IconButton(
                                icon: Icon(
                                  _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  color: _isFavorite ? Colors.red : AppColors.textPrimary,
                                  size: 18,
                                ),
                                onPressed: () => setState(() => _isFavorite = !_isFavorite),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Header Information Card
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  name,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0ECFF),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${widget.salon['rating'] ?? 4.9}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
                                    ),
                                    Text(
                                      ' (${widget.salon['reviewCount'] ?? 128})',
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF888899)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            description.isNotEmpty ? description : category,
                            style: const TextStyle(fontSize: 13, color: Color(0xFF888899), fontWeight: FontWeight.w500),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.location_on, color: AppColors.primary, size: 16),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  address,
                                  style: const TextStyle(fontSize: 13, color: Color(0xFF666677), fontWeight: FontWeight.w500),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // TabBar Bar (2 Tabs: Staff, Reviews)
                          TabBar(
                            controller: _tabController,
                            labelColor: AppColors.primary,
                            unselectedLabelColor: const Color(0xFF888899),
                            indicatorColor: AppColors.primary,
                            indicatorWeight: 3,
                            indicatorSize: TabBarIndicatorSize.label,
                            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                            tabs: [
                              Tab(text: _t('tabStaff')),
                              Tab(text: _t('tabReviews')),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // TabBar Content Views
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 400,
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          // Tab 1: Staff (Աշխատակիցներ)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            child: ListView.separated(
                              itemCount: 2,
                              separatorBuilder: (_, __) => const SizedBox(height: 12),
                              itemBuilder: (ctx, i) {
                                final names = ['Աննա Հարությունյան', 'Լիլիթ Սարգսյան'];
                                final jobs = ['Hair stylist', 'Nail artist'];
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: const Color(0xFFF0EFF5)),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.02),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      const CircleAvatar(
                                        radius: 22,
                                        backgroundColor: Color(0xFFF0ECFF),
                                        child: Icon(Icons.person_rounded, color: AppColors.primary, size: 22),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              names[i],
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              jobs[i],
                                              style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w500),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          const Icon(Icons.chevron_right_rounded, color: Color(0xFFC0C0D0), size: 20),
                                          const SizedBox(width: 10),
                                          ElevatedButton(
                                            onPressed: () => _onBookService(_sampleServices[0]),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppColors.primary,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                              minimumSize: Size.zero,
                                            ),
                                            child: Text(
                                              _t('book'),
                                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),

                          // Tab 2: Reviews (Կարծիքներ)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.star_rounded, color: Colors.amber, size: 28),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${widget.salon['rating'] ?? 4.9}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: AppColors.textPrimary),
                                    ),
                                    Text(
                                      ' (${widget.salon['reviewCount'] ?? 128} ${_t('tabReviews').toLowerCase()})',
                                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[50],
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: Colors.grey[200]!),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Row(
                                        children: [
                                          CircleAvatar(radius: 14, backgroundColor: AppColors.primaryLight, child: Icon(Icons.person, size: 16, color: AppColors.primary)),
                                          SizedBox(width: 8),
                                          Text('Անահիտ Մարտիրոսյան', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Շատ գոհ եմ սպասարկումից, բարձրորակ ծառայություն և հաճելի մթնոլորտ։',
                                        style: TextStyle(color: Colors.grey[700], fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Fixed Bottom Gradient Booking Button Bar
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
                  onPressed: () => _onBookService(_sampleServices[0]),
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
                        _t('bookAppointment'),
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
