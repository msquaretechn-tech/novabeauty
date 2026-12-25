import '../../../cart/domain/entities/cart_item.dart';
import '../entities/order_confirmation.dart';
import '../repositories/checkout_repository.dart';

class PlaceOrder {
  final CheckoutRepository _repository;

  const PlaceOrder(this._repository);

  Future<OrderConfirmation> call({
    required List<CartItem> items,
    required String address,
    required double total,
    dynamic addressId,
    String paymentMethod = 'Cash on Delivery',
    bool fromCart = false,
    String? couponCode,
  }) => _repository.placeOrder(
    items: items,
    address: address,
    total: total,
    addressId: addressId,
    paymentMethod: paymentMethod,
    fromCart: fromCart,
    couponCode: couponCode,
  );
}
