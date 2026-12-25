import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../auth/presentation/bloc/auth_cubit.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/usecases/profile_usecases.dart';
import '../bloc/profile_cubit.dart';
import '../widget/delete_account.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  void _openInApp(BuildContext context, String title, String url) {
    Navigator.pushNamed(
      context,
      AppRoutes.webView,
      arguments: InAppWebViewArgs(title: title, url: url),
    );
  }

  Future<void> _handleDeleteAccount(BuildContext context) async {
    final confirmed = await DeleteAccountDialog.show(context);
    if (!confirmed || !context.mounted) return;

    final navigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.maybeOf(context);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.gold),
        ),
      ),
    );

    try {
      final res = await ProfileRepositoryImpl.shared.deleteAccount();
      if (navigator.canPop()) navigator.pop();
      final message =
          res['message']?.toString() ?? 'Account deleted successfully.';
      messenger?.showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.navy,
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (context.mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (_) => false,
        );
      }
    } catch (e) {
      if (navigator.canPop()) navigator.pop();
      final message = e is ApiException
          ? e.message
          : 'Could not delete account. Please try again.';
      messenger?.showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openEditProfile(
    BuildContext context,
    UserProfile profile,
  ) async {
    final cubit = context.read<ProfileCubit>();
    await Navigator.pushNamed(
      context,
      AppRoutes.editProfile,
      arguments: profile.user,
    );
    cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          ProfileCubit(GetProfile(ProfileRepositoryImpl.shared))..load(),
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<ProfileCubit, UserProfile?>(
            builder: (context, profile) {
              if (profile == null) return const AppLoader();

              return RefreshIndicator(
                color: AppColors.navy,
                onRefresh: () => context.read<ProfileCubit>().load(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
                  children: [
                  const Text('My Profile', style: AppTextStyles.h1),
                  const SizedBox(height: 16),
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _openEditProfile(context, profile),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.navyDeep,
                            AppColors.navy,
                            AppColors.navyGlow,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.navy.withValues(alpha: 0.16),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.gold.withValues(alpha: 0.7),
                                    width: 1.5,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 28,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.12),
                                  child:
                                      (profile.user.profilePic != null &&
                                          profile.user.profilePic!.isNotEmpty)
                                      ? ClipOval(
                                          child: AppImage(
                                            profile.user.profilePic!
                                                    .startsWith('/')
                                                ? '${ApiEndpoints.baseUrl}${profile.user.profilePic}'
                                                : profile.user.profilePic,
                                            width: 56,
                                            height: 56,
                                            placeholderIcon: Icons.person,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.person,
                                          size: 28,
                                          color: AppColors.gold,
                                        ),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppColors.gold,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.navy,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.edit,
                                    size: 9,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.user.name.isNotEmpty
                                      ? profile.user.name
                                      : 'Guest User',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.h2.copyWith(
                                    color: Colors.white,
                                    fontSize: 18,
                                  ),
                                ),
                                if (profile.user.phone.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    profile.user.phone,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption.copyWith(
                                      color:
                                          Colors.white.withValues(alpha: 0.75),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                                if (profile.user.email.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    profile.user.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption.copyWith(
                                      color:
                                          Colors.white.withValues(alpha: 0.75),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.chevron_right,
                            size: 20,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const _SectionLabel('MY ACCOUNT'),
                  _MenuCard(
                    children: [
                      _MenuRow(
                        'My Saved Addresses',
                        icon: Icons.location_on_outlined,
                        iconBg: AppColors.goldTint,
                        iconColor: AppColors.gold,
                        onTap: () =>
                            Navigator.pushNamed(context, AppRoutes.addresses),
                      ),
                      _MenuRow(
                        'Nova Wallet',
                        icon: Icons.account_balance_wallet_outlined,
                        iconBg: AppColors.goldTint,
                        iconColor: AppColors.gold,
                        trailing: '${profile.walletBalance.rupees}.00',
                        trailingColor: AppColors.gold,
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.wallet,
                        ),
                      ),
                      _MenuRow(
                        'Refer & Earn',
                        icon: Icons.card_giftcard_outlined,
                        iconBg: AppColors.goldTint,
                        iconColor: AppColors.gold,
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.referral,
                        ),
                      ),
                      _MenuRow(
                        'Notifications',
                        icon: Icons.notifications_outlined,
                        iconBg: AppColors.goldTint,
                        iconColor: AppColors.gold,
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.notifications,
                        ),
                      ),
                      _MenuRow(
                        'Delete My Account',
                        icon: Icons.delete_outline,
                        iconBg: AppColors.dangerTint,
                        iconColor: AppColors.danger,
                        titleColor: AppColors.danger,
                        isLast: true,
                        onTap: () => _handleDeleteAccount(context),
                      ),
                    ],
                  ),
                  const _SectionLabel('HELP & INFORMATION'),
                  _MenuCard(
                    children: [
                      _MenuRow(
                        'About Nova Beauty',
                        icon: Icons.spa_outlined,
                        iconBg: AppColors.surfaceMuted,
                        iconColor: AppColors.navy,
                        onTap: () => _openInApp(
                          context,
                          'About Nova Beauty',
                          AppConstants.aboutUrl,
                        ),
                      ),
                      _MenuRow(
                        'Contact Us',
                        icon: Icons.support_agent_outlined,
                        iconBg: AppColors.surfaceMuted,
                        iconColor: AppColors.navy,
                        onTap: () => _openInApp(
                          context,
                          'Contact Us',
                          AppConstants.contactUrl,
                        ),
                      ),
                      _MenuRow(
                        'Privacy Policy',
                        icon: Icons.privacy_tip_outlined,
                        iconBg: AppColors.surfaceMuted,
                        iconColor: AppColors.navy,
                        onTap: () => _openInApp(
                          context,
                          'Privacy Policy',
                          AppConstants.privacyPolicyUrl,
                        ),
                      ),
                      _MenuRow(
                        'Terms & Conditions',
                        icon: Icons.description_outlined,
                        iconBg: AppColors.surfaceMuted,
                        iconColor: AppColors.navy,
                        isLast: true,
                        onTap: () => _openInApp(
                          context,
                          'Terms & Conditions',
                          AppConstants.termsUrl,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      await context.read<AuthCubit>().logout();
                      if (context.mounted) {
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          AppRoutes.login,
                          (_) => false,
                        );
                      }
                    },
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.dangerTint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.danger.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.logout_rounded,
                            size: 17,
                            color: AppColors.danger,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Log Out',
                            style: AppTextStyles.button.copyWith(
                              color: AppColors.danger,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8, left: 2),
    child: Text(
      text,
      style: AppTextStyles.label.copyWith(
        fontSize: 10.5,
        letterSpacing: 1.0,
        color: AppColors.textMuted,
      ),
    ),
  );
}

class _MenuCard extends StatelessWidget {
  final List<Widget> children;

  const _MenuCard({required this.children});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
      boxShadow: [
        BoxShadow(
          color: AppColors.navy.withValues(alpha: 0.03),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: Column(children: children),
    ),
  );
}

class _MenuRow extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final Color? titleColor;
  final String? trailing;
  final Color? trailingColor;
  final bool isLast;
  final VoidCallback? onTap;

  const _MenuRow(
    this.title, {
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.titleColor,
    this.trailing,
    this.trailingColor,
    this.isLast = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : const Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.bodyStrong.copyWith(
                  color: titleColor ?? AppColors.navy,
                  fontSize: 13,
                ),
              ),
            ),
            if (trailing != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.goldTint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  trailing!,
                  style: AppTextStyles.caption.copyWith(
                    color: trailingColor ?? AppColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
