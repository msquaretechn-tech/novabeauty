import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/status_chip.dart';

/// Shared layout for service bookings and product orders.
class BookingCardShell extends StatelessWidget {
  final String? image;
  final String title;
  final String subtitle;
  final Widget? subtitleLeading;
  final String statusLabel;
  final Color statusBackground;
  final Color statusForeground;
  final String footnote;
  final String? otpBadge;
  final double price;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final CustomButtonVariant secondaryVariant;
  final IconData? secondaryIcon;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final CustomButtonVariant primaryVariant;
  final IconData? primaryIcon;

  final VoidCallback? onTap;

  const BookingCardShell({
    super.key,
    this.onTap,
    required this.image,
    required this.title,
    required this.subtitle,
    this.subtitleLeading,
    required this.statusLabel,
    required this.statusBackground,
    required this.statusForeground,
    required this.footnote,
    this.otpBadge,
    required this.price,
    this.secondaryLabel,
    this.onSecondary,
    this.secondaryVariant = CustomButtonVariant.outline,
    this.secondaryIcon,
    this.primaryLabel,
    this.onPrimary,
    this.primaryVariant = CustomButtonVariant.primary,
    this.primaryIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppImage(
                      image,
                      width: 48,
                      height: 48,
                      borderRadius: BorderRadius.circular(12),
                      placeholderIcon: Icons.spa_outlined,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.h3.copyWith(
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              StatusChip(
                                label: statusLabel,
                                background: statusBackground,
                                foreground: statusForeground,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (subtitleLeading != null) ...[
                                subtitleLeading!,
                                const SizedBox(width: 4),
                              ],
                              Expanded(
                                child: Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 22, color: AppColors.border),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: AppColors.gold,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            footnote,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.navy,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (otpBadge != null && otpBadge!.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.goldTint,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'OTP: $otpBadge',
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.navy,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      price.rupees,
                      style: AppTextStyles.price.copyWith(fontSize: 13.5),
                    ),
                  ],
                ),
                if (secondaryLabel != null || primaryLabel != null) ...[
                  const SizedBox(height: 12),
                  if (secondaryLabel == null && primaryLabel != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        width: primaryIcon != null ? 124 : 112,
                        child: CustomButton(
                          label: primaryLabel!,
                          variant: primaryVariant,
                          size: CustomButtonSize.small,
                          height: 30,
                          icon: primaryIcon,
                          onPressed: onPrimary,
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        if (secondaryLabel != null)
                          Expanded(
                            child: CustomButton(
                              label: secondaryLabel!,
                              variant: secondaryVariant,
                              size: CustomButtonSize.small,
                              height: 30,
                              icon: secondaryIcon,
                              onPressed: onSecondary,
                            ),
                          ),
                        if (secondaryLabel != null && primaryLabel != null)
                          const SizedBox(width: 10),
                        if (primaryLabel != null)
                          Expanded(
                            child: CustomButton(
                              label: primaryLabel!,
                              variant: primaryVariant,
                              size: CustomButtonSize.small,
                              height: 30,
                              icon: primaryIcon,
                              onPressed: onPrimary,
                            ),
                          ),
                      ],
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
