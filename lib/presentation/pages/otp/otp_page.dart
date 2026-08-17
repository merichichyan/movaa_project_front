import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/l10n/app_localizations.dart';
import 'cubit/otp_page_cubit.dart';
import 'cubit/otp_page_state.dart';

class OtpPage extends StatelessWidget {
  final String contact;

  const OtpPage({super.key, required this.contact});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<OtpPageCubit>(
      create: (_) => sl<OtpPageCubit>(),
      child: _OtpPageContent(contact: contact),
    );
  }
}

class _OtpPageContent extends StatefulWidget {
  final String contact;

  const _OtpPageContent({required this.contact});

  @override
  State<_OtpPageContent> createState() => _OtpPageContentState();
}

class _OtpPageContentState extends State<_OtpPageContent> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  int _resendCountdown = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _resendCountdown = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCountdown > 0) {
        setState(() => _resendCountdown--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _otpCode =>
      _controllers.map((c) => c.text.trim()).join();

  void _onVerify(BuildContext context) {
    final code = _otpCode;
    if (code.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Խնդրում ենք մուտքագրել ամբողջական 6-անիշ կոդը'),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }
    context.read<OtpPageCubit>().verifyOtp(widget.contact, code);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return BlocConsumer<OtpPageCubit, OtpPageState>(
      listener: (context, state) {
        if (state is OtpPageSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Մուտքն հաջողությամբ հաստատված է'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
          Navigator.of(context).popUntil((route) => route.isFirst);
        } else if (state is OtpPageError) {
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
        final isLoading = state is OtpPageLoading;

        return Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              l10n.enterCode,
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
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.mark_email_read_outlined,
                            color: colorScheme.primary,
                            size: 40,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          l10n.enterCode,
                          style: TextStyle(
                            fontSize: isSmall ? 20 : 22,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${l10n.weSentCodeTo} ${widget.contact}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: isSmall ? 12 : 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 28),

                        // 6-digit OTP Inputs (FittedBox guarantees zero overflow on 360px screens)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(6, (index) {
                              return Padding(
                                padding: EdgeInsets.symmetric(horizontal: isSmall ? 3.0 : 4.0),
                                child: SizedBox(
                                  width: isSmall ? 40 : 44,
                                  height: isSmall ? 48 : 52,
                                  child: TextFormField(
                                    controller: _controllers[index],
                                    focusNode: _focusNodes[index],
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    enabled: !isLoading,
                                    style: TextStyle(
                                      fontSize: isSmall ? 18 : 20,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    ),
                                    maxLength: 1,
                                    decoration: const InputDecoration(
                                      counterText: '',
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                    onChanged: (value) {
                                      if (value.isNotEmpty && index < 5) {
                                        _focusNodes[index + 1].requestFocus();
                                      } else if (value.isEmpty && index > 0) {
                                        _focusNodes[index - 1].requestFocus();
                                      }
                                      if (_otpCode.length == 6) {
                                        _onVerify(context);
                                      }
                                    },
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Resend Timer Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _resendCountdown > 0
                                  ? '${l10n.resendCodeIn} ${_resendCountdown}s'
                                  : l10n.resendCodeIn,
                              style: TextStyle(
                                color: _resendCountdown > 0
                                    ? colorScheme.onSurfaceVariant
                                    : colorScheme.primary,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            if (_resendCountdown == 0)
                              TextButton(
                                onPressed: () {
                                  _startTimer();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Նոր կոդը ուղարկված է'),
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                },
                                child: const Text('Ուղարկել կրկին'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Verify Button
                        ElevatedButton(
                          onPressed: isLoading ? null : () => _onVerify(context),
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
                                  l10n.verify,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ],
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
