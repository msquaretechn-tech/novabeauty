import '../../../cart/domain/entities/cart_item.dart';

class OrderConfirmation {
  final String orderId;
  final List<CartItem> items;
  final String address;
  final double total;
  final DateTime estimatedDelivery;
  final String? otp;
  final String? message;

  const OrderConfirmation({
    required this.orderId,
    required this.items,
    required this.address,
    required this.total,
    required this.estimatedDelivery,
    this.otp,
    this.message,
  });
}
