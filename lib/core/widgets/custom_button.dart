import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

enum CustomButtonVariant { primary, gold, outline, soft, danger, dangerOutline }

enum CustomButtonSize { small, medium, large }

class CustomButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final CustomButtonVariant variant;
  final CustomButtonSize size;
  final IconData? icon;
  final bool isLoading;
  final double? height;

  const CustomButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = CustomButtonVariant.primary,
    this.size = CustomButtonSize.large,
    this.icon,
    this.isLoading = false,
    this.height,
  });

  double get _resolvedHeight =>
      height ??
      switch (size) {
        CustomButtonSize.small => 32,
        CustomButtonSize.medium => 40,
        CustomButtonSize.large => 48,
      };

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, Color? border) = switch (variant) {
      CustomButtonVariant.primary => (AppColors.navy, AppColors.gold, null),
      CustomButtonVariant.gold => (AppColors.gold, AppColors.navy, null),
      CustomButtonVariant.outline => (
        AppColors.surface,
        AppColors.navy,
        AppColors.border,
      ),
      CustomButtonVariant.soft => (
        AppColors.goldTint,
        AppColors.gold,
        AppColors.gold,
      ),
      CustomButtonVariant.danger => (AppColors.danger, Colors.white, null),
      CustomButtonVariant.dangerOutline => (
        AppColors.surface,
        AppColors.danger,
        AppColors.danger.withValues(alpha: 0.45),
      ),
    };
    final effectiveHeight = _resolvedHeight;
    final textStyle = effectiveHeight <= 36
        ? AppTextStyles.buttonSmall
        : effectiveHeight <= 42
            ? AppTextStyles.button.copyWith(fontSize: 13)
            : AppTextStyles.button;
    final iconSize = effectiveHeight <= 36 ? 14.0 : 16.0;
    final enabled = onPressed != null && !isLoading;

    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: SizedBox(
        width: double.infinity,
        height: effectiveHeight,
        child: Material(
          color: bg,
          shape: StadiumBorder(
            side: border == null ? BorderSide.none : BorderSide(color: border),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: enabled ? onPressed : null,
            child: Center(
              child: isLoading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: fg,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: iconSize, color: fg),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: textStyle.copyWith(color: fg),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
