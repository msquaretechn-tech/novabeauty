import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/dashed_border_box.dart';
import '../../../cart/presentation/bloc/cart_cubit.dart';
import '../../data/repositories/offers_repository_impl.dart';
import '../../domain/entities/offers_content.dart';
import '../../domain/usecases/get_offers.dart';
import '../bloc/offers_cubit.dart';

class OffersPage extends StatelessWidget {
  const OffersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          OffersCubit(const GetOffers(OffersRepositoryImpl()))..load(),
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<OffersCubit, OffersContent?>(
            builder: (context, content) {
              if (content == null) return const AppLoader();
              return RefreshIndicator(
                color: AppColors.gold,
                onRefresh: () => context.read<OffersCubit>().load(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
                  children: [
                    const Text('Offers & Deals', style: AppTextStyles.h1),
                    const SizedBox(height: 4),
                    Text(
                      'Copy a promo code and apply it at checkout.',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (content.banner.title.isNotEmpty) ...[
                      _BannerCard(banner: content.banner),
                      const SizedBox(height: 20),
                    ],
                    if (content.coupons.isNotEmpty) ...[
                      const Text('Active Coupons', style: AppTextStyles.h2),
                      const SizedBox(height: 12),
                      for (final coupon in content.coupons) ...[
                        _CouponCard(coupon: coupon),
                        const SizedBox(height: 12),
                      ],
                      const SizedBox(height: 8),
                    ],
                  if (content.combos.isNotEmpty) ...[
                    const Text('Combo Deals', style: AppTextStyles.h2),
                    const SizedBox(height: 10),
                    for (final combo in content.combos) ...[
                      _ComboCard(deal: combo),
                      const SizedBox(height: 12),
                    ],
                  ],
                    if (content.coupons.isEmpty && content.combos.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            'No active offers or deals right now.',
                            style: AppTextStyles.body,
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

class _BannerCard extends StatelessWidget {
  final OfferBanner banner;

  const _BannerCard({required this.banner});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage("assets/images/offer.png"),
          fit: BoxFit.cover,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }
}

class _CouponCard extends StatelessWidget {
  final Coupon coupon;

  const _CouponCard({required this.coupon});

  static String _capitalizeFirst(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final title = _capitalizeFirst(coupon.title);
    final condition = _capitalizeFirst(coupon.condition);
    return DashedBorderBox(
      color: AppColors.gold,
      radius: 14,
      child: Container(
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            AppColors.gold.withValues(alpha: 0.04),
            AppColors.surface,
          ),
          borderRadius: BorderRadius.circular(13),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_offer_outlined,
                        size: 12,
                        color: AppColors.gold,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        coupon.code,
                        style: AppTextStyles.label.copyWith(
                          color: Colors.white,
                          fontSize: 11,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: 76,
                  child: CustomButton(
                    label: 'Apply',
                    size: CustomButtonSize.small,
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: coupon.code));
                      if (!context.mounted) return;
                      CartCubit? cartCubit;
                      try {
                        cartCubit = context.read<CartCubit>();
                      } catch (_) {}

                      if (cartCubit != null && cartCubit.state.items.isNotEmpty) {
                        await cartCubit.applyCoupon(coupon.code);
                        if (!context.mounted) return;
                        final applied = cartCubit.state;
                        if (applied.discount > 0 && !applied.couponError) {
                          context.showMessage(
                            '${coupon.code} applied to your cart!',
                          );
                        } else {
                          context.showMessage(
                            applied.couponMessage ??
                                '${coupon.code} copied. Paste it at checkout.',
                          );
                        }
                        return;
                      }

                      context.showMessage(
                        '${coupon.code} copied. Paste it at checkout.',
                      );
                    },
                  ),
                ),
              ],
            ),
            if (title.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                title,
                style: AppTextStyles.bodyStrong.copyWith(
                  fontSize: 13.5,
                  color: AppColors.navy,
                ),
              ),
            ],
            if (condition.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                condition,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ComboCard extends StatelessWidget {
  final ComboDeal deal;

  const _ComboCard({required this.deal});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (final (i, image) in deal.images.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: AppImage(
                    image,
                    height: 60,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(deal.title, style: AppTextStyles.h3.copyWith(fontSize: 13)),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(deal.price.rupees, style: AppTextStyles.price),
              const SizedBox(width: 6),
              Text(
                deal.mrp.rupees,
                style: AppTextStyles.caption.copyWith(
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.successTint,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'SAVE ${deal.savings.rupees}',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
