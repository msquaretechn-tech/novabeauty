import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../cart/presentation/widgets/quantity_stepper.dart';
import '../../domain/entities/service_item.dart';

class ServiceListCard extends StatelessWidget {
  final ServiceItem service;
  final VoidCallback onTap;
  final VoidCallback? onAdd;
  final int cartQuantity;
  final ValueChanged<int>? onQuantityChanged;

  const ServiceListCard({
    super.key,
    required this.service,
    required this.onTap,
    this.onAdd,
    this.cartQuantity = 0,
    this.onQuantityChanged,
  });

  static String _formatDescription(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return text;
    if (text == text.toUpperCase() && RegExp(r'[A-Z]').hasMatch(text)) {
      final lower = text.toLowerCase();
      return lower[0].toUpperCase() + lower.substring(1);
    }
    return text;
  }

  @override
  Widget build(BuildContext context) {
    final description = _formatDescription(service.description);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppImage(
                  service.image,
                  width: 68,
                  height: 68,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.goldTint,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star,
                                  size: 11,
                                  color: AppColors.star,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${service.rating}',
                                  style: AppTextStyles.bodyStrong.copyWith(
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '(${service.reviewCount} reviews)',
                            style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        service.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.h3.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${service.durationMinutes} mins · ${service.kit}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 11.5,
                  height: 1.35,
                  color: AppColors.textBody,
                ),
              ),
            ],
            const Divider(height: 20, color: AppColors.border),
            Row(
              children: [
                Text(
                  service.price.rupees,
                  style: AppTextStyles.price.copyWith(fontSize: 15),
                ),
                const Spacer(),
                if (cartQuantity > 0 && onQuantityChanged != null)
                  QuantityStepper(
                    quantity: cartQuantity,
                    onChanged: onQuantityChanged!,
                  )
                else
                  SizedBox(
                    width: 76,
                    child: CustomButton(
                      label: 'Add',
                      size: CustomButtonSize.small,
                      onPressed: onAdd ?? onTap,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
