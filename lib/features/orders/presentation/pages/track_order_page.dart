import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/invoice_sheet.dart';
import '../../data/repositories/orders_repository_impl.dart';
import '../../domain/entities/order_tracking.dart';
import '../../domain/usecases/get_order_tracking.dart';
import '../bloc/track_order_cubit.dart';

class TrackOrderPage extends StatelessWidget {
  final TrackOrderArgs args;

  const TrackOrderPage({super.key, required this.args});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          TrackOrderCubit(const GetOrderTracking(OrdersRepositoryImpl()))
            ..load(args.orderCode, args.productName),
      child: const _TrackOrderView(),
    );
  }
}

class _TrackOrderView extends StatelessWidget {
  const _TrackOrderView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Track Order'),
      body: BlocBuilder<TrackOrderCubit, OrderTracking?>(
        builder: (context, t) {
          if (t == null) return const AppLoader();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              _Box(
                child: Row(
                  children: [
                    AppImage(
                      t.image,
                      width: 40,
                      height: 40,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ORDER #${t.orderCode}',
                            style: AppTextStyles.label,
                          ),
                          Text(t.productName, style: AppTextStyles.bodyStrong),
                          Text(
                            'Placed on ${t.placedAt.dayMonthYear}',
                            style: AppTextStyles.caption.copyWith(fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Estimated Delivery',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 2),
                    Text(t.estimatedDelivery.fullDate, style: AppTextStyles.h2),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < t.steps.length; i++)
                _StepRow(step: t.steps[i], isLast: i == t.steps.length - 1),
              const SizedBox(height: 12),
              _Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SHIPPING ADDRESS',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(t.recipient, style: AppTextStyles.bodyStrong),
                    Text(t.address, style: AppTextStyles.caption),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: BlocBuilder<TrackOrderCubit, OrderTracking?>(
            builder: (context, tracking) {
              return Row(
                children: [
                  Expanded(
                    child: CustomButton(
                      label: 'View Invoice',
                      variant: CustomButtonVariant.outline,
                      icon: Icons.receipt_long_outlined,
                      onPressed: tracking == null
                          ? null
                          : () => showInvoiceSheet(
                              context,
                              referenceId: tracking.orderCode,
                              loadInvoice: () => const OrdersRepositoryImpl()
                                  .getOrderInvoice(tracking.orderCode),
                            ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: CustomButton(
                      label: 'Need Help?',
                      icon: Icons.headset_mic_outlined,
                      onPressed: () => context.showMessage(
                        'Support chat is not available yet',
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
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
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );
}

class _StepRow extends StatelessWidget {
  final TrackingStep step;
  final bool isLast;

  const _StepRow({required this.step, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final done = step.status == TrackingStepStatus.done;
    final current = step.status == TrackingStepStatus.current;
    final color = done
        ? AppColors.navy
        : current
        ? AppColors.gold
        : AppColors.border;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done || current ? color : AppColors.surface,
                  border: Border.all(color: color, width: 1.5),
                ),
                child: done
                    ? const Icon(Icons.check, size: 10, color: Colors.white)
                    : null,
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: done ? AppColors.navy : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: AppTextStyles.bodyStrong.copyWith(
                      fontSize: 12,
                      color: step.status == TrackingStepStatus.pending
                          ? AppColors.textMuted
                          : AppColors.navy,
                    ),
                  ),
                  Text(
                    step.timestamp?.timelineStamp ?? 'Pending',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 10,
                      color: current ? AppColors.gold : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
