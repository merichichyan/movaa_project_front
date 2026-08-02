import 'package:flutter/material.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/theme/app_colors.dart';

class PrivacySecurityPage extends StatelessWidget {
  const PrivacySecurityPage({super.key});

  String get _currentLang => LanguageController.instance.currentLanguage.code;

  Map<String, String> get _headerText {
    switch (_currentLang) {
      case 'en':
        return {
          'title': 'Privacy & Security',
          'cardTitle': 'Privacy Policy',
          'updated': 'Last updated: August 1, 2026',
        };
      case 'ru':
        return {
          'title': 'Конфиденциальность и безопасность',
          'cardTitle': 'Политика конфиденциальности',
          'updated': 'Последнее обновление: 1 августа 2026 г.',
        };
      default:
        return {
          'title': 'Գաղտնիություն և անվտանգություն',
          'cardTitle': 'Գաղտնիության քաղաքականություն',
          'updated': 'Վերջին թարմացում՝ Օգոստոս 1, 2026',
        };
    }
  }

  List<Map<String, String>> get _sections {
    switch (_currentLang) {
      case 'en':
        return [
          {
            'num': '1. Introduction & Overview',
            'content':
                'Welcome to the movaa Platform ("Platform"). We are deeply committed to protecting your privacy and ensuring a secure experience for all users, including clients, specialists, and salon businesses. This Privacy Policy describes how we collect, use, process, store, disclose, and safeguard your personal information when you use our mobile application and related services.',
          },
          {
            'num': '2. Information We Collect',
            'content':
                'We collect various types of information to provide and improve our services, including:\n\n'
                    '• Account Registration Data: Full name, phone number, email address, and profile preferences.\n'
                    '• Specialists & Salons Details: Business info, operating hours, catalogs, and service pricing.\n'
                    '• Appointment & Booking History: Service name, specialist, date, time slot, and booking timestamps.\n'
                    '• Technical & Usage Data: Device model, IP address, OS version, and app interaction logs.',
          },
          {
            'num': '3. How We Use Your Information',
            'content':
                'We process your personal information for lawful and specific purposes:\n\n'
                    '• To facilitate, confirm, and manage appointment bookings.\n'
                    '• To send automated SMS or push notifications regarding booking statuses.\n'
                    '• To maintain security, verify identities, and prevent unauthorized access or fraud.\n'
                    '• To optimize platform performance and customer support efficiency.',
          },
          {
            'num': '4. Data Security & Storage',
            'content':
                'We implement industry-standard technical measures, including SSL/TLS encryption in transit and securely encrypted storage at rest. Your sensitive credentials and booking records are stored in protected infrastructure with strict access permissions.',
          },
          {
            'num': '5. User Rights & Data Deletion',
            'content':
                'You have full control over your personal data. You may request access to, correction of, or permanent deletion of your account and personal history at any time by reaching out to movaa.info@gmail.com.',
          },
        ];
      case 'ru':
        return [
          {
            'num': '1. Введение и Обзор',
            'content':
                'Добро пожаловать на платформу movaa («Платформа»). Мы стремимся защищать вашу конфиденциальность и обеспечивать безопасное использование приложения для всех клиентов, специалистов и салонов красоты. Настоящая Политика описывает порядок сбора, использования, хранения и защиты ваших персональных данных.',
          },
          {
            'num': '2. Собираемая информация',
            'content':
                'Мы собираем следующие типы данных для предоставления и улучшения услуг:\n\n'
                    '• Данные аккаунта: Имя, фамилия, номер телефона, адрес электронной почты.\n'
                    '• Данные салонов и мастеров: Название, адреса, часы работы, каталоги услуг и цены.\n'
                    '• История бронирований: Детали записей, имя специалиста, дата, время и статус.\n'
                    '• Технические данные: Модель устройства, IP-адрес, версия ОС и логи активности.',
          },
          {
            'num': '3. Использование информации',
            'content':
                'Мы используем ваши персональные данные исключительно в следующих целях:\n\n'
                    '• Оформление, подтверждение и управление записями к мастерам.\n'
                    '• Отправка уведомлений и напоминаний о предстоящих визитах.\n'
                    '• Обеспечение безопасности платформы и предотвращение мошенничества.\n'
                    '• Улучшение качества обслуживания клиентов.',
          },
          {
            'num': '4. Защита и хранение данных',
            'content':
                'Мы применяем современные методы защиты данных, включая шифрование SSL/TLS при передаче и защищенное хранение данных. Ваши конфиденциальные записи доступны только авторизованным системам.',
          },
          {
            'num': '5. Права пользователей',
            'content':
                'Вы имеете право в любой момент запросить доступ к своим данным, их редактирование или полное удаление аккаунта, отправив запрос в службу поддержки movaa.info@gmail.com.',
          },
        ];
      default: // 'hy'
        return [
          {
            'num': '1. Ներածություն և Ակնարկ',
            'content':
                'Բարի գալուստ movaa հարթակ («Հարթակ»): Մենք խորապես հանձնառու ենք պաշտպանելու Ձեր գաղտնիությունը և ապահովելու անվտանգ փորձառություն մեր բոլոր օգտատերերի, մասնագետների և գեղեցկության սրահների համար: Սույն Գաղտնիության քաղաքականությունը նկարագրում է, թե ինչպես ենք հավաքագրում, օգտագործում, պահպանում և պաշտպանում Ձեր անձնական տվյալները:',
          },
          {
            'num': '2. Հավաքագրվող Տվյալներ',
            'content':
                'Մենք հավաքագրում ենք տվյալներ՝ մեր ծառայությունները մատուցելու և բարելավելու համար:\n\n'
                    '• Հաշվի տվյալներ՝ Անուն, ազգանուն, հեռախոսահամար, էլ․ հասցե:\n'
                    '• Սրահների և Վարպետների տվյալներ՝ Աշխատանքային ժամեր, հասցեներ, ծառայություններ և գներ:\n'
                    '• Ամրագրումների պատմություն՝ Ընտրված ծառայություններ, մասնագետներ, ամսաթիվ և ժամ:\n'
                    '• Սարքի և օգտագործման տվյալներ՝ IP հասցե, սարքի մոդել, օպերացիոն համակարգ:',
          },
          {
            'num': '3. Տվյալների Օգտագործումը',
            'content':
                'Ձեր տվյալներն օգտագործվում են միմիայն հետևյալ նպատակներով:\n\n'
                    '• Այցելությունների գրանցումն ապահովելու և կառավարելու համար:\n'
                    '• Ամրագրումների վերաբերյալ ծանուցումներ և հաստատումներ ուղարկելու համար:\n'
                    '• Հարթակի անվտանգությունն ապահովելու և ապօրինի մուտքերը կանխելու համար:\n'
                    '• Հաճախորդների աջակցման ծառայության որակը բարձրացնելու համար:',
          },
          {
            'num': '4. Տվյալների Պաշտպանություն և Պահպանում',
            'content':
                'Մենք կիրառում ենք անվտանգության ժամանակակից SSL/TLS ծածկագրման ստանդարտներ՝ Ձեր տվյալներն ապօրինի մուտքից, կորստից կամ չնախատեսված փոփոխություններից պաշտպանելու համար:',
          },
          {
            'num': '5. Օգտատիրոջ Իրավունքները',
            'content':
                'Դուք ցանկացած պահի իրավունք ունեք դիմելու մեր աջակցման թիմին movaa.info@gmail.com էլ․ հասցեով՝ Ձեր անձնական տվյալները դիտելու, խմբագրելու կամ հաշիվը լիովին հեռացնելու համար:',
          },
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final header = _headerText;
    final sections = _sections;

    return AnimatedBuilder(
      animation: LanguageController.instance,
      builder: (context, _) => Scaffold(
        backgroundColor: const Color(0xFFF7F8FC),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF7F8FC),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          centerTitle: true,
          title: Text(
            header['title']!,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // POLICY CARD HEADER WITH SHIELD ICON
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFF0EFF5)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEAEA),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        color: Color(0xFFFF4D4D),
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            header['cardTitle']!,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            header['updated']!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF8E8E9F),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // SECTIONS LIST
              ...sections.map((sec) => Padding(
                    padding: const EdgeInsets.only(bottom: 22),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFF0EFF5)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sec['num']!,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            sec['content']!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF5A5A70),
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }
}
