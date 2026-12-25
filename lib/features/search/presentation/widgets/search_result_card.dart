import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../domain/entities/search_result.dart';

class SearchResultCard extends StatelessWidget {
  final SearchResult result;
  final VoidCallback onTap;
  final VoidCallback onAction;

  const SearchResultCard({
    super.key,
    required this.result,
    required this.onTap,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final isProduct = result.type == SearchResultType.product;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            AppImage(
              result.image,
              width: 46,
              height: 46,
              borderRadius: BorderRadius.circular(8),
              placeholderIcon: isProduct
                  ? Icons.shopping_bag_outlined
                  : Icons.spa_outlined,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (result.rating != null)
                    Row(
                      children: [
                        const Icon(Icons.star, size: 10, color: AppColors.star),
                        const SizedBox(width: 3),
                        Text(
                          '${result.rating} (${result.reviewCount})',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 10,
                            color: AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                  Text(
                    result.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyStrong.copyWith(
                      fontSize: 12,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        result.subtitle,
                        style: AppTextStyles.caption.copyWith(fontSize: 10),
                      ),
                      const Spacer(),
                      Text(
                        result.price.rupees,
                        style: AppTextStyles.price.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 64,
              child: CustomButton(
                label: isProduct ? 'Add' : 'Book',
                variant: isProduct
                    ? CustomButtonVariant.outline
                    : CustomButtonVariant.primary,
                size: CustomButtonSize.small,
                onPressed: onAction,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
