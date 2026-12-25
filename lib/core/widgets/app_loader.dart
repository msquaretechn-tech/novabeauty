import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_shimmer.dart';

/// Luxury shimmer loader replacing raw spinners throughout the app.
class AppLoader extends StatelessWidget {
  final int itemCount;

  const AppLoader({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const ShimmerBox(width: 70, height: 70, borderRadius: 10),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    ShimmerBox(width: 140, height: 14, borderRadius: 4),
                    SizedBox(height: 8),
                    ShimmerBox(width: 90, height: 12, borderRadius: 4),
                    SizedBox(height: 12),
                    ShimmerBox(width: 60, height: 14, borderRadius: 4),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
