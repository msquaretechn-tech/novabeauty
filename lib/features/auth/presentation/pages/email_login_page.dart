import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/asset_constants.dart';
import '../../../../core/location/current_location_service.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/app_user.dart';
import '../../../../shared/widgets/keyboard_inset_padding.dart';
import '../../../profile/data/repositories/profile_repository_impl.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../bloc/auth_cubit.dart';

class EmailLoginPage extends StatefulWidget {
  const EmailLoginPage({super.key});

  @override
  State<EmailLoginPage> createState() => _EmailLoginPageState();
}

class _EmailLoginPageState extends State<EmailLoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty) {
      context.showMessage('Please enter your email address');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      context.showMessage('Please enter a valid email address');
      return;
    }
    if (password.isEmpty) {
      context.showMessage('Please enter your password');
      return;
    }

    context.read<AuthCubit>().loginWithEmail(email, password);
  }

  void _goToMobileLogin() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  void _showForgotPasswordDialog() {
    final resetEmailController = TextEditingController(
      text: _emailController.text.trim(),
    );
    final otpController = TextEditingController();
    final newPassController = TextEditingController();
    var stepTwo = false;
    var submitting = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            Widget inputBox({
              required TextEditingController controller,
              required String hint,
              required IconData icon,
              TextInputType? keyboardType,
              bool obscure = false,
            }) {
              return Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  obscureText: obscure,
                  style: AppTextStyles.bodyStrong,
                  decoration: InputDecoration(
                    prefixIcon: Icon(icon, color: AppColors.textMuted),
                    hintText: hint,
                    hintStyle: AppTextStyles.body.copyWith(
                      color: AppColors.textMuted,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                  ),
                ),
              );
            }

            return KeyboardInsetPadding(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.border,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text('Reset Password', style: AppTextStyles.h2),
                        const SizedBox(height: 8),
                        Text(
                          stepTwo
                              ? 'Enter the 6-digit OTP sent to ${resetEmailController.text.trim()} and your new password.'
                              : 'Enter your registered email address and we will send you a 6-digit reset OTP.',
                          style: AppTextStyles.body,
                        ),
                        const SizedBox(height: 20),
                        if (!stepTwo)
                          inputBox(
                            controller: resetEmailController,
                            hint: 'Email Address',
                            icon: Icons.mail_outline_rounded,
                            keyboardType: TextInputType.emailAddress,
                          )
                        else ...[
                          inputBox(
                            controller: otpController,
                            hint: '6-digit OTP',
                            icon: Icons.pin_outlined,
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 12),
                          inputBox(
                            controller: newPassController,
                            hint: 'New Password',
                            icon: Icons.lock_outline_rounded,
                            obscure: true,
                          ),
                        ],
                        const SizedBox(height: 24),
                        CustomButton(
                          label: submitting
                              ? 'Please wait...'
                              : (stepTwo ? 'Reset Password' : 'Send Reset OTP'),
                          variant: CustomButtonVariant.gold,
                          onPressed: submitting
                              ? null
                              : () async {
                                  final email = resetEmailController.text
                                      .trim();
                                  if (!stepTwo) {
                                    if (email.isEmpty || !email.contains('@')) {
                                      sheetContext.showMessage(
                                        'Enter a valid email address',
                                      );
                                      return;
                                    }
                                    setSheetState(() => submitting = true);
                                    try {
                                      final res =
                                          await const AuthRepositoryImpl()
                                              .forgotPassword(email);
                                      if (!sheetContext.mounted) return;
                                      if (res['success'] == true) {
                                        setSheetState(() {
                                          submitting = false;
                                          stepTwo = true;
                                        });
                                      } else {
                                        setSheetState(() => submitting = false);
                                        sheetContext.showMessage(
                                          res['message']?.toString() ??
                                              'Could not send reset OTP.',
                                        );
                                      }
                                    } catch (_) {
                                      if (!sheetContext.mounted) return;
                                      setSheetState(() => submitting = false);
                                      sheetContext.showMessage(
                                        'Could not connect to server.',
                                      );
                                    }
                                  } else {
                                    final otp = otpController.text.trim();
                                    final newPass = newPassController.text;
                                    if (otp.length < 4 || newPass.isEmpty) {
                                      sheetContext.showMessage(
                                        'Enter OTP and new password',
                                      );
                                      return;
                                    }
                                    setSheetState(() => submitting = true);
                                    try {
                                      final res =
                                          await const AuthRepositoryImpl()
                                              .resetPassword(
                                                email: email,
                                                otp: otp,
                                                newPassword: newPass,
                                              );
                                      if (!sheetContext.mounted) return;
                                      if (res['success'] == true) {
                                        Navigator.pop(sheetContext);
                                        if (mounted) {
                                          context.showMessage(
                                            res['message']?.toString() ??
                                                'Password updated successfully',
                                          );
                                        }
                                      } else {
                                        setSheetState(() => submitting = false);
                                        sheetContext.showMessage(
                                          res['message']?.toString() ??
                                              'Invalid OTP or password.',
                                        );
                                      }
                                    } catch (_) {
                                      if (!sheetContext.mounted) return;
                                      setSheetState(() => submitting = false);
                                      sheetContext.showMessage(
                                        'Could not connect to server.',
                                      );
                                    }
                                  }
                                },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state.status == AuthStatus.verified) {
          if (state.user != null) {
            ProfileRepositoryImpl.shared.setUser(AppUser.fromJson(state.user!));
          }
          final name = state.user?['name'] as String?;
          final msg = name != null && name.isNotEmpty
              ? 'Welcome back, $name!'
              : (state.message ?? 'Login successful');
          context.showMessage(msg);
          final hasSelectedLocation =
              CurrentLocationService.selectedCity != null &&
              CurrentLocationService.selectedCity!.trim().isNotEmpty;
          Navigator.pushNamedAndRemoveUntil(
            context,
            hasSelectedLocation ? AppRoutes.shell : AppRoutes.location,
            (_) => false,
          );
        } else if (state.status == AuthStatus.failure &&
            state.message != null) {
          context.showMessage(state.message!);
        }
      },
      builder: (context, state) {
        final isLoading = state.status == AuthStatus.loading;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            const SizedBox(height: 16),

                            // Top pill: ✦ NOVA BEAUTY ✦
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.goldTint,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppColors.gold),
                              ),
                              child: Text(
                                '✦ NOVA BEAUTY ✦',
                                style: AppTextStyles.label.copyWith(
                                  fontSize: 11,
                                  letterSpacing: 1.4,
                                  color: AppColors.gold,
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Nova Beauty Brand Logo
                            Image.asset(
                              AssetConstants.logo,
                              width: 155,
                              height: 130,
                              fit: BoxFit.contain,
                            ),

                            const SizedBox(height: 18),

                            // Welcome text
                            Text(
                              'Welcome back! Sign in to continue ✨',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyStrong.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textBody,
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Email Address Field
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: TextField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                style: AppTextStyles.bodyStrong.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.navy,
                                ),
                                decoration: InputDecoration(
                                  prefixIcon: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    child: Icon(
                                      Icons.mail_outline_rounded,
                                      color: AppColors.textMuted,
                                      size: 20,
                                    ),
                                  ),
                                  prefixIconConstraints: const BoxConstraints(
                                    minWidth: 48,
                                  ),
                                  hintText: 'Email Address',
                                  hintStyle: AppTextStyles.body.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 16,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Password Field
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: TextField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _handleLogin(),
                                style: AppTextStyles.bodyStrong.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.navy,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Password',
                                  hintStyle: AppTextStyles.body.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: AppColors.gold,
                                      size: 20,
                                    ),
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 10),

                            // Forgot Password?
                            Align(
                              alignment: Alignment.centerRight,
                              child: GestureDetector(
                                onTap: _showForgotPasswordDialog,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    'Forgot Password?',
                                    style: AppTextStyles.bodyStrong.copyWith(
                                      color: AppColors.gold,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 22),

                            // Login Button
                            CustomButton(
                              label: 'Login',
                              variant: CustomButtonVariant.gold,
                              isLoading: isLoading,
                              onPressed: _handleLogin,
                            ),

                            const SizedBox(height: 20),

                            // Continue with Mobile
                            GestureDetector(
                              onTap: _goToMobileLogin,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Text(
                                  'Continue with Mobile',
                                  style: AppTextStyles.bodyStrong.copyWith(
                                    color: AppColors.gold,
                                    decoration: TextDecoration.underline,
                                    decorationColor: AppColors.gold,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Don't have an account? Register Here
                            GestureDetector(
                              onTap: () {
                                Navigator.pushNamed(context, AppRoutes.signup);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Text.rich(
                                  TextSpan(
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textBody,
                                    ),
                                    children: [
                                      const TextSpan(
                                        text: "Don't have an account? ",
                                      ),
                                      TextSpan(
                                        text: 'Register Here',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.gold,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),
                          ],
                        ),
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
