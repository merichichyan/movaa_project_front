import 'package:flutter/material.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/theme/app_colors.dart';

class HelpSupportPage extends StatefulWidget {
  const HelpSupportPage({super.key});

  @override
  State<HelpSupportPage> createState() => _HelpSupportPageState();
}

class _HelpSupportPageState extends State<HelpSupportPage> {
  int? _expandedIndex;

  String get _currentLang => LanguageController.instance.currentLanguage.code;

  Map<String, String> get _headerText {
    switch (_currentLang) {
      case 'en':
        return {
          'title': 'Help & Support',
          'cardTitle': 'How can we help you?',
          'cardSubtitle': 'Find quick answers or contact our support team',
          'faqTitle': 'FREQUENTLY ASKED QUESTIONS',
          'contactTitle': 'CONTACT SUPPORT',
          'emailLabel': 'Email',
          'hotlineLabel': 'Hotline',
        };
      case 'ru':
        return {
          'title': 'Помощь и поддержка',
          'cardTitle': 'Как мы можем помочь вам?',
          'cardSubtitle': 'Найдите ответы или свяжитесь со службой поддержки',
          'faqTitle': 'ЧАСТО ЗАДАВАЕМЫЕ ВОПРОСЫ',
          'contactTitle': 'СВЯЗАТЬСЯ С НАМИ',
          'emailLabel': 'Эл. почта',
          'hotlineLabel': 'Горячая линия',
        };
      default:
        return {
          'title': 'Օգնություն և Աջակցություն',
          'cardTitle': 'Ինչպե՞ս կարող ենք օգնել Ձեզ',
          'cardSubtitle': 'Գտեք հարցերի պատասխանները կամ կապվեք մեզ հետ',
          'faqTitle': 'ՀԱՃԱԽ ՏՐՎՈՂ ՀԱՐՑԵՐ',
          'contactTitle': 'ԿԱՊ ԱՋԱԿՑՄԱՆ ԹԻՄԻ ՀԵՏ',
          'emailLabel': 'Էլ․ հասցե',
          'hotlineLabel': 'Թեժ գիծ',
        };
    }
  }

  List<Map<String, String>> get _faqs {
    switch (_currentLang) {
      case 'en':
        return [
          {
            'question': 'How do I book an appointment?',
            'answer':
                'Browse salons or specialists on the Home screen, select your desired service, pick a suitable date and available time slot, and tap "Book Appointment". You will receive instant confirmation.',
          },
          {
            'question': 'How do I cancel or reschedule my booking?',
            'answer':
                'Go to the "Bookings" tab from the bottom navigation bar, find your upcoming appointment, and tap "Cancel". To reschedule, simply select a new time slot.',
          },
          {
            'question': 'Are there any extra fees for booking online?',
            'answer':
                'No, booking through movaa is completely free of charge. You only pay for the service directly at the salon or to the specialist.',
          },
          {
            'question': 'Can I manage multiple branches?',
            'answer':
                'Yes, you can easily manage one or multiple branches from a single account.',
          },
          {
            'question': 'Can I change the number of specialists later?',
            'answer':
                'Yes, you can increase or decrease the number of specialists at any time directly from your control panel.',
          },
          {
            'question': 'Is there a contract or long-term commitment?',
            'answer':
                'No, all plans are monthly, and you can cancel anytime without penalties. For long-term plans, your subscription will remain active until the end of the paid period.',
          },
        ];
      case 'ru':
        return [
          {
            'question': 'Как записаться на процедуру?',
            'answer':
                'Выберите салон или мастера на Главном экране, выберите нужную услугу, подходящую дату и время, а затем нажмите кнопку «Записаться».',
          },
          {
            'question': 'Как отменить или перенести запись?',
            'answer':
                'Перейдите во вкладку «Записи» в нижнем меню, найдите предстоящую запись и нажмите кнопку «Отменить». Для переноса просто выберите новое время.',
          },
          {
            'question': 'Есть ли комиссия за онлайн-запись?',
            'answer':
                'Нет, бронирование через приложение movaa абсолютно бесплатно. Вы оплачиваете только стоимость услуги мастеру или в салоне.',
          },
          {
            'question': 'Могу ли я управлять несколькими филиалами?',
            'answer':
                'Да, вы можете легко управлять одним или несколькими филиалами из одного аккаунта.',
          },
          {
            'question': 'Могу ли я позже изменить количество специалистов?',
            'answer':
                'Да, вы можете в любое время увеличить или уменьшить количество специалистов из вашей панели управления.',
          },
          {
            'question': 'Есть ли контракт или обязательства?',
            'answer':
                'Нет, все тарифы ежемесячные, и вы можете отменить подписку в любое время без штрафов. При использовании долгосрочных планов ваша подписка останется активной до окончания оплаченного периода.',
          },
        ];
      default: // 'hy'
        return [
          {
            'question': 'Ինչպե՞ս ամրագրել այցելություն:',
            'answer':
                'Գլխավոր էջում ընտրեք ցանկալի սրահը կամ մասնագետին, ընտրեք ծառայությունը, հարմար օրը և ազատ ժամը, ապա սեղմեք «Ամրագրել» կոճակը:',
          },
          {
            'question': 'Ինչպե՞ս չեղարկել կամ տեղափոխել գրանցումը:',
            'answer':
                'Անցեք «Գրանցումներ» բաժին (ներքևի մենյուից), գտեք Ձեր այցելությունը և սեղմեք «Չեղարկել»: Ժամը փոխելու համար ընտրեք նոր ազատ ժամ:',
          },
          {
            'question': 'Կա՞ արդյոք հավելյալ վճար օնլայն գրանցման համար:',
            'answer':
                'Ոչ, movaa հավելվածով ամրագրումն անվճար է: Դուք վճարում եք միայն մատուցված ծառայության համար տեղում:',
          },
          {
            'question': 'Կարո՞ղ եմ կառավարել մի քանի մասնաճյուղ:',
            'answer':
                'Այո, Դուք կարող եք կառավարել Ձեր մեկ կամ մի քանի մասնաճյուղերը մեկ անձնական հաշվից:',
          },
          {
            'question': 'Կարո՞ղ եմ հետագայում ավելացնել մասնագետների թիվը:',
            'answer':
                'Այո, ցանկացած պահի կարող եք ավելացնել կամ պակասեցնել մասնագետների քանակը Ձեր կառավարման վահանակից:',
          },
          {
            'question': 'Կա՞ պայմանագիր կամ պարտավորություն:',
            'answer':
                'Ոչ, բոլոր պլանները ամսական են, և ցանկացած պահի կարող եք չեղարկել առանց տուգանքի: Երկարաժամկետ պլաններից օգտվելու դեպքում Ձեր պլանը կշարունակի ակտիվ մնալ մինչև ժամկետի ավարտը:',
          },
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final header = _headerText;
    final faqs = _faqs;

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
              // HEADER CARD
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
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.headset_mic_rounded,
                        color: AppColors.primary,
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
                            header['cardSubtitle']!,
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

              // FAQ SECTION TITLE
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Text(
                  header['faqTitle']!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF9898AB),
                    letterSpacing: 1.0,
                  ),
                ),
              ),

              // FAQ ACCORDIONS
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFF0EFF5)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: List.generate(faqs.length, (index) {
                    final isExpanded = _expandedIndex == index;
                    final item = faqs[index];

                    return Column(
                      children: [
                        InkWell(
                          onTap: () {
                            setState(() {
                              _expandedIndex = isExpanded ? null : index;
                            });
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item['question']!,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Icon(
                                  isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                  color: AppColors.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (isExpanded)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: Text(
                              item['answer']!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF6B6B80),
                                height: 1.5,
                              ),
                            ),
                          ),
                        if (index < faqs.length - 1)
                          const Divider(height: 1, thickness: 1, color: Color(0xFFF4F4F8)),
                      ],
                    );
                  }),
                ),
              ),

              const SizedBox(height: 24),

              // CONTACT SECTION TITLE
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Text(
                  header['contactTitle']!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF9898AB),
                    letterSpacing: 1.0,
                  ),
                ),
              ),

              // CONTACT CARDS
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFF0EFF5)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.email_outlined, color: AppColors.primary, size: 20),
                      ),
                      title: const Text('movaa.info@gmail.com', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),

                    ),
                    const Divider(height: 1, thickness: 1, color: Color(0xFFF4F4F8), indent: 68),
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.phone_in_talk_outlined, color: AppColors.primary, size: 20),
                      ),
                      title: const Text('+374 10 000000', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),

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
