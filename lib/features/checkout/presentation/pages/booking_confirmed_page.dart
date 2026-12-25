import 'package:flutter/material.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../domain/entities/booking_confirmation.dart';
import '../widgets/confirmation_header.dart';

class BookingConfirmedPage extends StatelessWidget {
  final BookingConfirmation confirmation;

  const BookingConfirmedPage({super.key, required this.confirmation});

  void _openShell(BuildContext context, int tab) =>
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.shell,
        (_) => false,
        arguments: tab,
      );

  @override
  Widget build(BuildContext context) {
    final draft = confirmation.quote.draft;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.caption),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.bodyStrong.copyWith(fontSize: 11),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 36, 16, 16),
          child: Column(
            children: [
              ConfirmationHeader(
                title: 'Booking Confirmed!',
                subtitle: 'Booking ID: #${confirmation.bookingId}',
              ),
              const SizedBox(height: 22),
              Container(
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
                    const Text('Appointment Details', style: AppTextStyles.h3),
                    const SizedBox(height: 6),
                    row('Service', draft.serviceName),
                    row('Date & Time', draft.dateTime?.fullDateTime ?? '-'),
                    row('Beautician', draft.beauticianName),
                    row('Address', draft.address),
                    if (draft.specialInstructions != null &&
                        draft.specialInstructions!.trim().isNotEmpty)
                      row(
                        'Special Instructions',
                        draft.specialInstructions!.trim(),
                      ),
                    if (confirmation.otp != null &&
                        confirmation.otp!.isNotEmpty)
                      row('Verification OTP', confirmation.otp!),
                    const Divider(height: 20, color: AppColors.border),
                    Row(
                      children: [
                        const Text(
                          'Amount Paid',
                          style: AppTextStyles.bodyStrong,
                        ),
                        const Spacer(),
                        Text(
                          confirmation.quote.bill.total.rupees,
                          style: AppTextStyles.price,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(),
              CustomButton(
                label: 'View My Bookings',
                onPressed: () => _openShell(context, 2),
              ),
              const SizedBox(height: 10),
              CustomButton(
                label: 'Back to Home',
                variant: CustomButtonVariant.outline,
                onPressed: () => _openShell(context, 0),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
