import '../entities/coupon_apply_result.dart';
import '../repositories/checkout_repository.dart';

class ApplyCoupon {
  final CheckoutRepository _repository;

  const ApplyCoupon(this._repository);

  Future<CouponApplyResult> call(
    String code,
    double subtotal, {
    String? city,
  }) =>
      _repository.applyCouponDetails(
        code: code.trim(),
        cartTotal: subtotal,
        city: city,
      );
}
