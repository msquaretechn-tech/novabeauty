import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_shimmer.dart';

/// Luxury shimmer placeholder matching the Nova Beauty home screen layout.
class HomeShimmer extends StatelessWidget {
  const HomeShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Navy Curved Header + Search + Hero Banner
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.navyDeep,
                    AppColors.navy,
                    AppColors.navyGlow,
                  ],
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 18),
              child: Column(
                children: [
                  AppShimmer(
                    baseColor: const Color(0xFF1A3154),
                    highlightColor: const Color(0xFF284673),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: const [
                                      ShimmerCircle(
                                        size: 16,
                                        color: Color(0xFF243D63),
                                      ),
                                      SizedBox(width: 6),
                                      ShimmerBox(
                                        width: 155,
                                        height: 14,
                                        borderRadius: 4,
                                        color: Color(0xFF243D63),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  const Padding(
                                    padding: EdgeInsets.only(left: 22),
                                    child: ShimmerBox(
                                      width: 190,
                                      height: 11,
                                      borderRadius: 4,
                                      color: Color(0xFF1F365A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const ShimmerBox(
                              width: 62,
                              height: 30,
                              borderRadius: 20,
                              color: Color(0xFF243D63),
                            ),
                            const SizedBox(width: 8),
                            const ShimmerCircle(
                              size: 38,
                              color: Color(0xFF243D63),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ],
                    ),
                  ),

                  // Search Bar Skeleton
                  Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: AppShimmer(
                      child: Row(
                        children: const [
                          ShimmerCircle(size: 18),
                          SizedBox(width: 10),
                          ShimmerBox(width: 185, height: 13, borderRadius: 4),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Hero Banner Skeleton
                  const AppShimmer(
                    baseColor: Color(0xFF1D3558),
                    highlightColor: Color(0xFF2C4B78),
                    child: ShimmerBox(
                      width: double.infinity,
                      height: 162,
                      borderRadius: 16,
                      color: Color(0xFF243D63),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppShimmer(
                    baseColor: const Color(0xFF243D63),
                    highlightColor: const Color(0xFF395B8D),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        ShimmerBox(
                          width: 18,
                          height: 5,
                          borderRadius: 3,
                          color: Color(0xFF395B8D),
                        ),
                        SizedBox(width: 6),
                        ShimmerBox(
                          width: 6,
                          height: 5,
                          borderRadius: 3,
                          color: Color(0xFF2A456D),
                        ),
                        SizedBox(width: 6),
                        ShimmerBox(
                          width: 6,
                          height: 5,
                          borderRadius: 3,
                          color: Color(0xFF2A456D),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Body Skeleton
            AppShimmer(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 84),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Services Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        ShimmerBox(width: 85, height: 18, borderRadius: 4),
                        ShimmerBox(width: 50, height: 14, borderRadius: 4),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 3x2 Services Category Grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: 6,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.78,
                          ),
                      itemBuilder: (_, _) => Column(
                        children: const [
                          Expanded(
                            child: ShimmerBox(
                              width: double.infinity,
                              height: double.infinity,
                              borderRadius: 10,
                            ),
                          ),
                          SizedBox(height: 6),
                          ShimmerBox(width: 62, height: 11, borderRadius: 4),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Featured Services Horizontal Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        ShimmerBox(width: 140, height: 18, borderRadius: 4),
                        ShimmerBox(width: 50, height: 14, borderRadius: 4),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 196,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 3,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, _) => Container(
                          width: 152,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const ShimmerBox(
                                width: double.infinity,
                                height: 104,
                                borderRadius: 10,
                              ),
                              const SizedBox(height: 10),
                              const ShimmerBox(
                                width: 110,
                                height: 13,
                                borderRadius: 4,
                              ),
                              const SizedBox(height: 6),
                              const ShimmerBox(
                                width: 70,
                                height: 11,
                                borderRadius: 4,
                              ),
                              const Spacer(),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: const [
                                  ShimmerBox(
                                    width: 46,
                                    height: 14,
                                    borderRadius: 4,
                                  ),
                                  ShimmerBox(
                                    width: 52,
                                    height: 26,
                                    borderRadius: 8,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Nearby Services Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        ShimmerBox(width: 130, height: 18, borderRadius: 4),
                        ShimmerBox(width: 50, height: 14, borderRadius: 4),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Nearby Service Cards
                    for (int i = 0; i < 2; i++) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const ShimmerBox(
                              width: 80,
                              height: 80,
                              borderRadius: 10,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const ShimmerBox(
                                    width: 72,
                                    height: 16,
                                    borderRadius: 6,
                                  ),
                                  const SizedBox(height: 8),
                                  const ShimmerBox(
                                    width: 160,
                                    height: 14,
                                    borderRadius: 4,
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: const [
                                      ShimmerBox(
                                        width: 68,
                                        height: 12,
                                        borderRadius: 4,
                                      ),
                                      ShimmerBox(
                                        width: 54,
                                        height: 14,
                                        borderRadius: 4,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
