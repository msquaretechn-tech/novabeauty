import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/auth/google_auth_service.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/location/current_location_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/referral/referral_link_service.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/app_user.dart';
import '../../../profile/data/repositories/profile_repository_impl.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../bloc/auth_cubit.dart';
import '../widgets/otp_input.dart';

class SignupArgs {
  final int initialStep;
  final String? phone;
  final String? name;
  final String? email;
  final String? city;

  const SignupArgs({
    this.initialStep = 1,
    this.phone,
    this.name,
    this.email,
    this.city,
  });
}

class SignupPage extends StatefulWidget {
  final SignupArgs args;

  const SignupPage({
    super.key,
    this.args = const SignupArgs(),
  });

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  static const String _defaultDialCode = '+91';

  late int _step;
  late final TextEditingController _phoneController;
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _cityController;
  final TextEditingController _passwordController = TextEditingController();

  String _otpCode = '';
  Timer? _resendTimer;
  int _secondsLeft = AppConstants.otpResendSeconds;
  bool _obscurePassword = true;
  bool _submittingProfile = false;
  bool _signingInWithGoogle = false;
  bool _fetchingLocation = false;
  String? _city;

  @override
  void initState() {
    super.initState();
    _step = widget.args.initialStep.clamp(1, 3);
    final initialPhone = _normalizeDigits(widget.args.phone ?? '');
    _phoneController = TextEditingController(text: initialPhone);
    _nameController = TextEditingController(
      text: _isPlaceholderName(widget.args.name) ? '' : (widget.args.name ?? ''),
    );
    _emailController = TextEditingController(text: widget.args.email ?? '');
    final initialCity =
        (widget.args.city != null && widget.args.city!.trim().isNotEmpty)
        ? widget.args.city!.trim()
        : (CurrentLocationService.selectedCity?.trim() ?? '');
    _cityController = TextEditingController(text: initialCity);
    _city = initialCity.isNotEmpty ? initialCity : null;
    if (_step == 2) {
      _startResendTimer();
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isPlaceholderName(String? raw) {
    final trimmed = raw?.trim() ?? '';
    return trimmed.isEmpty || trimmed.toLowerCase().startsWith('nova user');
  }

  String _normalizeDigits(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10 && digits.startsWith('91')) {
      return digits.substring(digits.length - 10);
    }
    return digits;
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() => _secondsLeft = AppConstants.otpResendSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) {
        timer.cancel();
      }
      if (mounted) {
        setState(() => _secondsLeft--);
      }
    });
  }

  String get _countdown =>
      '0:${(_secondsLeft < 0 ? 0 : _secondsLeft).toString().padLeft(2, '0')}';

  void _sendOtp() {
    final phone = _normalizeDigits(_phoneController.text);
    if (phone.length != 10) {
      context.showMessage('Please enter a valid 10-digit mobile number');
      return;
    }
    context.read<AuthCubit>().sendOtp(_defaultDialCode, phone);
  }

  void _verifyOtp() {
    if (_otpCode.length != AppConstants.otpLength) {
      context.showMessage('Please enter the 6-digit OTP');
      return;
    }
    context.read<AuthCubit>().verify(_otpCode);
  }

  Future<void> _completeRegistration() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _normalizeDigits(_phoneController.text);
    final city = _cityController.text.trim();
    final password = _passwordController.text;

    if (name.isEmpty) {
      context.showMessage('Please enter your full name');
      return;
    }
    if (email.isNotEmpty && (!email.contains('@') || !email.contains('.'))) {
      context.showMessage('Please enter a valid email address');
      return;
    }
    if (password.isNotEmpty && password.length < 6) {
      context.showMessage('Password must be at least 6 characters');
      return;
    }

    setState(() => _submittingProfile = true);
    try {
      final currentJson = AuthSession.currentUser;
      final effectiveCity = city.isNotEmpty ? city : _city;
      final existingUser = currentJson != null
          ? AppUser.fromJson(currentJson)
          : AppUser(
              name: name,
              phone: phone,
              email: email,
              city: effectiveCity,
            );
      final updatedDraft = existingUser.copyWith(
        name: name,
        phone: phone.isNotEmpty ? phone : existingUser.phone,
        email: email.isNotEmpty ? email : existingUser.email,
        city: (effectiveCity != null && effectiveCity.isNotEmpty)
            ? effectiveCity
            : existingUser.city,
      );

      final savedUser = await ProfileRepositoryImpl.shared.updateProfile(
        updatedDraft,
      );
      ProfileRepositoryImpl.shared.setUser(savedUser);

      final mergedJson = <String, dynamic>{
        ...?currentJson,
        'name': savedUser.name,
        'phone': savedUser.phone,
        if (savedUser.email.isNotEmpty) 'email': savedUser.email,
        if (savedUser.city != null && savedUser.city!.isNotEmpty)
          'city': savedUser.city,
      };
      await AuthSession.updateUser(mergedJson);

      if (!mounted) return;
      context.showMessage('Account setup complete! Welcome, $name');
      final hasSelectedLocation =
          CurrentLocationService.selectedCity != null &&
          CurrentLocationService.selectedCity!.trim().isNotEmpty;
      Navigator.pushNamedAndRemoveUntil(
        context,
        hasSelectedLocation ? AppRoutes.shell : AppRoutes.location,
        (_) => false,
      );
    } catch (_) {
      if (!mounted) return;
      context.showMessage('Could not save profile details. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _submittingProfile = false);
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _signingInWithGoogle = true);
    try {
      final result = await GoogleAuthService.instance.signIn();
      if (!mounted || result == null) return;

      final resolvedName = GoogleAuthService.resolveDisplayName(
        result.displayName,
        result.email,
      );
      setState(() {
        if (resolvedName.isNotEmpty) {
          _nameController.text = resolvedName;
        }
        if (result.email.trim().isNotEmpty) {
          _emailController.text = result.email.trim();
        }
      });

      final idToken = result.idToken;
      if (idToken == null || idToken.isEmpty) {
        context.showMessage(
          'Google account selected, but no ID token was returned. Please add the Web OAuth client in Firebase Console.',
        );
        return;
      }

      final phone = _normalizeDigits(_phoneController.text);
      final pendingReferral = await ReferralLinkService.instance
          .getPendingCode();
      final typedCity = _cityController.text.trim();
      final res = await const AuthRepositoryImpl().loginWithGoogle(
        idToken: idToken,
        name: resolvedName.isNotEmpty ? resolvedName : null,
        phone: phone.isNotEmpty ? phone : null,
        city: typedCity.isNotEmpty ? typedCity : _city,
        referralCode: pendingReferral,
      );

      if (!mounted) return;
      if (res['success'] == true) {
        final currentJson = AuthSession.currentUser;
        if (resolvedName.isNotEmpty &&
            currentJson != null &&
            _isPlaceholderName(currentJson['name']?.toString())) {
          final merged = Map<String, dynamic>.from(currentJson)
            ..['name'] = resolvedName;
          await AuthSession.updateUser(merged);
        }
        if (!mounted) return;
        context.showMessage(
          res['message']?.toString() ?? 'Signed in with Google successfully',
        );
        final hasSelectedLocation =
            CurrentLocationService.selectedCity != null &&
            CurrentLocationService.selectedCity!.trim().isNotEmpty;
        Navigator.pushNamedAndRemoveUntil(
          context,
          hasSelectedLocation ? AppRoutes.shell : AppRoutes.location,
          (_) => false,
        );
      } else {
        context.showMessage(
          res['message']?.toString() ??
              'Google sign-in failed. Please try again.',
        );
      }
    } on GoogleSignInException catch (e) {
      if (!mounted) return;
      final hint = e.code == GoogleSignInExceptionCode.clientConfigurationError
          ? (e.description?.isNotEmpty == true
                ? 'Google Sign-In config error: ${e.description}'
                : 'Google Sign-In is not configured in Firebase Console yet (add SHA-1 & enable Google provider).')
          : (e.description ?? 'Google Sign-In failed. Please try again.');
      context.showMessage(hint);
    } catch (_) {
      if (!mounted) return;
      context.showMessage(
        'Could not sign in with Google. Please check Firebase OAuth setup.',
      );
    } finally {
      if (mounted) {
        setState(() => _signingInWithGoogle = false);
      }
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _fetchingLocation = true);
    try {
      final info = await CurrentLocationService.fetchCurrentLocation(
        forceRefresh: true,
      );
      if (!mounted) return;
      if (info == null) {
        context.showMessage(
          'Could not get current location. Please allow location access or enter it manually.',
        );
        return;
      }
      setState(() {
        if (info.city.trim().isNotEmpty) {
          _cityController.text = info.city.trim();
          _city = info.city.trim();
        }
      });
    } catch (_) {
      if (!mounted) return;
      context.showMessage('Could not fetch current location.');
    } finally {
      if (mounted) {
        setState(() => _fetchingLocation = false);
      }
    }
  }

  void _goToSignIn() {
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
        if (!isCurrent) return;

        if (state.status == AuthStatus.otpSent && _step == 1) {
          setState(() {
            _step = 2;
            _otpCode = '';
          });
          _startResendTimer();
          context.showMessage('OTP sent successfully');
        } else if (state.status == AuthStatus.otpSent && _step == 2) {
          _startResendTimer();
          context.showMessage('OTP resent successfully');
        } else if (state.status == AuthStatus.verified && _step == 2) {
          _resendTimer?.cancel();
          if (state.isNewUser) {
            final verifiedUser = state.user;
            final verifiedEmail = verifiedUser?['email']?.toString();
            final verifiedCity = verifiedUser?['city']?.toString();
            setState(() {
              _step = 3;
              if (_emailController.text.isEmpty &&
                  verifiedEmail != null &&
                  verifiedEmail.isNotEmpty) {
                _emailController.text = verifiedEmail;
              }
              if (verifiedCity != null && verifiedCity.isNotEmpty) {
                _city = verifiedCity;
                if (_cityController.text.isEmpty) {
                  _cityController.text = verifiedCity;
                }
              }
            });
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
        final isLoading =
            state.status == AuthStatus.loading || _submittingProfile;
        return Scaffold(
          backgroundColor: const Color(0xFFFAF8F3),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 16,
                ),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 480),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 24,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.25),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.gold.withValues(alpha: 0.08),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        AssetConstants.logo,
                        width: 112,
                        height: 92,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Create your account',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _StepProgressIndicator(currentStep: _step),
                      const SizedBox(height: 24),
                      if (_step == 1) _buildStepOne(isLoading),
                      if (_step == 2) _buildStepTwo(state, isLoading),
                      if (_step == 3) _buildStepThree(isLoading),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: _goToSignIn,
                        child: Text.rich(
                          TextSpan(
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textMuted,
                            ),
                            children: [
                              const TextSpan(text: 'Already have an account? '),
                              TextSpan(
                                text: 'Sign In',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.gold,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStepOne(bool isLoading) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Enter Mobile Number',
          textAlign: TextAlign.center,
          style: AppTextStyles.h2.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          "We'll send an OTP to verify your number",
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 22),
        _InputBox(
          controller: _phoneController,
          hint: '10-digit mobile number',
          icon: Icons.phone_rounded,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          onSubmitted: (_) => _sendOtp(),
        ),
        const SizedBox(height: 18),
        CustomButton(
          label: 'Send OTP',
          variant: CustomButtonVariant.gold,
          isLoading: isLoading,
          onPressed: isLoading ? null : _sendOtp,
        ),
      ],
    );
  }

  Widget _buildStepTwo(AuthState state, bool isLoading) {
    final canResend = _secondsLeft <= 0 && !isLoading;
    final phone = _normalizeDigits(_phoneController.text);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Verify Mobile Number',
          textAlign: TextAlign.center,
          style: AppTextStyles.h2.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
            children: [
              const TextSpan(text: 'Enter the 6-digit OTP sent to '),
              TextSpan(
                text: formatPhone(_defaultDialCode, phone),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        OtpInput(
          length: AppConstants.otpLength,
          onChanged: (v) => setState(() => _otpCode = v),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: isLoading
                  ? null
                  : () {
                      _resendTimer?.cancel();
                      setState(() {
                        _step = 1;
                        _otpCode = '';
                      });
                    },
              child: Text(
                'Change number',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            GestureDetector(
              onTap: canResend
                  ? () => context
                        .read<AuthCubit>()
                        .sendOtp(_defaultDialCode, phone)
                  : null,
              child: Text(
                canResend ? 'Resend OTP' : 'Resend in $_countdown',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        CustomButton(
          label: 'Verify OTP',
          variant: CustomButtonVariant.gold,
          isLoading: isLoading,
          onPressed: _otpCode.length == AppConstants.otpLength && !isLoading
              ? _verifyOtp
              : null,
        ),
      ],
    );
  }

  Widget _buildStepThree(bool isLoading) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Complete Registration',
          textAlign: TextAlign.center,
          style: AppTextStyles.h2.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Quick sign-in or fill in your profile details',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton(
            onPressed: (isLoading || _signingInWithGoogle)
                ? null
                : _handleGoogleSignIn,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              side: BorderSide(color: AppColors.gold.withValues(alpha: 0.35)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _signingInWithGoogle
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.gold,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const _GoogleLogo(size: 18),
                      const SizedBox(width: 10),
                      Text(
                        'Continue with Google',
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Divider(
                color: AppColors.gold.withValues(alpha: 0.28),
                thickness: 1,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'OR',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            Expanded(
              child: Divider(
                color: AppColors.gold.withValues(alpha: 0.28),
                thickness: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _InputBox(
          controller: _nameController,
          hint: 'Full Name',
          icon: Icons.person_rounded,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: 12),
        _InputBox(
          controller: _phoneController,
          hint: 'Mobile Number',
          icon: Icons.phone_rounded,
          readOnly: true,
          fillColor: const Color(0xFFFBF6EA),
          textColor: const Color(0xFF9F7E2E),
          iconColor: const Color(0xFFCBB682),
        ),
        const SizedBox(height: 12),
        _InputBox(
          controller: _emailController,
          hint: 'Email Address (Optional)',
          icon: Icons.mail_rounded,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: (_fetchingLocation || isLoading)
                ? null
                : _useCurrentLocation,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.gold,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: _fetchingLocation
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.8,
                      color: AppColors.gold,
                    ),
                  )
                : const Icon(Icons.my_location_rounded, size: 15),
            label: Text(
              _fetchingLocation ? 'Fetching...' : 'Use Current Location',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.gold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        _InputBox(
          controller: _cityController,
          hint: 'City',
          icon: Icons.location_city_rounded,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        _InputBox(
          controller: _passwordController,
          hint: 'Create Password',
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _completeRegistration(),
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: AppColors.gold,
              size: 20,
            ),
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        const SizedBox(height: 20),
        CustomButton(
          label: 'Create Account',
          variant: CustomButtonVariant.gold,
          isLoading: isLoading,
          onPressed: isLoading ? null : _completeRegistration,
        ),
      ],
    );
  }
}

class _StepProgressIndicator extends StatelessWidget {
  final int currentStep;

  const _StepProgressIndicator({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildCircle(1),
        _buildConnector(completed: currentStep > 1),
        _buildCircle(2),
        _buildConnector(completed: currentStep > 2),
        _buildCircle(3),
      ],
    );
  }

  Widget _buildConnector({required bool completed}) {
    return Container(
      width: 36,
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: completed
            ? AppColors.success
            : AppColors.gold.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildCircle(int step) {
    final isCompleted = currentStep > step;
    final isActive = currentStep == step;

    final Color bgColor;
    final Color borderColor;
    if (isCompleted) {
      bgColor = AppColors.successTint;
      borderColor = AppColors.success;
    } else if (isActive) {
      bgColor = AppColors.gold;
      borderColor = AppColors.gold;
    } else {
      bgColor = AppColors.surfaceMuted;
      borderColor = AppColors.gold.withValues(alpha: 0.28);
    }

    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 1.4),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: isCompleted
          ? const Icon(Icons.check_rounded, size: 18, color: AppColors.success)
          : Text(
              '$step',
              style: AppTextStyles.bodyStrong.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: isActive ? Colors.white : AppColors.textMuted,
              ),
            ),
    );
  }
}

class _InputBox extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final Widget? suffixIcon;
  final bool obscureText;
  final bool readOnly;
  final Color? fillColor;
  final Color? textColor;
  final Color? iconColor;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onSubmitted;
  final int maxLines;
  final int? minLines;

  const _InputBox({
    required this.controller,
    required this.hint,
    this.icon,
    this.suffixIcon,
    this.obscureText = false,
    this.readOnly = false,
    this.fillColor,
    this.textColor,
    this.iconColor,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.onSubmitted,
    this.maxLines = 1,
    this.minLines,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: fillColor ?? AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
      ),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        obscureText: obscureText,
        maxLines: maxLines,
        minLines: minLines,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        textCapitalization: textCapitalization,
        inputFormatters: inputFormatters,
        onSubmitted: onSubmitted,
        style: AppTextStyles.bodyStrong.copyWith(
          color: textColor ?? AppColors.navy,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          prefixIcon: icon != null
              ? Icon(
                  icon,
                  color: iconColor ?? AppColors.textMuted,
                  size: 19,
                )
              : null,
          suffixIcon: suffixIcon,
          hintText: hint,
          hintStyle: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textMuted,
            fontSize: 13.5,
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: icon != null ? 10 : 16,
            vertical: 15,
          ),
        ),
      ),
    );
  }
}

class _GoogleLogo extends StatelessWidget {
  final double size;

  const _GoogleLogo({this.size = 18});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.22;
    final center = Offset(s / 2, s / 2);
    final rect = Rect.fromCircle(center: center, radius: (s - stroke) / 2);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red (top)
    canvas.drawArc(rect, -2.35, 1.55, false, arcPaint(const Color(0xFFEA4335)));
    // Yellow (left)
    canvas.drawArc(rect, 2.35, 1.58, false, arcPaint(const Color(0xFFFBBC05)));
    // Green (bottom)
    canvas.drawArc(rect, 0.78, 1.57, false, arcPaint(const Color(0xFF34A853)));
    // Blue (right)
    canvas.drawArc(rect, -0.1, 0.88, false, arcPaint(const Color(0xFF4285F4)));

    // Blue horizontal bar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTRB(center.dx, center.dy - stroke / 2, s, center.dy + stroke / 2),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
