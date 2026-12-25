import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/features/bookings/data/repositories/bookings_repository_impl.dart';
import 'package:novabeauty/features/orders/data/repositories/orders_repository_impl.dart';

class _MockApiClient implements ApiClient {
  final Future<Map<String, dynamic>> Function(
    String path,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  )? onGet;

  _MockApiClient({this.onGet});

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) async =>
      onGet != null ? onGet!(path, query, headers) : {};

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {};

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {};

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {};
}

void main() {
  test('BookingsRepositoryImpl.getAppointmentInvoice parses invoice JSON', () async {
    String? calledPath;
    final client = _MockApiClient(
      onGet: (path, query, headers) async {
        calledPath = path;
        return {
          'success': true,
          'invoice_number': 'INV-ORD-0171E4',
          'invoice_date': '2026-12-18',
          'payment_method': 'Cash on Delivery',
          'bill_to': {
            'name': 'Priya Sharma',
            'phone': '9876543210',
            'address': 'Flat 402, Gomti Nagar, Lucknow',
          },
          'items': [
            {
              'name': 'INSTANT GLOW FACIAL BRIGHTENING',
              'qty': 1,
              'price': 1499,
              'total': 1499,
            },
          ],
          'summary': {
            'subtotal': 1499,
            'discount': 150,
            'coupon_code': 'FIRST ORDER',
            'gst_amount': 0,
            'total': 1349,
          },
        };
      },
    );

    final repo = BookingsRepositoryImpl(apiClient: client);
    final invoice = await repo.getAppointmentInvoice('ORD-0171E4');

    expect(calledPath, ApiEndpoints.appointmentInvoice('ORD-0171E4'));
    expect(invoice, isNotNull);
    expect(invoice!.invoiceNumber, 'INV-ORD-0171E4');
    expect(invoice.invoiceDate, '2026-12-18');
    expect(invoice.billTo?.name, 'Priya Sharma');
    expect(invoice.items.length, 1);
    expect(invoice.items.first.name, 'INSTANT GLOW FACIAL BRIGHTENING');
    expect(invoice.items.first.quantity, 1);
    expect(invoice.items.first.total, 1499);
    expect(invoice.summary.discount, 150);
    expect(invoice.summary.couponCode, 'FIRST ORDER');
    expect(invoice.summary.total, 1349);
  });

  test('OrdersRepositoryImpl.getOrderInvoice parses product order invoice JSON', () async {
    String? calledPath;
    final client = _MockApiClient(
      onGet: (path, query, headers) async {
        calledPath = path;
        return {
          'success': true,
          'invoice': {
            'invoice_number': 'INV-PRD-988D5A',
            'invoice_date': '2026-12-18',
            'payment_method': 'Online',
            'items': [
              {
                'name': 'Vitamin C Serum',
                'quantity': 2,
                'price': 499,
                'total': 998,
              },
            ],
            'summary': {
              'subtotal': 998,
              'gst_amount': 180,
              'delivery_fee': 40,
              'total': 1218,
            },
          },
        };
      },
    );

    final repo = OrdersRepositoryImpl(apiClient: client);
    final invoice = await repo.getOrderInvoice('PRD-988D5A');

    expect(calledPath, ApiEndpoints.orderInvoice('PRD-988D5A'));
    expect(invoice, isNotNull);
    expect(invoice!.invoiceNumber, 'INV-PRD-988D5A');
    expect(invoice.items.length, 1);
    expect(invoice.items.first.quantity, 2);
    expect(invoice.summary.gstAmount, 180);
    expect(invoice.summary.deliveryFee, 40);
    expect(invoice.summary.total, 1218);
  });
}
