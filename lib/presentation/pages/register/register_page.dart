import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/l10n/app_localizations.dart';
import 'cubit/register_page_cubit.dart';
import 'cubit/register_page_state.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RegisterPageCubit>(
      create: (_) => sl<RegisterPageCubit>(),
      child: const _RegisterPageContent(),
    );
  }
}

class _RegisterPageContent extends StatefulWidget {
  const _RegisterPageContent();

  @override
  State<_RegisterPageContent> createState() => _RegisterPageContentState();
}

class _RegisterPageContentState extends State<_RegisterPageContent> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_onPasswordChanged);
    _confirmPasswordController.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _passwordController.removeListener(_onPasswordChanged);
    _confirmPasswordController.removeListener(_onPasswordChanged);
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool get _isLengthValid {
    final p = _passwordController.text.trim();
    return p.length >= 6 && p.length <= 20;
  }

  bool get _hasUpper => RegExp(r'[A-Z]').hasMatch(_passwordController.text);
  bool get _hasLower => RegExp(r'[a-z]').hasMatch(_passwordController.text);
  bool get _hasDigit => RegExp(r'[0-9]').hasMatch(_passwordController.text);
  bool get _hasSymbol => RegExp(r'[!@#$%^&*()_+\-=\[\]{};:"\\|,.<>\/?~`\W]').hasMatch(_passwordController.text);

  bool get _doPasswordsMatch =>
      _passwordController.text.isNotEmpty &&
      _confirmPasswordController.text == _passwordController.text;

  bool get _isPasswordFullyValid => _isLengthValid && _hasUpper && _hasLower && _hasDigit && _hasSymbol;

  void _onRegister(BuildContext context) {
    if (_formKey.currentState?.validate() ?? false) {
      final rawPhone = _phoneController.text.replaceAll(' ', '').trim();
      final phone = rawPhone.startsWith('+374') ? rawPhone : '+374$rawPhone';
      final firstName = _firstNameController.text.trim();
      final lastName = _lastNameController.text.trim();
      final fullName = '$firstName $lastName'.trim();

      context.read<RegisterPageCubit>().register(
            phone,
            _passwordController.text.trim(),
            fullName: fullName.isNotEmpty ? fullName : null,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return BlocConsumer<RegisterPageCubit, RegisterPageState>(
      listener: (context, state) {
        if (state is RegisterPageSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10n.locale.languageCode == 'hy'
                    ? 'Գրանցումն հաջողվել է'
                    : (l10n.locale.languageCode == 'ru'
                        ? 'Регистрация успешна'
                        : 'Registration successful'),
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
          Navigator.pop(context);
        } else if (state is RegisterPageError) {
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
        final isLoading = state is RegisterPageLoading;

        return Scaffold(
          backgroundColor: colorScheme.surface,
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
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Title
                          Text(
                            l10n.signUp,
                            style: TextStyle(
                              fontSize: isSmall ? 20 : 22,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.signUpToGetStarted,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: isSmall ? 12 : 13,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 28),

                          // First Name & Last Name Fields (stacked on <= 360px, side-by-side otherwise)
                          if (isSmall) ...[
                            TextFormField(
                              controller: _firstNameController,
                              keyboardType: TextInputType.name,
                              textCapitalization: TextCapitalization.words,
                              enabled: !isLoading,
                              decoration: InputDecoration(
                                hintText: l10n.firstName,
                                prefixIcon: Icon(Icons.person_outline, color: colorScheme.onSurfaceVariant),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.locale.languageCode == 'hy'
                                      ? 'Մուտքագրեք անունը'
                                      : (l10n.locale.languageCode == 'ru'
                                          ? 'Введите имя'
                                          : 'Please enter first name');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _lastNameController,
                              keyboardType: TextInputType.name,
                              textCapitalization: TextCapitalization.words,
                              enabled: !isLoading,
                              decoration: InputDecoration(
                                hintText: l10n.lastName,
                                prefixIcon: Icon(Icons.person_outline, color: colorScheme.onSurfaceVariant),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.locale.languageCode == 'hy'
                                      ? 'Մուտքագրեք ազգանունը'
                                      : (l10n.locale.languageCode == 'ru'
                                          ? 'Введите фамилию'
                                          : 'Please enter last name');
                                }
                                return null;
                              },
                            ),
                          ] else
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _firstNameController,
                                    keyboardType: TextInputType.name,
                                    textCapitalization: TextCapitalization.words,
                                    enabled: !isLoading,
                                    decoration: InputDecoration(
                                      hintText: l10n.firstName,
                                      prefixIcon: Icon(Icons.person_outline, color: colorScheme.onSurfaceVariant),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.trim().isEmpty) {
                                        return l10n.locale.languageCode == 'hy'
                                            ? 'Մուտքագրեք անունը'
                                            : (l10n.locale.languageCode == 'ru'
                                                ? 'Введите имя'
                                                : 'Please enter first name');
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: _lastNameController,
                                    keyboardType: TextInputType.name,
                                    textCapitalization: TextCapitalization.words,
                                    enabled: !isLoading,
                                    decoration: InputDecoration(
                                      hintText: l10n.lastName,
                                      prefixIcon: Icon(Icons.person_outline, color: colorScheme.onSurfaceVariant),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.trim().isEmpty) {
                                        return l10n.locale.languageCode == 'hy'
                                            ? 'Մուտքագրեք ազգանունը'
                                            : (l10n.locale.languageCode == 'ru'
                                                ? 'Введите фамилию'
                                                : 'Please enter last name');
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 16),

                          // Phone Field
                          TextFormField(
                            controller: _phoneController,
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
                                return l10n.locale.languageCode == 'hy'
                                    ? 'Խնդրում ենք մուտքագրել հեռախոսահամարը'
                                    : (l10n.locale.languageCode == 'ru'
                                        ? 'Введите номер телефона'
                                        : 'Please enter phone number');
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Password Field
                          TextFormField(
                            controller: _passwordController,
                            obscureText: !_isPasswordVisible,
                            enabled: !isLoading,
                            decoration: InputDecoration(
                              hintText: l10n.password,
                              prefixIcon: Icon(Icons.lock_outline, color: colorScheme.onSurfaceVariant),
                              suffixIcon: IconButton(
                                icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off),
                                onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.locale.languageCode == 'hy'
                                    ? 'Խնդրում ենք մուտքագրել գաղտնաբառը'
                                    : (l10n.locale.languageCode == 'ru'
                                        ? 'Введите пароль'
                                        : 'Please enter password');
                              }
                              if (!_isPasswordFullyValid) {
                                return l10n.locale.languageCode == 'hy'
                                    ? 'Գաղտնաբառը չի համապատասխանում պահանջներին'
                                    : (l10n.locale.languageCode == 'ru'
                                        ? 'Пароль не соответствует требованиям'
                                        : 'Password does not meet requirements');
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Confirm Password Field
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: !_isConfirmPasswordVisible,
                            enabled: !isLoading,
                            decoration: InputDecoration(
                              hintText: l10n.locale.languageCode == 'hy'
                                  ? 'Կրկնել գաղտնաբառը'
                                  : (l10n.locale.languageCode == 'ru'
                                      ? 'Подтвердите пароль'
                                      : 'Confirm Password'),
                              prefixIcon: Icon(Icons.lock_outline, color: colorScheme.onSurfaceVariant),
                              suffixIcon: IconButton(
                                icon: Icon(_isConfirmPasswordVisible ? Icons.visibility : Icons.visibility_off),
                                onPressed: () => setState(() => _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Խնդրում ենք հաստատել գաղտնաբառը';
                              }
                              if (value != _passwordController.text) {
                                return 'Գաղտնաբառերը չեն համընկնում';
                              }
                              return null;
                            },
                          ),
                          _buildPasswordChecklist(l10n, colorScheme),
                          const SizedBox(height: 24),

                          // Register Button
                          ElevatedButton(
                            onPressed: isLoading ? null : () => _onRegister(context),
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
                                    l10n.signUp,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 20),

                          // Already have account? Login
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                l10n.locale.languageCode == 'hy'
                                    ? 'Ունե՞ք հաշիվ:'
                                    : (l10n.locale.languageCode == 'ru'
                                        ? 'Уже есть аккаунт?'
                                        : 'Already have an account?'),
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 4),
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Text(
                                  l10n.login,
                                  style: TextStyle(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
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

  Widget _buildPasswordChecklist(AppLocalizations l10n, ColorScheme colorScheme) {
    final isHy = l10n.locale.languageCode == 'hy';
    final isRu = l10n.locale.languageCode == 'ru';

    final items = [
      (isHy ? '6-20 նիշ' : (isRu ? '6-20 символов' : '6-20 characters'), _isLengthValid),
      (isHy ? 'Մեծատառ (A-Z)' : (isRu ? 'Заглавная (A-Z)' : 'Uppercase (A-Z)'), _hasUpper),
      (isHy ? 'Փոքրատառ (a-z)' : (isRu ? 'Строчная (a-z)' : 'Lowercase (a-z)'), _hasLower),
      (isHy ? 'Թիվ (0-9)' : (isRu ? 'Цифра (0-9)' : 'Digit (0-9)'), _hasDigit),
      (isHy ? 'Սիմվոլ (!@#...)' : (isRu ? 'Символ (!@#...)' : 'Symbol (!@#...)'), _hasSymbol),
      (isHy ? 'Համընկնում են' : (isRu ? 'Совпадают' : 'Passwords match'), _doPasswordsMatch),
    ];

    final isAllPassed = _isPasswordFullyValid && _doPasswordsMatch;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(top: 14, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isAllPassed
            ? Colors.green.withValues(alpha: 0.08)
            : colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isAllPassed
              ? Colors.green.withValues(alpha: 0.4)
              : colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isAllPassed ? Icons.verified_user_rounded : Icons.shield_outlined,
                size: 14,
                color: isAllPassed ? Colors.green.shade700 : colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 6),
              Text(
                isHy
                    ? 'Գաղտնաբառի պահանջները'
                    : (isRu ? 'Требования к паролю' : 'Password requirements'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: isAllPassed ? Colors.green.shade700 : colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 4.8,
              crossAxisSpacing: 10,
              mainAxisSpacing: 6,
            ),
            itemBuilder: (context, index) {
              final label = items[index].$1;
              final isSatisfied = items[index].$2;
              return Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSatisfied
                          ? Colors.green.shade600
                          : colorScheme.onSurfaceVariant.withValues(alpha: 0.15),
                    ),
                    child: Icon(
                      isSatisfied ? Icons.check_rounded : Icons.close_rounded,
                      size: 12,
                      color: isSatisfied
                          ? Colors.white
                          : colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: isSatisfied ? FontWeight.w600 : FontWeight.normal,
                        color: isSatisfied
                            ? Colors.green.shade700
                            : colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
