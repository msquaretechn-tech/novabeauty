import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../cart/presentation/bloc/cart_cubit.dart';
import '../../data/repositories/checkout_repository_impl.dart';
import '../../data/services/razorpay_service.dart';
import '../../domain/entities/booking_quote.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/repositories/checkout_repository.dart';
import '../../domain/usecases/confirm_booking.dart';
import '../bloc/payment_cubit.dart';

class PaymentPage extends StatelessWidget {
  final BookingQuote quote;
  final CheckoutRepository? repository;
  final OnlinePaymentGateway? paymentGateway;

  const PaymentPage({
    super.key,
    required this.quote,
    this.repository,
    this.paymentGateway,
  });

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? const CheckoutRepositoryImpl();
    return BlocProvider(
      create: (_) => PaymentCubit(ConfirmBooking(repo), quote),
      child: _PaymentView(quote: quote, paymentGateway: paymentGateway),
    );
  }
}

class _PaymentView extends StatefulWidget {
  final BookingQuote quote;
  final OnlinePaymentGateway? paymentGateway;

  const _PaymentView({required this.quote, this.paymentGateway});

  @override
  State<_PaymentView> createState() => _PaymentViewState();
}

class _PaymentViewState extends State<_PaymentView> {
  final _cardNumber = TextEditingController();
  final _cardExpiry = TextEditingController();
  final _cardCvv = TextEditingController();
  OnlinePaymentGateway? _ownedGateway;

  @override
  void dispose() {
    _cardNumber.dispose();
    _cardExpiry.dispose();
    _cardCvv.dispose();
    _ownedGateway?.dispose();
    super.dispose();
  }

  String? _validateCard() {
    final digits = _cardNumber.text.replaceAll(RegExp(r'\s+'), '');
    if (digits.length < 16) {
      return 'Please enter a valid 16-digit card number';
    }
    final expiry = _cardExpiry.text.trim();
    final match = RegExp(r'^(0[1-9]|1[0-2])/(\d{2})$').firstMatch(expiry);
    if (match == null) {
      return 'Please enter expiry in MM/YY format';
    }
    final month = int.parse(match.group(1)!);
    final year = 2000 + int.parse(match.group(2)!);
    final now = DateTime.now();
    if (year < now.year || (year == now.year && month < now.month)) {
      return 'Card expiry date is in the past';
    }
    final cvv = _cardCvv.text.trim();
    if (cvv.length < 3 || cvv.length > 4) {
      return 'Please enter a valid 3 or 4 digit CVV';
    }
    return null;
  }

  void _handlePay(PaymentCubit cubit, PaymentMethod method) {
    if (method == PaymentMethod.card) {
      final err = _validateCard();
      if (err != null) {
        context.showMessage(err);
        return;
      }
    }
    if (method == PaymentMethod.razorpay) {
      if (widget.paymentGateway == null &&
          (AppConstants.razorpayKey == 'YOUR_RAZORPAY_KEY' ||
              AppConstants.razorpayKey.trim().isEmpty)) {
        context.showMessage(
          'Configure your Razorpay Key in AppConstants.razorpayKey',
        );
        return;
      }
      final gateway =
          widget.paymentGateway ?? (_ownedGateway ??= RazorpayService());
      gateway.openCheckout(
        amountInRupees: widget.quote.bill.total,
        title: AppConstants.appName,
        description: widget.quote.draft.serviceName,
        firstName: AuthSession.currentUser?['name']?.toString(),
        phone: AuthSession.currentUser?['phone']?.toString(),
        email: AuthSession.currentUser?['email']?.toString(),
        onSuccess: (_) {
          if (mounted) cubit.pay();
        },
        onError: (msg) {
          if (mounted) context.showMessage(msg);
        },
      );
      return;
    }
    cubit.pay();
  }

  @override
  Widget build(BuildContext context) {
    final quote = widget.quote;
    final draft = quote.draft;
    return BlocConsumer<PaymentCubit, PaymentState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          context.showMessage(state.errorMessage!);
        } else if (state.confirmation != null) {
          if (draft.fromCart) {
            CartCubit.maybeOf(context)?.removeServices();
          }
          Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.bookingConfirmed,
            (r) => r.settings.name == AppRoutes.shell,
            arguments: state.confirmation,
          );
        }
      },
      builder: (context, state) {
        final cubit = context.read<PaymentCubit>();
        return Scaffold(
          appBar: const AppTopBar(title: 'Payment'),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            draft.serviceName,
                            style: AppTextStyles.h3.copyWith(
                              color: AppColors.gold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Appointment on ${draft.dateTime?.dayMonthYear ?? '-'}',
                            style: AppTextStyles.caption.copyWith(
                              color: Colors.white70,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      quote.bill.total.rupees,
                      style: AppTextStyles.h2.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text('Payment Methods', style: AppTextStyles.h3),
              const SizedBox(height: 10),
              _MethodTile(
                icon: Icons.lock_outline,
                title: 'Online (Razorpay)',
                subtitle: 'UPI, Cards, Netbanking & Wallets',
                selected: state.method == PaymentMethod.razorpay,
                onTap: () => cubit.select(PaymentMethod.razorpay),
              ),
              const SizedBox(height: 10),
              _MethodTile(
                icon: Icons.payments_outlined,
                title: 'Cash on Service',
                selected: state.method == PaymentMethod.cash,
                onTap: () => cubit.select(PaymentMethod.cash),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    size: 14,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '100% Secure PCI-Compliant Encrypted Payment',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.success,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: CustomButton(
                label: 'Pay ${quote.bill.total.rupees}',
                isLoading: state.processing,
                onPressed: () => _handlePay(cubit, state.method),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MethodTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final Widget? expanded;

  const _MethodTile({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.expanded,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.gold : AppColors.border,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? AppColors.navy : AppColors.gold,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.bodyStrong.copyWith(fontSize: 12),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: AppTextStyles.caption.copyWith(fontSize: 10),
                        ),
                    ],
                  ),
                ),
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppColors.gold : Colors.transparent,
                    border: Border.all(
                      color: selected ? AppColors.gold : AppColors.border,
                    ),
                  ),
                ),
              ],
            ),
            if (selected && expanded != null) ...[
              const SizedBox(height: 12),
              expanded!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Card entry fields. Values stay in the widgets; nothing is stored or sent.
class _CardForm extends StatelessWidget {
  final TextEditingController numberController;
  final TextEditingController expiryController;
  final TextEditingController cvvController;

  const _CardForm({
    required this.numberController,
    required this.expiryController,
    required this.cvvController,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CustomTextField(
          controller: numberController,
          hint: '0000 0000 0000 0000',
          keyboardType: TextInputType.number,
          maxLength: 19,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: CustomTextField(
                controller: expiryController,
                hint: 'MM/YY',
                keyboardType: TextInputType.number,
                maxLength: 5,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9/]')),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CustomTextField(
                controller: cvvController,
                hint: 'CVV',
                keyboardType: TextInputType.number,
                maxLength: 4,
                obscureText: true,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
