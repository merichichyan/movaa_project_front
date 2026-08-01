import 'dart:convert';
import 'package:flutter/material.dart';
import 'language_model.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(LanguageModel.defaultLanguage.locale);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static List<Locale> get supportedLocales =>
      LanguageModel.supportedLanguages.map((l) => l.locale).toList();

  static String parseLocalizedText(String? jsonOrRaw, [String? langCode]) {
    if (jsonOrRaw == null || jsonOrRaw.isEmpty) return '';
    final trimmed = jsonOrRaw.trim();
    if (!trimmed.startsWith('{') || !trimmed.endsWith('}')) {
      return jsonOrRaw; // Not JSON, return as is
    }
    try {
      final decoded = json.decode(trimmed) as Map<String, dynamic>;
      final langStr = langCode ?? 'hy';
      if (decoded.containsKey(langStr) &&
          decoded[langStr] != null &&
          decoded[langStr].toString().trim().isNotEmpty) {
        return decoded[langStr].toString().trim();
      }
      // Fallbacks
      if (decoded.containsKey('hy') &&
          decoded['hy'] != null &&
          decoded['hy'].toString().trim().isNotEmpty) {
        return decoded['hy'].toString().trim();
      }
      if (decoded.containsKey('en') &&
          decoded['en'] != null &&
          decoded['en'].toString().trim().isNotEmpty) {
        return decoded['en'].toString().trim();
      }
      if (decoded.containsKey('ru') &&
          decoded['ru'] != null &&
          decoded['ru'].toString().trim().isNotEmpty) {
        return decoded['ru'].toString().trim();
      }
      return ''; // JSON map with empty values
    } catch (e) {
      // Return raw string on error
    }
    return jsonOrRaw;
  }

  String extractLocalizedText(String? jsonOrRaw) {
    return parseLocalizedText(jsonOrRaw, locale.languageCode);
  }

  // ── Dictionary Translations ──
  static const Map<String, Map<String, String>> _localizedValues = {
    'hy': {
      'appName': 'MOVAA',
      'tagline': 'Beauty. Booked.',
      'selectLanguage': 'Ընտրեք լեզուն',
      'choosePreferredLanguage': 'Ընտրեք հավելվածի նախընտրելի լեզուն',
      'next': 'Հաջորդը',
      'getStarted': 'Սկսել',
      'welcomeBack': 'Բարի գալուստ',
      'createAccount': 'Ստեղծել հաշիվ',
      'enterCode': 'Մուտքագրեք կոդը',
      'searchPlaceholder': 'Ի՞նչ եք փնտրում․․․',
      'ourSpecialists': 'Մեր մասնագետները',
      'nearbySalons': 'Մոտակա սրահները',
      'categories': 'Կատեգորիաներ',
      'hair': 'Վարսեր',
      'nails': 'Եղունգներ',
      'makeup': 'Դիմահարդարում',
      'massage': 'Մերսում',
      'more': 'Այլ',
      'bookNow': 'Ամրագրել',
      'services': 'Ծառայություններ',
      'about': 'Մասին',
      'reviews': 'Կարծիքներ',
      'myBookings': 'Իմ ամրագրումները',
      'favorites': 'Ֆավորիտներ',
      'profile': 'Անձնական էջ',
      'settings': 'Կարգավորումներ',
      'helpSupport': 'Օգնություն և աջակցություն',
      'beautyExpertFallback': 'Գեղեցկության մասնագետ',
      'noActiveSpecialists': 'Ակտիվ մասնագետներ չկան',
      'onboardingTitle1': 'Ձեր գեղեցկությունը, ձեր ժամանակը',
      'onboardingDesc1': 'Ամրագրեք ձեր նախընտրած ծառայությունները վայրկյանների ընթացքում՝ ցանկացած վայրից:',
      'onboardingTitle2': 'Լավագույն մասնագետները մեկ տեղում',
      'onboardingDesc2': 'Բացահայտեք ձեր մոտակայքում գտնվող թոփ սրահներն ու փորձառու վարպետներին:',
      'onboardingTitle3': 'Արագ և հարմար ամրագրում',
      'onboardingDesc3': 'Ընտրեք ձեզ հարմար օրն ու ժամը, ամրագրեք օնլայն և վայելեք խնամքը:',
      'signInToContinue': 'Մուտք գործեք շարունակելու համար',
      'signUpToGetStarted': 'Գրանցվեք սկսելու համար',
      'emailOrPhone': 'Էլ․ փոստ կամ հեռախոս',
      'email': 'Էլ․ փոստ',
      'fullName': 'Անուն Ազգանուն',
      'firstName': 'Անուն',
      'lastName': 'Ազգանուն',
      'password': 'Գաղտնաբառ',
      'forgotPassword': 'Մոռացե՞լ եք գաղտնաբառը',
      'contactAdminToResetPassword': 'Գաղտնաբառը փոխելու համար կապ հաստատեք ադմինիստրատորի հետ',
      'activateAccount': 'Ակտիվացնել սրահ/մասնագետ հաշիվ',
      'login': 'Մուտք',
      'signUp': 'Գրանցվել',
      'orContinueWith': 'Կամ շարունակեք',
      'dontHaveAccount': 'Չունե՞ք հաշիվ:',
      'alreadyHaveAccount': 'Արդեն ունե՞ք հաշիվ:',
      'weSentCodeTo': 'Մենք ուղարկել ենք 6-անիշ կոդը',
      'resendCodeIn': 'Կրկին ուղարկել',
      'verify': 'Հաստատել',
      'invalidCredentials': 'Մուտքանունը կամ գաղտնաբառը սխալ է',
    },
    'en': {
      'appName': 'MOVAA',
      'tagline': 'Beauty. Booked.',
      'selectLanguage': 'Select Language',
      'choosePreferredLanguage': 'Choose your preferred language for the app',
      'next': 'Next',
      'getStarted': 'Get Started',
      'welcomeBack': 'Welcome back',
      'createAccount': 'Create account',
      'enterCode': 'Enter code',
      'searchPlaceholder': 'What are you looking for...',
      'ourSpecialists': 'Our Specialists',
      'nearbySalons': 'Nearby Salons',
      'categories': 'Categories',
      'hair': 'Hair',
      'nails': 'Nails',
      'makeup': 'Makeup',
      'massage': 'Massage',
      'more': 'More',
      'bookNow': 'Book Now',
      'services': 'Services',
      'about': 'About',
      'reviews': 'Reviews',
      'myBookings': 'My Bookings',
      'favorites': 'Favorites',
      'profile': 'Profile',
      'settings': 'Settings',
      'helpSupport': 'Help & Support',
      'beautyExpertFallback': 'Beauty Expert',
      'noActiveSpecialists': 'No active specialists',
      'onboardingTitle1': 'Your beauty, your time',
      'onboardingDesc1': 'Book your favorite beauty services in seconds, anytime and anywhere.',
      'onboardingTitle2': 'Find the best professionals',
      'onboardingDesc2': 'Discover top-rated salons and expert specialists near your location.',
      'onboardingTitle3': 'Easy booking anytime',
      'onboardingDesc3': 'Pick your preferred date & time slot, confirm online, and enjoy the experience.',
      'signInToContinue': 'Sign in to continue',
      'signUpToGetStarted': 'Sign up to get started',
      'emailOrPhone': 'Email or phone',
      'email': 'Email',
      'fullName': 'Full Name',
      'firstName': 'First Name',
      'lastName': 'Last Name',
      'password': 'Password',
      'forgotPassword': 'Forgot Password?',
      'contactAdminToResetPassword': 'To change your password, please contact the administrator',
      'activateAccount': 'Activate Salon/Specialist Account',
      'login': 'Login',
      'signUp': 'Sign Up',
      'orContinueWith': 'Or continue with',
      'dontHaveAccount': "Don't have an account?",
      'alreadyHaveAccount': 'Already have an account?',
      'weSentCodeTo': 'We sent a 6-digit code to',
      'resendCodeIn': 'Resend code in',
      'verify': 'Verify',
      'invalidCredentials': 'Invalid phone number or password',
    },
    'ru': {
      'appName': 'MOVAA',
      'tagline': 'Beauty. Booked.',
      'selectLanguage': 'Выберите язык',
      'choosePreferredLanguage': 'Выберите предпочитаемый язык приложения',
      'next': 'Далее',
      'getStarted': 'Начать',
      'welcomeBack': 'С возвращением',
      'createAccount': 'Создать аккаунт',
      'enterCode': 'Введите код',
      'searchPlaceholder': 'Что вы ищете...',
      'ourSpecialists': 'Наши специалисты',
      'nearbySalons': 'Салоны поблизости',
      'categories': 'Категории',
      'hair': 'Волосы',
      'nails': 'Ногти',
      'makeup': 'Макияж',
      'massage': 'Массаж',
      'more': 'Еще',
      'bookNow': 'Забронировать',
      'services': 'Услуги',
      'about': 'О нас',
      'reviews': 'Отзывы',
      'myBookings': 'Мои бронирования',
      'favorites': 'Избранное',
      'profile': 'Профиль',
      'settings': 'Настройки',
      'helpSupport': 'Помощь и поддержка',
      'beautyExpertFallback': 'Специалист красоты',
      'noActiveSpecialists': 'Нет активных специалистов',
      'onboardingTitle1': 'Ваша красота, ваше время',
      'onboardingDesc1': 'Бронируйте любимые бьюти-услуги за считанные секунды в любое время.',
      'onboardingTitle2': 'Лучшие мастера рядом с вами',
      'onboardingDesc2': 'Находите топовые салоны и опытных бьюти-специалистов поблизости.',
      'onboardingTitle3': 'Удобная запись 24/7',
      'onboardingDesc3': 'Выбирайте удобный день и время, подтверждайте запись и наслаждайтесь.',
      'signInToContinue': 'Войдите, чтобы продолжить',
      'signUpToGetStarted': 'Зарегистрируйтесь, чтобы начать',
      'emailOrPhone': 'Email или телефон',
      'email': 'Email',
      'fullName': 'Полное имя',
      'firstName': 'Имя',
      'lastName': 'Фамилия',
      'password': 'Пароль',
      'forgotPassword': 'Забыли пароль?',
      'contactAdminToResetPassword': 'Чтобы изменить пароль, свяжитесь с администратором',
      'activateAccount': 'Активировать аккаунт салона/специалиста',
      'login': 'Войти',
      'signUp': 'Зарегистрироваться',
      'orContinueWith': 'Или войдите через',
      'dontHaveAccount': 'Нет аккаунта?',
      'alreadyHaveAccount': 'Уже есть аккаунт?',
      'weSentCodeTo': 'Мы отправили 6-значный код на',
      'resendCodeIn': 'Отправить код повторно',
      'verify': 'Подтвердить',
      'invalidCredentials': 'Неверный номер телефона или пароль',
    },
  };

  String get(String key) {
    return _localizedValues[locale.languageCode]?[key] ??
        _localizedValues['hy']?[key] ??
        _localizedValues['en']?[key] ??
        key;
  }

  // Convenient getters
  String get appName => get('appName');
  String get tagline => get('tagline');
  String get selectLanguage => get('selectLanguage');
  String get choosePreferredLanguage => get('choosePreferredLanguage');
  String get next => get('next');
  String get getStarted => get('getStarted');
  String get welcomeBack => get('welcomeBack');
  String get createAccount => get('createAccount');
  String get enterCode => get('enterCode');
  String get searchPlaceholder => get('searchPlaceholder');
  String get ourSpecialists => get('ourSpecialists');
  String get nearbySalons => get('nearbySalons');
  String get categories => get('categories');
  String get hair => get('hair');
  String get nails => get('nails');
  String get makeup => get('makeup');
  String get massage => get('massage');
  String get more => get('more');
  String get bookNow => get('bookNow');
  String get services => get('services');
  String get about => get('about');
  String get reviews => get('reviews');
  String get myBookings => get('myBookings');
  String get favorites => get('favorites');
  String get profile => get('profile');
  String get settings => get('settings');
  String get helpSupport => get('helpSupport');
  String get beautyExpertFallback => get('beautyExpertFallback');
  String get noActiveSpecialists => get('noActiveSpecialists');
  String get onboardingTitle1 => get('onboardingTitle1');
  String get onboardingDesc1 => get('onboardingDesc1');
  String get onboardingTitle2 => get('onboardingTitle2');
  String get onboardingDesc2 => get('onboardingDesc2');
  String get onboardingTitle3 => get('onboardingTitle3');
  String get onboardingDesc3 => get('onboardingDesc3');
  String get signInToContinue => get('signInToContinue');
  String get signUpToGetStarted => get('signUpToGetStarted');
  String get emailOrPhone => get('emailOrPhone');
  String get email => get('email');
  String get fullName => get('fullName');
  String get firstName => get('firstName');
  String get lastName => get('lastName');
  String get password => get('password');
  String get forgotPassword => get('forgotPassword');
  String get contactAdminToResetPassword => get('contactAdminToResetPassword');
  String get activateAccount => get('activateAccount');
  String get login => get('login');
  String get signUp => get('signUp');
  String get orContinueWith => get('orContinueWith');
  String get dontHaveAccount => get('dontHaveAccount');
  String get alreadyHaveAccount => get('alreadyHaveAccount');
  String get weSentCodeTo => get('weSentCodeTo');
  String get resendCodeIn => get('resendCodeIn');
  String get verify => get('verify');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['hy', 'en', 'ru'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
