import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../cart/presentation/bloc/cart_cubit.dart';
import '../../../cart/presentation/widgets/cart_icon_button.dart';
import '../../../cart/presentation/widgets/quantity_stepper.dart';
import '../../../checkout/domain/entities/booking_draft.dart';
import '../../domain/entities/service_item.dart';

class ServiceDetailPage extends StatelessWidget {
  final ServiceItem service;

  const ServiceDetailPage({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Builder(
        builder: (context) {
          final cartCubit = CartCubit.maybeOf(context);
          return Scaffold(
            appBar: AppTopBar(
              title: 'Service Detail',
              actions: cartCubit != null
                  ? const [CartIconButton(initialTab: servicesTab)]
                  : null,
            ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Container(
                      height: 220,
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: AppImage(
                        service.heroImage ?? service.image,
                        height: 220,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            service.name,
                            style: AppTextStyles.h1.copyWith(fontSize: 22),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.star_border,
                                size: 14,
                                color: AppColors.star,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${service.rating}',
                                style: AppTextStyles.bodyStrong,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '(${service.reviewCount} reviews)',
                                style: AppTextStyles.caption,
                              ),
                              const SizedBox(width: 14),
                              const Icon(
                                Icons.access_time,
                                size: 14,
                                color: AppColors.gold,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${service.durationMinutes} mins',
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                service.price.rupees,
                                style: AppTextStyles.price.copyWith(
                                  fontSize: 22,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 3),
                                child: Text(
                                  'Inc. of all taxes',
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const TabBar(
                      labelColor: AppColors.navy,
                      unselectedLabelColor: AppColors.textMuted,
                      indicatorColor: AppColors.gold,
                      dividerColor: AppColors.border,
                      labelStyle: AppTextStyles.bodyStrong,
                      tabs: [
                        Tab(text: 'Description'),
                        Tab(text: 'Ingredients'),
                        Tab(text: 'Reviews'),
                      ],
                    ),
                    AnimatedBuilder(
                      animation: DefaultTabController.of(context),
                      builder: (context, _) {
                        final index = DefaultTabController.of(context).index;
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: switch (index) {
                            0 => _DescriptionTab(service: service),
                            1 => _IngredientsTab(service: service),
                            _ => _ReviewsTab(service: service),
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: cartCubit == null
                      ? _buildBookNowButton(context)
                      : BlocBuilder<CartCubit, CartState>(
                          bloc: cartCubit,
                          builder: (context, cartState) {
                            final line = cartState.serviceItemFor(service.id);
                            return Row(
                              children: [
                                Expanded(
                                  child: line == null
                                      ? CustomButton(
                                          label: 'Add to Cart',
                                          variant: CustomButtonVariant.soft,
                                          onPressed: () =>
                                              cartCubit.addService(service),
                                        )
                                      : Container(
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: AppColors.surface,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: AppColors.border,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: QuantityStepper(
                                            quantity: line.quantity,
                                            onChanged: (q) =>
                                                cartCubit.setQuantity(line, q),
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: _buildBookNowButton(context)),
                              ],
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        );
        },
      ),
    );
  }

  Widget _buildBookNowButton(BuildContext context) {
    return CustomButton(
      label: 'Book Now',
      variant: CustomButtonVariant.gold,
      onPressed: () => Navigator.pushNamed(
        context,
        AppRoutes.reschedule,
        arguments: RescheduleArgs(
          title: 'Select Date & Time',
          draft: BookingDraft(
            serviceId: service.id,
            serviceName: service.name,
            image: service.image,
            durationMinutes: service.durationMinutes,
            price: service.price,
            beauticianName: service.beauticianName,
            beauticianRole: service.beauticianRole,
            beauticianRating: service.rating,
            address: '',
          ),
        ),
      ),
    );
  }
}

class _DescriptionTab extends StatelessWidget {
  final ServiceItem service;

  const _DescriptionTab({required this.service});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(service.details, style: AppTextStyles.body),
        const SizedBox(height: 16),
        _Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("What's Included", style: AppTextStyles.h2),
              const SizedBox(height: 10),
              for (final item in service.included)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        size: 15,
                        color: AppColors.gold,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item,
                          style: AppTextStyles.body.copyWith(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Box(
          child: Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.goldTint,
                child: Icon(Icons.person, color: AppColors.gold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.beauticianName,
                      style: AppTextStyles.bodyStrong,
                    ),
                    Text(
                      'Certified ${service.beauticianRole} (5+ yrs)',
                      style: AppTextStyles.caption.copyWith(fontSize: 10),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.star, size: 11, color: AppColors.star),
                        const SizedBox(width: 3),
                        Text(
                          '${service.rating}',
                          style: AppTextStyles.bodyStrong.copyWith(
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IngredientsTab extends StatelessWidget {
  final ServiceItem service;

  const _IngredientsTab({required this.service});

  @override
  Widget build(BuildContext context) {
    return _Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Key Ingredients', style: AppTextStyles.h2),
          const SizedBox(height: 10),
          for (final item in service.ingredients)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.eco_outlined,
                    size: 15,
                    color: AppColors.gold,
                  ),
                  const SizedBox(width: 8),
                  Text(item, style: AppTextStyles.body.copyWith(fontSize: 12)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ReviewsTab extends StatelessWidget {
  final ServiceItem service;

  const _ReviewsTab({required this.service});

  @override
  Widget build(BuildContext context) {
    return _Box(
      child: Row(
        children: [
          const Icon(Icons.star, size: 16, color: AppColors.star),
          const SizedBox(width: 6),
          Text(
            '${service.rating} (${service.reviewCount} ratings)',
            style: AppTextStyles.bodyStrong,
          ),
          const Spacer(),
          Text(
            'No written reviews yet',
            style: AppTextStyles.body.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  final Widget child;

  const _Box({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );
}
