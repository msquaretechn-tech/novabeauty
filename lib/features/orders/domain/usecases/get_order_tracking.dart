import '../entities/order_tracking.dart';
import '../repositories/orders_repository.dart';

class GetOrderTracking {
  final OrdersRepository _repository;

  const GetOrderTracking(this._repository);

  Future<OrderTracking> call(String orderCode, String productName) =>
      _repository.getTracking(orderCode, productName);
}
