import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class ConfirmationHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const ConfirmationHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.successTint,
          ),
          child: const Icon(
            Icons.check_circle_outline,
            size: 30,
            color: AppColors.success,
          ),
        ),
        const SizedBox(height: 14),
        Text(title, style: AppTextStyles.h1),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: AppTextStyles.caption.copyWith(color: AppColors.gold),
        ),
      ],
    );
  }
}
