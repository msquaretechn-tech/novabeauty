import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../extensions/context_extensions.dart';
import '../extensions/num_extensions.dart';
import '../models/invoice_data.dart';

/// Opens a bottom sheet displaying an itemized Bill & Invoice loaded
/// from `/api/v1/appointments/{id}/invoice` or `/api/v1/orders/{id}/invoice`.
Future<void> showInvoiceSheet(
  BuildContext context, {
  required Future<InvoiceData?> Function() loadInvoice,
  required String referenceId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _InvoiceSheet(
      loadInvoice: loadInvoice,
      referenceId: referenceId,
    ),
  );
}

class _InvoiceSheet extends StatefulWidget {
  final Future<InvoiceData?> Function() loadInvoice;
  final String referenceId;

  const _InvoiceSheet({
    required this.loadInvoice,
    required this.referenceId,
  });

  @override
  State<_InvoiceSheet> createState() => _InvoiceSheetState();
}

class _InvoiceSheetState extends State<_InvoiceSheet> {
  late final Future<InvoiceData?> _future = widget.loadInvoice();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: FutureBuilder<InvoiceData?>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 220,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.navy),
                  ),
                );
              }
              final invoice = snapshot.data;
              if (invoice == null) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _sheetHandle(),
                    const SizedBox(height: 16),
                    const Icon(
                      Icons.receipt_long_outlined,
                      size: 40,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Invoice not available',
                      style: AppTextStyles.h3.copyWith(color: AppColors.navy),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Could not load invoice for ${widget.referenceId}.',
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                  ],
                );
              }

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _sheetHandle(),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.navy.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.receipt_long_outlined,
                            color: AppColors.navy,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                invoice.invoiceNumber.isNotEmpty
                                    ? invoice.invoiceNumber
                                    : 'Invoice #${widget.referenceId}',
                                style: AppTextStyles.h3.copyWith(fontSize: 15),
                              ),
                              if (invoice.invoiceDate.isNotEmpty)
                                Text(
                                  invoice.invoiceDate,
                                  style: AppTextStyles.caption,
                                ),
                            ],
                          ),
                        ),
                        if (invoice.invoiceNumber.isNotEmpty)
                          IconButton(
                            tooltip: 'Copy invoice number',
                            icon: const Icon(
                              Icons.copy_rounded,
                              size: 18,
                              color: AppColors.navy,
                            ),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: invoice.invoiceNumber),
                              );
                              context.showMessage('Invoice number copied');
                            },
                          ),
                      ],
                    ),
                    if (invoice.billTo != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'BILL TO',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10,
                                letterSpacing: 0.6,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              invoice.billTo!.name,
                              style: AppTextStyles.bodyStrong,
                            ),
                            if (invoice.billTo!.phone != null &&
                                invoice.billTo!.phone!.isNotEmpty)
                              Text(
                                invoice.billTo!.phone!,
                                style: AppTextStyles.caption,
                              ),
                            if (invoice.billTo!.address != null &&
                                invoice.billTo!.address!.isNotEmpty)
                              Text(
                                invoice.billTo!.address!,
                                style: AppTextStyles.caption,
                              ),
                          ],
                        ),
                      ),
                    ],
                    if (invoice.items.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Items',
                        style: AppTextStyles.h3.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < invoice.items.length; i++) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            invoice.items[i].name,
                                            style: AppTextStyles.bodyStrong
                                                .copyWith(fontSize: 12.5),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Qty ${invoice.items[i].quantity} × ${invoice.items[i].price.rupees}',
                                            style: AppTextStyles.caption
                                                .copyWith(fontSize: 11),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      invoice.items[i].total.rupees,
                                      style: AppTextStyles.bodyStrong
                                          .copyWith(fontSize: 12.5),
                                    ),
                                  ],
                                ),
                              ),
                              if (i < invoice.items.length - 1)
                                const Divider(
                                  height: 1,
                                  color: AppColors.border,
                                ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          _summaryRow('Payment Method', invoice.paymentMethod),
                          _summaryRow(
                            'Subtotal',
                            invoice.summary.subtotal.rupees,
                          ),
                          if (invoice.summary.discount > 0)
                            _summaryRow(
                              invoice.summary.couponCode != null &&
                                      invoice.summary.couponCode!.isNotEmpty
                                  ? 'Discount (${invoice.summary.couponCode})'
                                  : 'Discount',
                              '-${invoice.summary.discount.rupees}',
                            ),
                          if (invoice.summary.gstAmount > 0)
                            _summaryRow(
                              'Taxes & GST',
                              invoice.summary.gstAmount.rupees,
                            ),
                          if (invoice.summary.deliveryFee > 0)
                            _summaryRow(
                              'Delivery Fee',
                              invoice.summary.deliveryFee.rupees,
                            ),
                          if (invoice.summary.walletUsed > 0)
                            _summaryRow(
                              'Wallet Used',
                              '-${invoice.summary.walletUsed.rupees}',
                            ),
                          const Divider(height: 16, color: AppColors.border),
                          Row(
                            children: [
                              Text(
                                'Total Paid',
                                style: AppTextStyles.bodyStrong.copyWith(
                                  fontSize: 13,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                invoice.summary.total.rupees,
                                style: AppTextStyles.price,
                              ),
                            ],
                          ),
                        ],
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

  Widget _sheetHandle() => Center(
    child: Container(
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );

  Widget _summaryRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Text(label, style: AppTextStyles.caption),
        const Spacer(),
        Text(value, style: AppTextStyles.bodyStrong.copyWith(fontSize: 11.5)),
      ],
    ),
  );
}
