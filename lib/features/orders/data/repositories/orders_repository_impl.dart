import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../shared/models/invoice_data.dart';
import '../../../bookings/domain/entities/product_order.dart';
import '../../domain/entities/order_tracking.dart';
import '../../domain/repositories/orders_repository.dart';

/// Orders & tracking repository with live /api/v1/orders integration.
class OrdersRepositoryImpl implements OrdersRepository {
  final ApiClient? _apiClient;

  const OrdersRepositoryImpl({ApiClient? apiClient}) : _apiClient = apiClient;

  ApiClient get _client => _apiClient ?? HttpApiClient.shared;

  @override
  Future<ProductOrder?> getOrderDetails(String orderId) async {
    try {
      final res = await _client.get(
        ApiEndpoints.orderDetails(orderId),
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );
      final raw = res['order'] ?? res['data'];
      if (res['success'] == true && raw is Map<String, dynamic>) {
        return ProductOrder.fromJson(raw);
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<OrderTracking> getTracking(
    String orderCode,
    String productName,
  ) async {
    if (AuthSession.isAuthenticated) {
      try {
        final res = await _client.get(
          ApiEndpoints.trackOrder(orderCode),
          headers: {
            if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
              'Authorization': 'Bearer ${AuthSession.token}',
          },
        );
        if (res['success'] == true) {
          return OrderTracking.fromJson(
            res,
            fallbackOrderCode: orderCode,
            fallbackProductName: productName,
          );
        }
        throw ApiException(
          res['message']?.toString() ?? 'Could not load order tracking.',
        );
      } catch (e) {
        if (e is ApiException) rethrow;
      }
    }

    throw const ApiException('Could not load order tracking.');
  }

  @override
  Future<InvoiceData?> getOrderInvoice(String orderId) async {
    try {
      final res = await _client.get(
        ApiEndpoints.orderInvoice(orderId),
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );
      if (res['success'] == true) {
        return InvoiceData.fromJson(res);
      }
    } catch (_) {}
    return null;
  }
}
