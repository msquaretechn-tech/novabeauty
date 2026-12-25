import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/routes/app_router.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/cart/domain/entities/cart_item.dart';
import 'package:novabeauty/features/checkout/data/services/razorpay_service.dart';
import 'package:novabeauty/features/checkout/domain/entities/bill.dart';
import 'package:novabeauty/features/checkout/domain/entities/booking_confirmation.dart';
import 'package:novabeauty/features/checkout/domain/entities/booking_draft.dart';
import 'package:novabeauty/features/checkout/domain/entities/booking_quote.dart';
import 'package:novabeauty/features/checkout/domain/entities/coupon_apply_result.dart';
import 'package:novabeauty/features/checkout/domain/entities/order_confirmation.dart';
import 'package:novabeauty/features/checkout/domain/entities/payment_method.dart';
import 'package:novabeauty/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:novabeauty/features/checkout/presentation/pages/payment_page.dart';

class _FakePayUGateway implements OnlinePaymentGateway {
  final bool succeed;
  double? lastAmount;
  String? lastDescription;

  _FakePayUGateway({this.succeed = true});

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
    lastAmount = amountInRupees;
    lastDescription = description;
    if (succeed) {
      onSuccess('pay_razorpay_test_123456');
    } else {
      onError('Payment cancelled by user');
    }
  }

  @override
  void dispose() {}
}

class _FakeCheckoutRepo implements CheckoutRepository {
  PaymentMethod? confirmedMethod;

  @override
  Future<double?> applyCoupon(
    String code,
    double subtotal, {
    String? city,
  }) async => 0;

  @override
  Future<CouponApplyResult> applyCouponDetails({
    required String code,
    required double cartTotal,
    String? city,
  }) async => CouponApplyResult.failure('');

  @override
  Future<BookingConfirmation> confirmBooking(
    BookingQuote quote,
    PaymentMethod method,
  ) async {
    confirmedMethod = method;
    return BookingConfirmation(
      bookingId: 'ORD-PAYU-1',
      quote: quote,
      method: method,
      otp: '123456',
    );
  }

  @override
  Future<OrderConfirmation> placeOrder({
    required List<CartItem> items,
    required String address,
    required double total,
    dynamic addressId,
    String paymentMethod = 'Cash on Delivery',
    bool fromCart = false,
    String? couponCode,
  }) async {
    throw UnimplementedError();
  }
}

BookingQuote _sampleQuote() => BookingQuote(
  draft: BookingDraft(
    serviceId: 1,
    serviceName: 'Reception Makeup',
    image: null,
    durationMinutes: 60,
    price: 7999,
    beauticianName: 'Riya',
    beauticianRole: 'Makeup Artist',
    beauticianRating: 4.9,
    address: 'House 45, Gomti Nagar',
    addressId: 1,
    dateTime: DateTime(2026, 12, 4, 11, 0),
  ),
  bill: const Bill(
    subtotal: 7999,
    discount: 0,
    fee: 120,
  ),
);

void main() {
  testWidgets('Razorpay Online payment success triggers booking confirmation', (tester) async {
    final gateway = _FakePayUGateway(succeed: true);
    final repo = _FakeCheckoutRepo();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: PaymentPage(
          quote: _sampleQuote(),
          repository: repo,
          paymentGateway: gateway,
        ),
        onGenerateRoute: (settings) {
          if (settings.name == AppRoutes.bookingConfirmed) {
            return MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('Confirmed Screen')),
            );
          }
          return null;
        },
      ),
    );

    await tester.tap(find.text('Online (Razorpay)'));
    await tester.pump();
    await tester.tap(find.textContaining('Pay ₹'));
    await tester.pumpAndSettle();

    expect(gateway.lastAmount, 8119);
    expect(gateway.lastDescription, 'Reception Makeup');
    expect(repo.confirmedMethod, PaymentMethod.razorpay);
    expect(find.text('Confirmed Screen'), findsOneWidget);
  });

  testWidgets('Razorpay Online payment failure shows error snackbar without booking', (tester) async {
    final gateway = _FakePayUGateway(succeed: false);
    final repo = _FakeCheckoutRepo();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: PaymentPage(
          quote: _sampleQuote(),
          repository: repo,
          paymentGateway: gateway,
        ),
      ),
    );

    await tester.tap(find.text('Online (Razorpay)'));
    await tester.pump();
    await tester.tap(find.textContaining('Pay ₹'));
    await tester.pump();

    expect(repo.confirmedMethod, isNull);
    expect(find.text('Payment cancelled by user'), findsOneWidget);
  });
}
