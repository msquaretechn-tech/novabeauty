import '../../../cart/domain/entities/cart_item.dart';
import '../entities/booking_confirmation.dart';
import '../entities/booking_quote.dart';
import '../entities/coupon_apply_result.dart';
import '../entities/order_confirmation.dart';
import '../entities/payment_method.dart';

abstract class CheckoutRepository {
  /// Returns the discount for [code], or null if the code is not valid.
  Future<double?> applyCoupon(String code, double subtotal, {String? city});

  /// Applies coupon code with live backend API and returns full details.
  Future<CouponApplyResult> applyCouponDetails({
    required String code,
    required double cartTotal,
    String? city,
  });

  Future<BookingConfirmation> confirmBooking(
    BookingQuote quote,
    PaymentMethod method,
  );

  Future<OrderConfirmation> placeOrder({
    required List<CartItem> items,
    required String address,
    required double total,
    dynamic addressId,
    String paymentMethod = 'Cash on Delivery',
    bool fromCart = false,
    String? couponCode,
  });
}
