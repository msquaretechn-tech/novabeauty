import '../../../../shared/models/invoice_data.dart';
import '../../../bookings/domain/entities/product_order.dart';
import '../entities/order_tracking.dart';

abstract class OrdersRepository {
  Future<OrderTracking> getTracking(String orderCode, String productName);

  Future<ProductOrder?> getOrderDetails(String orderId);

  Future<InvoiceData?> getOrderInvoice(String orderId);
}
