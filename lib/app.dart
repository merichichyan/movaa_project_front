import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/config/app_environment.dart';
import 'core/l10n/app_localizations.dart';
import 'core/l10n/language_controller.dart';
import 'core/theme/app_theme.dart';
import 'presentation/pages/splash/splash_page.dart';

class MovaaApp extends StatelessWidget {
  const MovaaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageController.instance,
      builder: (context, currentLocale, child) {
        return MaterialApp(
          title: AppEnvironment.appName,
          debugShowCheckedModeBanner: AppEnvironment.isDev,
          theme: AppTheme.lightTheme,
          locale: currentLocale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const SplashPage(),
        );
      },
    );
  }
}
