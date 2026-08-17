import 'package:flutter/material.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/l10n/language_model.dart';
import '../../../core/theme/app_colors.dart';
import '../login/login_page.dart';

class OnboardingItem {
  final String titleKey;
  final String descriptionKey;
  final String defaultTitle;
  final String defaultDesc;
  final IconData icon;
  final Color accentColor;

  const OnboardingItem({
    required this.titleKey,
    required this.descriptionKey,
    required this.defaultTitle,
    required this.defaultDesc,
    required this.icon,
    required this.accentColor,
  });
}

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  final List<OnboardingItem> _items = const [
    OnboardingItem(
      titleKey: 'onboardingTitle1',
      descriptionKey: 'onboardingDesc1',
      defaultTitle: 'Your beauty, your time',
      defaultDesc: 'Book your favorite services in seconds.',
      icon: Icons.face_retouching_natural_rounded,
      accentColor: AppColors.primary,
    ),
    OnboardingItem(
      titleKey: 'onboardingTitle2',
      descriptionKey: 'onboardingDesc2',
      defaultTitle: 'Find the best professionals',
      defaultDesc: 'Explore top salons and specialists near you.',
      icon: Icons.storefront_rounded,
      accentColor: AppColors.primary,
    ),
    OnboardingItem(
      titleKey: 'onboardingTitle3',
      descriptionKey: 'onboardingDesc3',
      defaultTitle: 'Easy booking anytime',
      defaultDesc: 'Choose your time, book, and enjoy.',
      icon: Icons.event_available_rounded,
      accentColor: AppColors.primary,
    ),
  ];

  void _onNext() {
    if (_currentIndex < _items.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _finishOnboarding() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final activeLanguage = LanguageController.instance.currentLanguage;
    final isLastPage = _currentIndex == _items.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _currentIndex > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
                onPressed: () {
                  _pageController.previousPage(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeInOut,
                  );
                },
              )
            : null,
        actions: [
          // Language Selector Dropdown
          PopupMenuButton<String>(
            initialValue: activeLanguage.code,
            onSelected: (code) {
              LanguageController.instance.changeLanguage(code);
            },
            icon: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(activeLanguage.flag, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 6),
                  Text(
                    activeLanguage.code.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primary, size: 16),
                ],
              ),
            ),
            itemBuilder: (context) {
              return LanguageModel.supportedLanguages.map((lang) {
                return PopupMenuItem<String>(
                  value: lang.code,
                  child: Row(
                    children: [
                      Text(lang.flag, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 12),
                      Text(
                        lang.nativeName,
                        style: TextStyle(
                          fontWeight: lang.code == activeLanguage.code
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: lang.code == activeLanguage.code
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList();
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isSmallWidth = constraints.maxWidth <= 360;
                final isSmallHeight = constraints.maxHeight <= 650;
                final hPadding = isSmallWidth ? 16.0 : 24.0;
                final circleSize = isSmallHeight ? 140.0 : (isSmallWidth ? 150.0 : 180.0);
                final iconSize = isSmallHeight ? 60.0 : (isSmallWidth ? 65.0 : 80.0);

                return Column(
                  children: [
                    // PageView Content
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _items.length,
                        onPageChanged: (index) {
                          setState(() {
                            _currentIndex = index;
                          });
                        },
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          return Center(
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 12.0),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // Hero Illustration Circle
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 300),
                                      width: circleSize,
                                      height: circleSize,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: item.accentColor.withValues(alpha: 0.1),
                                        border: Border.all(
                                          color: item.accentColor.withValues(alpha: 0.25),
                                          width: 2,
                                        ),
                                      ),
                                      child: Center(
                                        child: Icon(
                                          item.icon,
                                          size: iconSize,
                                          color: item.accentColor,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: isSmallHeight ? 16 : 28),

                                    // Title
                                    Text(
                                      l10n.get(item.titleKey).isNotEmpty
                                          ? l10n.get(item.titleKey)
                                          : item.defaultTitle,
                                      style: theme.textTheme.headlineSmall?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                        fontSize: isSmallWidth ? 20 : 24,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 12),

                                    // Description
                                    Text(
                                      l10n.get(item.descriptionKey).isNotEmpty
                                          ? l10n.get(item.descriptionKey)
                                          : item.defaultDesc,
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: AppColors.textSecondary,
                                        height: 1.4,
                                        fontSize: isSmallWidth ? 13 : 14,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // Bottom Navigation Area (Indicators & Button)
                    Padding(
                      padding: EdgeInsets.fromLTRB(hPadding, 0, hPadding, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Indicator Dots
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              _items.length,
                              (index) => GestureDetector(
                                onTap: () {
                                  _pageController.animateToPage(
                                    index,
                                    duration: const Duration(milliseconds: 350),
                                    curve: Curves.easeInOut,
                                  );
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                                  width: _currentIndex == index ? 24 : 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: _currentIndex == index
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Action Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _onNext,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: FittedBox(
                                child: Text(
                                  isLastPage ? l10n.getStarted : l10n.next,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
