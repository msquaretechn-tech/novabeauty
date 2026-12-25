import 'package:flutter/material.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../domain/entities/order_confirmation.dart';
import '../widgets/confirmation_header.dart';

class OrderPlacedPage extends StatelessWidget {
  final OrderConfirmation confirmation;

  const OrderPlacedPage({super.key, required this.confirmation});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 36, 16, 16),
          child: Column(
            children: [
              ConfirmationHeader(
                title: 'Order Placed!',
                subtitle: 'Order ID: #${confirmation.orderId}',
              ),
              const SizedBox(height: 22),
              Expanded(
                child: SingleChildScrollView(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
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
                            const Icon(
                              Icons.local_shipping_outlined,
                              size: 14,
                              color: AppColors.gold,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Estimated delivery on ',
                              style: AppTextStyles.caption,
                            ),
                            Text(
                              confirmation.estimatedDelivery.monthDayYear,
                              style: AppTextStyles.bodyStrong.copyWith(
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 22, color: AppColors.border),
                        const Text('Items Ordered', style: AppTextStyles.h3),
                        const SizedBox(height: 8),
                        for (final item in confirmation.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.product.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ),
                                Text(
                                  'x${item.quantity}',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                        const Divider(height: 22, color: AppColors.border),
                        Text(
                          'DELIVERY ADDRESS',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 10,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          confirmation.address,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.navy,
                          ),
                        ),
                        const Divider(height: 22, color: AppColors.border),
                        Row(
                          children: [
                            const Text(
                              'Total Amount',
                              style: AppTextStyles.bodyStrong,
                            ),
                            const Spacer(),
                            Text(
                              confirmation.total.rupees,
                              style: AppTextStyles.price,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              CustomButton(
                label: 'Track Order',
                variant: CustomButtonVariant.gold,
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.trackOrder,
                  arguments: TrackOrderArgs(
                    orderCode: confirmation.orderId,
                    productName: confirmation.items.isEmpty
                        ? 'Your order'
                        : confirmation.items.first.product.name,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              CustomButton(
                label: 'Continue Shopping',
                variant: CustomButtonVariant.outline,
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.shell,
                  (_) => false,
                  arguments: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
