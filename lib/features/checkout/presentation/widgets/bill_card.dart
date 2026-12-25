import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../domain/entities/bill.dart';

class BillCard extends StatelessWidget {
  final Bill bill;

  const BillCard({super.key, required this.bill});

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(label, style: AppTextStyles.caption),
          const Spacer(),
          Text(
            value,
            style: AppTextStyles.bodyStrong.copyWith(
              fontSize: 12,
              color: color,
            ),
          ),
        ],
      ),
    );

    return Container(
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
          const Text('Bill Details', style: AppTextStyles.h3),
          const SizedBox(height: 6),
          row('Service Subtotal', bill.subtotal.rupees),
          row(
            'Coupon Discount',
            '- ${bill.discount.rupees}',
            color: AppColors.success,
          ),
          row('Convenience & Taxes', bill.fee.rupees),
          if (bill.additionalChargesTotal > 0)
            row(
              'Service Extra Charges',
              '+ ${bill.additionalChargesTotal.rupees}',
            ),
          const Divider(height: 20, color: AppColors.border),
          Row(
            children: [
              const Text('Grand Total', style: AppTextStyles.h2),
              const Spacer(),
              Text(
                bill.total.rupees,
                style: AppTextStyles.price.copyWith(fontSize: 17),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
