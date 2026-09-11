import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/l10n/language_model.dart';
import '../../../core/services/auth_token_service.dart';

import '../../../core/theme/app_colors.dart';
import '../../widgets/logo_widget.dart';
import '../home/home_page.dart';
import '../login/login_page.dart';
import '../onboarding/onboarding_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState() ;
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutBack,
      ),
    );

    _animController.forward();

    // Navigate to next page after 2.5 seconds
    _navigationTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) {
        _goToNextPage();
      }
    });
  }

  Future<void> _goToNextPage() async {
    _navigationTimer?.cancel();
    final isLogged = await AuthTokenService.isLoggedIn();
    if (!mounted) return;

    final Widget targetPage;
    if (isLogged) {
      targetPage = const HomePage();
    } else if (kIsWeb) {
      targetPage = const LoginPage();
    } else {
      targetPage = const OnboardingPage();
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => targetPage,
        transitionsBuilder: (_, anim, __, child) {
          return FadeTransition(opacity: anim, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeLanguage = LanguageController.instance.currentLanguage;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF866CFF),
              AppColors.primary,
              Color(0xFF5B3DE6),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Top Bar with Language Selector
              Positioned(
                top: 16,
                right: 16,
                child: PopupMenuButton<String>(
                  initialValue: activeLanguage.code,
                  onSelected: (code) {
                    LanguageController.instance.changeLanguage(code);
                  },
                  icon: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(activeLanguage.flag, style: const TextStyle(fontSize: 16)),
                        const SizedBox(width: 6),
                        Text(
                          activeLanguage.code.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 16),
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
              ),

              // Center Logo Animation
              ScaleTransition(
                scale: _scaleAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: GestureDetector(
                    onTap: _goToNextPage,
                    child: const MovaaLogo(
                      size: 110,
                      showText: true,
                      textColor: Colors.white,
                    ),
                  ),
                ),
              ),

              // Bottom Loading Bar / Progress Indicator
              Positioned(
                bottom: 48,
                child: Column(
                  children: [
                    SizedBox(
                      width: 140,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                          minHeight: 4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
