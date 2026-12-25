import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../domain/entities/home_content.dart';

/// Horizontal carousel section for curated service collections on HomePage.
class FeaturedServiceSectionWidget extends StatelessWidget {
  final HomeServiceSection section;
  final VoidCallback onSeeAll;
  final ValueChanged<FeaturedServiceItem> onTapItem;
  final ValueChanged<FeaturedServiceItem> onAddItem;

  const FeaturedServiceSectionWidget({
    super.key,
    required this.section,
    required this.onSeeAll,
    required this.onTapItem,
    required this.onAddItem,
  });

  @override
  Widget build(BuildContext context) {
    if (section.items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                section.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.h2.copyWith(fontSize: 18),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onSeeAll,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  Icons.chevron_right,
                  size: 22,
                  color: AppColors.navy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 238,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: section.items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, index) {
              final item = section.items[index];
              return _FeaturedServiceCard(
                item: item,
                onTap: () => onTapItem(item),
                onAdd: () => onAddItem(item),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FeaturedServiceCard extends StatelessWidget {
  final FeaturedServiceItem item;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  const _FeaturedServiceCard({
    required this.item,
    required this.onTap,
    required this.onAdd,
  });

  static String _formatDuration(int minutes) {
    if (minutes < 60) return '$minutes mins';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (mins == 0) return '$hours hr';
    return '$hours hr $mins mins';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 282,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AppImage(
                  item.image,
                  width: 282,
                  height: 152,
                  borderRadius: BorderRadius.circular(14),
                ),
                if (item.badge != null && item.badge!.trim().isNotEmpty)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.navy.withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item.badge!,
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyStrong.copyWith(
                fontSize: 14,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.price.rupees,
                          style: AppTextStyles.bodyStrong.copyWith(
                            fontSize: 13.5,
                            color: AppColors.navy,
                          ),
                        ),
                        if (item.originalPrice != null &&
                            item.originalPrice! > item.price) ...[
                          const SizedBox(width: 5),
                          Text(
                            item.originalPrice!.rupees,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            '|',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.border,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.access_time,
                          size: 13,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          _formatDuration(item.durationMinutes),
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 11.5,
                            color: AppColors.textBody,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onAdd,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4, top: 4, bottom: 4),
                    child: OutlinedButton(
                      onPressed: onAdd,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navy,
                        side: const BorderSide(color: AppColors.gold, width: 1.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 34),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'ADD',
                        style: AppTextStyles.buttonSmall.copyWith(
                          color: AppColors.navy,
                          fontSize: 12,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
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
