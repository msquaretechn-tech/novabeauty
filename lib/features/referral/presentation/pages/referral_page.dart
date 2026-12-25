import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../data/repositories/referral_repository.dart';
import '../../domain/entities/referral_info.dart';
import '../bloc/referral_cubit.dart';

class ReferralPage extends StatelessWidget {
  const ReferralPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReferralCubit(const ReferralRepository())..load(),
      child: const _ReferralView(),
    );
  }
}

class _ReferralView extends StatelessWidget {
  const _ReferralView();

  void _copyCode(BuildContext context, String code) {
    Clipboard.setData(ClipboardData(text: code));
    context.showMessage('Referral code copied!');
  }

  Future<void> _shareInvite(BuildContext context, ReferralInfo info) async {
    try {
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
      await SharePlus.instance.share(
        ShareParams(
          text: info.shareMessage,
          subject: 'Join Nova Beauty & Earn Sign-Up Bonus',
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (context.mounted) {
        context.showMessage(
          'Could not open share sheet. Please do a full app restart (flutter run).',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(title: 'Refer & Earn'),
      body: SafeArea(
        child: BlocBuilder<ReferralCubit, ReferralState>(
          builder: (context, state) {
            if (state.status == ReferralStatus.loading ||
                state.status == ReferralStatus.initial) {
              return const Center(child: AppLoader());
            }

            if (state.status == ReferralStatus.failure || state.info == null) {
              return _ReferralError(
                message: state.message ?? 'Could not load referral details.',
                onRetry: () => context.read<ReferralCubit>().load(),
              );
            }

            final info = state.info!;
            return RefreshIndicator(
              color: AppColors.gold,
              onRefresh: () => context.read<ReferralCubit>().load(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  _HeroInviteCard(
                    info: info,
                    onCopy: () => _copyCode(context, info.referralCode),
                    onShare: () => _shareInvite(context, info),
                  ),
                  const SizedBox(height: 18),
                  _HowItWorksCard(info: info),
                  const SizedBox(height: 18),
                  _EarningsAndHistoryCard(info: info),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HeroInviteCard extends StatelessWidget {
  final ReferralInfo info;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  const _HeroInviteCard({
    required this.info,
    required this.onCopy,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.navyDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
            ),
            child: const Text(
              'SHARE & SIGN-UP BONUS',
              style: TextStyle(
                fontFamily: AppTextStyles.bodyFont,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
                color: AppColors.goldTint,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Invite friends, earn ₹${info.rewardAmount}',
            style: AppTextStyles.h1.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Your friend gets ₹${info.signupBonus} sign-up bonus when they join with your code, and you earn ₹${info.rewardAmount} too.',
            style: AppTextStyles.body.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'YOUR REFERRAL CODE',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white.withValues(alpha: 0.65),
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        info.referralCode.isEmpty ? '—' : info.referralCode,
                        style: AppTextStyles.h2.copyWith(
                          color: AppColors.goldTint,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: info.referralCode.isEmpty ? null : onCopy,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.goldTint,
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CustomButton(
            label: 'Share Invite Link',
            icon: Icons.share_rounded,
            variant: CustomButtonVariant.gold,
            onPressed: info.referralCode.isEmpty ? null : onShare,
          ),
        ],
      ),
    );
  }
}

class _HowItWorksCard extends StatelessWidget {
  final ReferralInfo info;

  const _HowItWorksCard({required this.info});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('How it works', style: AppTextStyles.h3),
          const SizedBox(height: 12),
          _StepRow(
            step: '1',
            title: 'Share your code or link',
            subtitle: 'Send your unique invite link to friends via WhatsApp or SMS.',
          ),
          const SizedBox(height: 12),
          _StepRow(
            step: '2',
            title: 'Friend signs up & verifies',
            subtitle:
                'They install Nova Beauty and sign up using your code (auto-detected via link).',
          ),
          const SizedBox(height: 12),
          _StepRow(
            step: '3',
            title: 'Both receive sign-up bonus',
            subtitle:
                'Your friend gets ₹${info.signupBonus} and you earn ₹${info.rewardAmount} in your wallet.',
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final String step;
  final String title;
  final String subtitle;

  const _StepRow({
    required this.step,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.goldTint,
            shape: BoxShape.circle,
          ),
          child: Text(
            step,
            style: AppTextStyles.bodyStrong.copyWith(color: AppColors.navy),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.bodyStrong),
              const SizedBox(height: 2),
              Text(subtitle, style: AppTextStyles.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _EarningsAndHistoryCard extends StatelessWidget {
  final ReferralInfo info;

  const _EarningsAndHistoryCard({required this.info});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Your Referral Earnings', style: AppTextStyles.h3),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.successTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '₹${info.totalEarned}',
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (info.referrals.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No referrals yet. Share your code to start earning!',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            )
          else
            ...List.generate(info.referrals.length, (i) {
              final item = info.referrals[i];
              final isLast = i == info.referrals.length - 1;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.surfaceMuted,
                          child: Text(
                            item.name.isNotEmpty
                                ? item.name[0].toUpperCase()
                                : 'F',
                            style: AppTextStyles.bodyStrong,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name, style: AppTextStyles.bodyStrong),
                              Text(
                                item.isCompleted
                                    ? 'Earned ₹${item.reward}'
                                    : 'Pending verification',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: item.isCompleted
                                ? AppColors.successTint
                                : AppColors.warningTint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            item.isCompleted ? 'Completed' : 'Pending',
                            style: AppTextStyles.caption.copyWith(
                              color: item.isCompleted
                                  ? AppColors.success
                                  : AppColors.warning,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast) const Divider(height: 1, color: AppColors.border),
                ],
              );
            }),
        ],
      ),
    );
  }
}

class _ReferralError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ReferralError({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.card_giftcard_rounded,
              size: 44,
              color: AppColors.gold,
            ),
            const SizedBox(height: 12),
            const Text(
              'Refer & Earn unavailable',
              style: AppTextStyles.h3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 150,
              child: CustomButton(
                label: 'Retry',
                onPressed: onRetry,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
