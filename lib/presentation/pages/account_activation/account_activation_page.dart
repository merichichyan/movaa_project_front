import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/l10n/app_localizations.dart';
import 'cubit/account_activation_page_cubit.dart';
import 'cubit/account_activation_page_state.dart';

class AccountActivationPage extends StatelessWidget {
  const AccountActivationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AccountActivationPageCubit>(
      create: (_) => sl<AccountActivationPageCubit>(),
      child: const _AccountActivationPageContent(),
    );
  }
}

class _AccountActivationPageContent extends StatefulWidget {
  const _AccountActivationPageContent();

  @override
  State<_AccountActivationPageContent> createState() => _AccountActivationPageContentState();
}

class _AccountActivationPageContentState extends State<_AccountActivationPageContent> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isSalon = false;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _onActivate(BuildContext context) {
    if (_formKey.currentState?.validate() ?? false) {
      final rawPhone = _phoneController.text.replaceAll(' ', '').trim();
      final phone = rawPhone.startsWith('+374') ? rawPhone : '+374$rawPhone';
      context.read<AccountActivationPageCubit>().activateAccount(
            phone: phone,
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
            isSalon: _isSalon,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final isHy = l10n.locale.languageCode == 'hy';
    final isRu = l10n.locale.languageCode == 'ru';

    final title = _isSalon
        ? (isHy ? 'Ակտիվացնել Սրահի հաշիվը' : (isRu ? 'Активировать аккаунт салона' : 'Activate Salon Account'))
        : (isHy ? 'Ակտիվացնել Մասնագետի հաշիվը' : (isRu ? 'Активировать аккаунт специалиста' : 'Activate Specialist Account'));
    final desc = _isSalon
        ? (isHy
            ? 'Մուտքագրեք ադմինիստրատորի կողմից գրանցված սրահի հեռախոսահամարը, էլ․ հասցեն և սահմանեք գաղտնաբառ:'
            : (isRu
                ? 'Введите номер телефона, зарегистрированный администратором для салона, email и установите пароль.'
                : 'Enter the salon phone number registered by admin, email, and set a password.'))
        : (isHy
            ? 'Մուտքագրեք ադմինիստրատորի կողմից գրանցված մասնագետի հեռախոսահամարը, էլ․ հասցեն և սահմանեք գաղտնաբառ:'
            : (isRu
                ? 'Введите номер телефона, зарегистрированный администратором для специалиста, email и установите пароль.'
                : 'Enter the specialist phone number registered by admin, email, and set a password.'));
    final phoneLabel = isHy ? 'Հեռախոսահամար' : (isRu ? 'Номер телефона' : 'Phone Number');
    final emailLabel = isHy ? 'Էլ. հասցե' : (isRu ? 'Электронная почта' : 'Email Address');
    final passwordLabel = isHy ? 'Նոր Գաղտնաբառ' : (isRu ? 'Новый Пароль' : 'New Password');
    final confirmPasswordLabel =
        isHy ? 'Հաստատել Գաղտնաբառը' : (isRu ? 'Подтвердите Пароль' : 'Confirm Password');
    final activateBtn = isHy ? 'Ակտիվացնել Հաշիվը' : (isRu ? 'Активировать Аккаунт' : 'Activate Account');

    return BlocConsumer<AccountActivationPageCubit, AccountActivationPageState>(
      listener: (context, state) {
        if (state is AccountActivationPageSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _isSalon
                    ? (isHy ? 'Սրահի հաշիվն ակտիվացված է: Դուք մուտք եք գործել:' : (isRu ? 'Аккаунт салона активирован. Вы вошли в систему.' : 'Salon account activated. You are now logged in.'))
                    : (isHy ? 'Մասնագետի հաշիվն ակտիվացված է: Դուք մուտք եք գործել:' : (isRu ? 'Аккаунт специалиста активирован. Вы вошли в систему.' : 'Specialist account activated. You are now logged in.')),
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
          Navigator.of(context).popUntil((route) => route.isFirst);
        } else if (state is AccountActivationPageError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: colorScheme.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is AccountActivationPageLoading;

        return Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              title,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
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
                          // Segment Switch: Specialist vs Salon
                          Container(
                            margin: const EdgeInsets.only(bottom: 20),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHigh.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.all(4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => setState(() => _isSalon = false),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      decoration: BoxDecoration(
                                        color: !_isSalon ? colorScheme.primary : Colors.transparent,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.person_outline,
                                            size: 18,
                                            color: !_isSalon ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            isHy ? 'Մասնագետ' : (isRu ? 'Специалист' : 'Specialist'),
                                            style: TextStyle(
                                              color: !_isSalon ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
                                              fontWeight: !_isSalon ? FontWeight.bold : FontWeight.normal,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => setState(() => _isSalon = true),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      decoration: BoxDecoration(
                                        color: _isSalon ? colorScheme.primary : Colors.transparent,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.storefront_outlined,
                                            size: 18,
                                            color: _isSalon ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            isHy ? 'Սրահ' : (isRu ? 'Салон' : 'Salon'),
                                            style: TextStyle(
                                              color: _isSalon ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
                                              fontWeight: _isSalon ? FontWeight.bold : FontWeight.normal,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 60,
                            height: 60,
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _isSalon ? Icons.storefront_rounded : Icons.badge_outlined,
                              size: 32,
                              color: colorScheme.primary,
                            ),
                          ),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: isSmall ? 18 : 20,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            desc,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: isSmall ? 12 : 13,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Phone field
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            enabled: !isLoading,
                            decoration: InputDecoration(
                              hintText: '99 12 34 56',
                              labelText: phoneLabel,
                              prefixIcon: Icon(Icons.phone_outlined, color: colorScheme.onSurfaceVariant),
                              prefixText: '+374 ',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return isHy ? 'Հեռախոսահամարը պարտադիր է' : (isRu ? 'Номер телефона обязателен' : 'Phone is required');
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Email field
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            enabled: !isLoading,
                            decoration: InputDecoration(
                              hintText: 'example@gmail.com',
                              labelText: emailLabel,
                              prefixIcon: Icon(Icons.email_outlined, color: colorScheme.onSurfaceVariant),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return isHy ? 'Էլ. հասցեն պարտադիր է' : (isRu ? 'Электронная почта обязательна' : 'Email is required');
                              }
                              if (!value.contains('@')) {
                                return isHy ? 'Անվավեր էլ. հասցե' : (isRu ? 'Неверный email' : 'Invalid email');
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Password field
                          TextFormField(
                            controller: _passwordController,
                            obscureText: !_isPasswordVisible,
                            enabled: !isLoading,
                            decoration: InputDecoration(
                              hintText: passwordLabel,
                              prefixIcon: Icon(Icons.lock_outline, color: colorScheme.onSurfaceVariant),
                              suffixIcon: IconButton(
                                icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off),
                                onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return isHy ? 'Գաղտնաբառը պարտադիր է' : (isRu ? 'Пароль обязателен' : 'Password is required');
                              }
                              if (value.length < 6) {
                                return isHy
                                    ? 'Գաղտնաբառը պետք է լինի առնվազն 6 նիշ'
                                    : (isRu ? 'Пароль должен быть не менее 6 символов' : 'Password must be at least 6 characters');
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Confirm Password field
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: !_isConfirmPasswordVisible,
                            enabled: !isLoading,
                            decoration: InputDecoration(
                              hintText: confirmPasswordLabel,
                              prefixIcon: Icon(Icons.lock_outline, color: colorScheme.onSurfaceVariant),
                              suffixIcon: IconButton(
                                icon: Icon(_isConfirmPasswordVisible ? Icons.visibility : Icons.visibility_off),
                                onPressed: () => setState(() => _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return isHy ? 'Հաստատեք գաղտնաբառը' : (isRu ? 'Подтвердите пароль' : 'Confirm password is required');
                              }
                              if (value != _passwordController.text) {
                                return isHy ? 'Գաղտնաբառերը չեն համընկնում' : (isRu ? 'Пароли не совпадают' : 'Passwords do not match');
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 28),

                          // Activate Button
                          ElevatedButton(
                            onPressed: isLoading ? null : () => _onActivate(context),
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
                                    activateBtn,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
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
