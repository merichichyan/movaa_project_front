import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/language_controller.dart';
import '../../../core/l10n/language_model.dart';
import '../../../core/services/block_account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../account_activation/account_activation_page.dart';
import '../home/home_page.dart';
import '../register/register_page.dart';

import 'cubit/login_page_cubit.dart';
import 'cubit/login_page_state.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LoginPageCubit>(
      create: (_) => sl<LoginPageCubit>(),
      child: const _LoginPageContent(),
    );
  }
}

class _LoginPageContent extends StatefulWidget {
  const _LoginPageContent();

  @override
  State<_LoginPageContent> createState() => _LoginPageContentState();
}

class _LoginPageContentState extends State<_LoginPageContent> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<int> _getFailedAttempts(String phone) => BlockAccountService.getFailedAttempts(phone);

  Future<int> _incrementFailedAttempts(String phone) => BlockAccountService.recordFailedAttempt(phone);

  Future<void> _resetFailedAttempts(String phone) => BlockAccountService.resetFailedAttempts(phone);

  String _tr(String hy, String en, String ru) {
    final lang = LanguageController.instance.currentLanguageCode;
    if (lang == 'en') return en;
    if (lang == 'ru') return ru;
    return hy;
  }

  Future<void> _onLogin(BuildContext context) async {
    if (_formKey.currentState?.validate() ?? false) {
      final rawPhone = _emailController.text.replaceAll(' ', '').trim();
      final phone = rawPhone.startsWith('+374') ? rawPhone : '+374$rawPhone';
      final password = _passwordController.text.trim();

      if (context.mounted) {
        context.read<LoginPageCubit>().login(phone, password);
      }
    }
  }

  void _showAdminContactDialog(BuildContext context, AppLocalizations l10n, {String? title, String? message}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(28.0),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  color: AppColors.primary,
                  size: 40,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title ?? l10n.forgotPassword,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message ?? l10n.contactAdminToResetPassword,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.phone_in_talk_rounded, color: AppColors.primary, size: 24),
                      const SizedBox(width: 12),
                      const SelectableText(
                        '+374 91 11 11 11',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, color: AppColors.primary, size: 20),
                        tooltip: 'Copy phone number',
                        onPressed: () {
                          Clipboard.setData(const ClipboardData(text: '+37491111111'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Հեռախոսահամարը պատճենված է'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Փակել', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final activeLanguage = LanguageController.instance.currentLanguage;
    final isHy = l10n.locale.languageCode == 'hy';
    final isRu = l10n.locale.languageCode == 'ru';

    return BlocConsumer<LoginPageCubit, LoginPageState>(
      listener: (context, state) async {
        final rawPhone = _emailController.text.replaceAll(' ', '').trim();
        final phone = rawPhone.startsWith('+374') ? rawPhone : '+374$rawPhone';

        if (state is LoginPageSuccess) {
          await _resetFailedAttempts(phone);
          if (context.mounted) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (_) => const HomePage(),
              ),
              (route) => false,
            );
          }
        } else if (state is LoginPageError) {
          final msg = state.message;
          final isBlockedError = msg.contains('արգելափակված') || msg.contains('5 անգամ') || msg.toLowerCase().contains('blocked');

          if (context.mounted) {
            if (isBlockedError) {
              _showAdminContactDialog(
                context,
                l10n,
                title: _tr('Հաշիվը բլոկավորված է', 'Account Blocked', 'Аккаунт заблокирован'),
                message: _tr(
                  'Ձեր հաշիվը արգելափակված է։ Խնդրում ենք կապվել ադմինիստրատորի հետ՝ +374 91 11 11 11',
                  'Your account is blocked. Please contact administrator: +374 91 11 11 11',
                  'Ваш аккаунт заблокирован. Пожалуйста, свяжитесь с администратором: +374 91 11 11 11',
                ),
              );
            } else {
              final displayMsg = (msg == 'invalidCredentials') ? l10n.get(msg) : msg;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(displayMsg),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              );
            }
          }
        }
      },
      builder: (context, state) {
        final isLoading = state is LoginPageLoading;
        String t(String key) => l10n.get(key);

        return Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              PopupMenuButton<String>(
                initialValue: activeLanguage.code,
                onSelected: (code) {
                  LanguageController.instance.changeLanguage(code);
                },
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                icon: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(activeLanguage.flag, style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 6),
                      Text(
                        activeLanguage.code.toUpperCase(),
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.keyboard_arrow_down_rounded, color: colorScheme.primary, size: 18),
                    ],
                  ),
                ),
                itemBuilder: (context) {
                  return LanguageModel.supportedLanguages.map((lang) {
                    return PopupMenuItem<String>(
                      value: lang.code,
                      child: Row(
                        children: [
                          Text(lang.flag, style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 12),
                          Text(
                            lang.nativeName,
                            style: TextStyle(
                              fontWeight: lang.code == activeLanguage.code
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: lang.code == activeLanguage.code
                                  ? colorScheme.primary
                                  : colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList();
                },
              ),
              const SizedBox(width: 16),
            ],
          ),
          body: Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isSmall = constraints.maxWidth <= 360;
                final outerPadding = isSmall ? 16.0 : 24.0;
                final innerPadding = isSmall ? 16.0 : 24.0;

                return SingleChildScrollView(
                  padding: EdgeInsets.all(outerPadding),
                  child: Form(
                    key: _formKey,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 450),
                      padding: EdgeInsets.all(innerPadding),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                      ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [


                      // Welcome Title & Subtitle
                      Text(
                        l10n.welcomeBack,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.signInToContinue,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Email / Phone Field
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.phone,
                        enabled: !isLoading,
                        decoration: InputDecoration(
                          hintText: '99 12 34 56',
                          hintStyle: TextStyle(
                            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                            fontSize: 15,
                          ),
                          prefixIcon: Padding(
                            padding: const EdgeInsets.only(left: 12, right: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.phone_outlined, color: colorScheme.onSurfaceVariant, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  '+374',
                                  style: TextStyle(
                                    color: colorScheme.onSurface,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 1,
                                  height: 16,
                                  color: colorScheme.outlineVariant.withValues(alpha: 0.8),
                                ),
                                const SizedBox(width: 8),
                              ],
                            ),
                          ),
                        ),
                        validator: (value) {
                          final cleanValue = (value ?? '').replaceAll(' ', '').trim();
                          if (cleanValue.isEmpty) {
                            return 'Խնդրում ենք մուտքագրել հեռախոսահամարը';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Password Field
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        enabled: !isLoading,
                        decoration: InputDecoration(
                          hintText: l10n.password,
                          prefixIcon: Icon(Icons.lock_outline, color: colorScheme.onSurfaceVariant),
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Խնդրում ենք մուտքագրել գաղտնաբառը';
                          }
                          return null;
                        },
                      ),

                      // Forgot Password / Admin Contact trigger
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: isLoading ? null : () => _showAdminContactDialog(context, l10n),
                          child: Text(
                            l10n.forgotPassword,
                            style: TextStyle(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Login Button
                      ElevatedButton(
                        onPressed: isLoading ? null : () => _onLogin(context),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                l10n.login,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),

                      const SizedBox(height: 20),

                      // Footer - Don't have account? Sign Up
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            l10n.dontHaveAccount,
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const RegisterPage(),
                                ),
                              );
                            },
                            child: Text(
                              l10n.signUp,
                              style: TextStyle(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Divider "կամ"
                      Row(
                        children: [
                          Expanded(child: Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.5))),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              t('or'),
                              style: TextStyle(
                                fontSize: 13,
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.5))),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Underlined Activate Link
                      GestureDetector(
                        onTap: isLoading
                            ? null
                            : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const AccountActivationPage(),
                                  ),
                                );
                              },
                        child: Text(
                          isHy
                              ? 'Ակտիվացնել հաշիվը (Սրահ / Մասնագետ)'
                              : (isRu ? 'Активировать аккаунт (Салон / Специалист)' : 'Activate Account (Salon / Specialist)'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            decoration: TextDecoration.underline,
                            decorationColor: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  },
);
}
}
