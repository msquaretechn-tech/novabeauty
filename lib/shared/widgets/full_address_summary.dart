import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

/// Card decoration for a saved address item, highlighted in subtle green when selected.
BoxDecoration fullAddressCardDecoration({required bool isSelected}) =>
    BoxDecoration(
      color: isSelected
          ? Color.alphaBlend(
              AppColors.success.withValues(alpha: 0.05),
              AppColors.surface,
            )
          : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: isSelected
            ? AppColors.success.withValues(alpha: 0.35)
            : AppColors.border,
      ),
    );

/// Displays a check indicator beside a single-line truncated headline and the full address below.
class FullAddressSummary extends StatelessWidget {
  final String fullAddress;
  final bool isSelected;
  final String fallbackTitle;

  const FullAddressSummary({
    super.key,
    required this.fullAddress,
    required this.isSelected,
    required this.fallbackTitle,
  });

  @override
  Widget build(BuildContext context) {
    final displayText = fullAddress.isNotEmpty ? fullAddress : fallbackTitle;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isSelected)
          const Icon(
            Icons.check_circle,
            color: AppColors.success,
            size: 22,
          )
        else
          Container(
            width: 20,
            height: 20,
            margin: const EdgeInsets.only(top: 1, left: 1, right: 1),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.border,
                width: 1.5,
              ),
            ),
          ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyStrong.copyWith(
                  fontSize: 13.5,
                  color: AppColors.navy,
                ),
              ),
              if (fullAddress.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  fullAddress,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
