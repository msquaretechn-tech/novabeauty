import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../../../core/constants/app_constants.dart';

/// Abstraction over the online payment gateway for testability.
abstract class OnlinePaymentGateway {
  void openCheckout({
    required double amountInRupees,
    required String title,
    required String description,
    String? firstName,
    String? phone,
    String? email,
    required void Function(String paymentId) onSuccess,
    required void Function(String message) onError,
  });

  void dispose();
}

/// Live Razorpay Checkout wrapper using `package:razorpay_flutter`.
class RazorpayService implements OnlinePaymentGateway {
  late final Razorpay _razorpay;
  void Function(String paymentId)? _onSuccess;
  void Function(String message)? _onError;

  RazorpayService() {
    _razorpay = Razorpay()
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess)
      ..on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError)
      ..on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void openCheckout({
    required double amountInRupees,
    required String title,
    required String description,
    String? firstName,
    String? phone,
    String? email,
    required void Function(String paymentId) onSuccess,
    required void Function(String message) onError,
  }) {
    _onSuccess = onSuccess;
    _onError = onError;

    final options = <String, dynamic>{
      'key': AppConstants.razorpayKey,
      'amount': (amountInRupees * 100).round(),
      'name': title,
      'description': description,
      'prefill': <String, String>{
        if (phone != null && phone.isNotEmpty) 'contact': phone,
        if (email != null && email.isNotEmpty) 'email': email,
        if (firstName != null && firstName.isNotEmpty) 'name': firstName,
      },
      'theme': {'color': '#10243E'},
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      _onError?.call('Could not launch Razorpay checkout: $e');
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    _onSuccess?.call(response.paymentId ?? 'razorpay_success');
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    final msg = response.message?.trim();
    _onError?.call(
      (msg != null && msg.isNotEmpty)
          ? msg
          : 'Payment cancelled or failed (code ${response.code ?? '-'})',
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    _onError?.call(
      'External wallet selected: ${response.walletName ?? 'Unknown'}',
    );
  }

  @override
  void dispose() {
    _razorpay.clear();
  }
}
