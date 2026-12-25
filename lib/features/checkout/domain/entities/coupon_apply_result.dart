/// Result of applying a coupon via the POST /api/v1/coupons/apply API.
class CouponApplyResult {
  final bool success;
  final String message;
  final String? code;
  final String? title;
  final String? subtitle;
  final String? discountType;
  final double discountPercentage;
  final double discountAmount;
  final double originalAmount;
  final double finalAmount;

  const CouponApplyResult({
    required this.success,
    required this.message,
    this.code,
    this.title,
    this.subtitle,
    this.discountType,
    this.discountPercentage = 0,
    this.discountAmount = 0,
    this.originalAmount = 0,
    this.finalAmount = 0,
  });

  factory CouponApplyResult.fromJson(Map<String, dynamic> json) {
    final success = json['success'] == true;
    final message = json['message']?.toString() ?? '';
    final coupon = json['coupon'] as Map<String, dynamic>?;

    if (coupon != null) {
      double parseNum(dynamic val) {
        if (val == null) return 0.0;
        if (val is num) return val.toDouble();
        return double.tryParse(val.toString()) ?? 0.0;
      }

      return CouponApplyResult(
        success: success,
        message: message,
        code: coupon['code']?.toString(),
        title: coupon['title']?.toString(),
        subtitle: coupon['subtitle']?.toString(),
        discountType: coupon['discount_type']?.toString(),
        discountPercentage: parseNum(coupon['discount_percentage']),
        discountAmount: parseNum(coupon['discount_amount']),
        originalAmount: parseNum(coupon['original_amount']),
        finalAmount: parseNum(coupon['final_amount']),
      );
    }

    return CouponApplyResult(
      success: success,
      message: message,
    );
  }

  factory CouponApplyResult.failure(String message) => CouponApplyResult(
    success: false,
    message: message,
  );
}
