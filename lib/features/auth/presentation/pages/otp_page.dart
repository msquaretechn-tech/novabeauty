import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/location/current_location_service.dart';
import '../../../../core/referral/referral_link_service.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../bloc/auth_cubit.dart';
import '../widgets/otp_input.dart';
import 'signup_page.dart';

class OtpPage extends StatefulWidget {
  const OtpPage({super.key});

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final TextEditingController _referralController = TextEditingController();
  Timer? _timer;
  int _secondsLeft = AppConstants.otpResendSeconds;
  String _code = '';

  @override
  void initState() {
    super.initState();
    _startTimer();
    _loadPendingReferral();
  }

  Future<void> _loadPendingReferral() async {
    final code = await ReferralLinkService.instance.getPendingCode();
    if (!mounted || code == null) return;
    if (_referralController.text.isEmpty) {
      _referralController.text = code;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = AppConstants.otpResendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) {
        t.cancel();
      }
      if (mounted) setState(() => _secondsLeft--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _referralController.dispose();
    super.dispose();
  }

  String get _countdown =>
      '0:${(_secondsLeft < 0 ? 0 : _secondsLeft).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
        if (state.status == AuthStatus.verified) {
          if (state.isNewUser) {
            final user = state.user;
            Navigator.pushReplacementNamed(
              context,
              AppRoutes.signup,
              arguments: SignupArgs(
                initialStep: 3,
                phone: state.number,
                email: user?['email']?.toString(),
                city: user?['city']?.toString(),
              ),
            );
          } else {
            final hasSelectedLocation =
                CurrentLocationService.selectedCity != null &&
                CurrentLocationService.selectedCity!.trim().isNotEmpty;
            Navigator.pushNamedAndRemoveUntil(
              context,
              hasSelectedLocation ? AppRoutes.shell : AppRoutes.location,
              (_) => false,
            );
          }
        } else if (state.status == AuthStatus.failure &&
            state.message != null) {
          context.showMessage(state.message!);
        }
      },
      builder: (context, state) {
        final canResend = _secondsLeft <= 0;
        return Scaffold(
          appBar: const AppTopBar(title: ''),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  const Text('Verification Code', style: AppTextStyles.h1),
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(
                      style: AppTextStyles.body,
                      children: [
                        const TextSpan(
                          text: 'Please enter the 6-digit code sent to ',
                        ),
                        TextSpan(
                          text: formatPhone(state.dialCode, state.number),
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.gold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  OtpInput(
                    length: AppConstants.otpLength,
                    onChanged: (v) => setState(() => _code = v),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Didn't receive OTP?",
                        style: AppTextStyles.caption,
                      ),
                      GestureDetector(
                        onTap: canResend
                            ? () {
                                context.read<AuthCubit>().sendOtp(
                                  state.dialCode,
                                  state.number,
                                );
                                _startTimer();
                              }
                            : null,
                        child: Text(
                          canResend ? 'Resend' : 'Resend in $_countdown',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: TextField(
                      controller: _referralController,
                      textCapitalization: TextCapitalization.characters,
                      style: AppTextStyles.bodyStrong,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.card_giftcard_outlined,
                          color: AppColors.gold,
                        ),
                        hintText: 'Referral Code (Optional)',
                        hintStyle: AppTextStyles.body.copyWith(
                          color: AppColors.textMuted,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  CustomButton(
                    label: 'Verify & Proceed',
                    isLoading: state.status == AuthStatus.loading,
                    onPressed: _code.length == AppConstants.otpLength
                        ? () => context.read<AuthCubit>().verify(
                            _code,
                            referralCode: _referralController.text,
                          )
                        : null,
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
