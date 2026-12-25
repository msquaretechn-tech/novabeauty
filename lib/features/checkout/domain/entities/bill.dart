import '../../../../core/constants/app_constants.dart';
import '../../../services/domain/entities/additional_charge.dart';

class Bill {
  final double subtotal;
  final double discount;
  final double fee;
  final List<AdditionalCharge> additionalCharges;

  const Bill({
    required this.subtotal,
    this.discount = 0,
    required this.fee,
    this.additionalCharges = const [],
  });

  factory Bill.forSubtotal(
    double subtotal, {
    double discount = 0,
    List<AdditionalCharge> additionalCharges = const [],
  }) => Bill(
    subtotal: subtotal,
    discount: discount,
    fee: AppConstants.convenienceFee,
    additionalCharges: additionalCharges,
  );

  double get additionalChargesTotal =>
      additionalCharges.fold<double>(0.0, (sum, c) => sum + c.amount);

  double get total => subtotal - discount + fee + additionalChargesTotal;
}
