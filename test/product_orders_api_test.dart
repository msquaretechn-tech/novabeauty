import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/features/bookings/data/repositories/bookings_repository_impl.dart';
import 'package:novabeauty/features/bookings/domain/entities/product_order.dart';
import 'package:novabeauty/features/cart/domain/entities/cart_item.dart';
import 'package:novabeauty/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:novabeauty/features/orders/data/repositories/orders_repository_impl.dart';
import 'package:novabeauty/features/orders/domain/entities/order_tracking.dart';
import 'package:novabeauty/features/products/data/repositories/products_repository_impl.dart';
import 'package:novabeauty/features/products/domain/entities/product.dart';
import 'package:novabeauty/features/products/domain/usecases/get_product_categories.dart';
import 'package:novabeauty/features/products/domain/usecases/get_products.dart';
import 'package:novabeauty/features/products/presentation/bloc/products_cubit.dart';

class _FakeOrdersApiClient implements ApiClient {
  String? lastMethod;
  String? lastPath;
  Map<String, String>? lastQuery;
  Map<String, dynamic>? lastBody;
  Map<String, String>? lastHeaders;

  final Map<String, dynamic> Function(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) handler;

  _FakeOrdersApiClient(this.handler);

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async {
    lastMethod = 'GET';
    lastPath = path;
    lastQuery = query;
    lastHeaders = headers;
    return handler('GET', path, query: query, headers: headers);
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    lastMethod = 'POST';
    lastPath = path;
    lastBody = body;
    lastHeaders = headers;
    return handler('POST', path, body: body, headers: headers);
  }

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
  setUp(() {
    AuthSession.token = 'jwt-orders-token';
    AuthSession.currentUser = {'city': 'Lucknow', 'phone': '9876543210'};
  });

  tearDown(() {
    AuthSession.token = null;
    AuthSession.currentUser = null;
  });

  test('getCategories calls /api/v1/products/categories and parses list', () async {
    final client = _FakeOrdersApiClient((method, path, {query, body, headers}) {
      return {
        'success': true,
        'count': 2,
        'categories': [
          {'id': 1, 'name': 'Hair Care', 'image': 'hair.png'},
          {
            'id': 2,
            'name': 'General',
            'slug': 'general',
            'product_count': 2,
            'image':
                'https://novabeauty.org.in/Beautician/Source/admin/uploads/product/product-inv.png',
          },
        ],
      };
    });

    final repo = ProductsRepositoryImpl(apiClient: client);
    final categories = await repo.getCategories();

    expect(client.lastMethod, 'GET');
    expect(client.lastPath, ApiEndpoints.productCategories);
    expect(categories.length, 2);
    expect(categories.first.name, 'Hair Care');
    expect(
      categories.first.image,
      'https://novabeauty.org.in/Beautician/Source/admin/uploads/product/hair.png',
    );
    expect(categories[1].name, 'General');
    expect(categories[1].slug, 'general');
    expect(categories[1].productCount, 2);
    expect(
      categories[1].image,
      'https://novabeauty.org.in/Beautician/Source/admin/uploads/product/product-inv.png',
    );
  });

  test('ProductsCubit falls back to real product image when category has placeholder prod1.jpg', () async {
    final client = _FakeOrdersApiClient((method, path, {query, body, headers}) {
      if (path == ApiEndpoints.productCategories) {
        return {
          'success': true,
          'count': 1,
          'categories': [
            {
              'id': 1,
              'name': 'General',
              'slug': 'general',
              'product_count': 3,
              'image': 'assets/images/prod1.jpg',
            },
          ],
        };
      }
      if (path == ApiEndpoints.products) {
        return {
          'success': true,
          'products': [
            {
              'id': 4,
              'name': 'Testing Product 2',
              'category': 'General',
              'image': 'assets/images/prod1.jpg',
              'price': '120.00',
            },
            {
              'id': 1,
              'name': 'hair gel',
              'category': 'General',
              'image':
                  'https://novabeauty.org.in/Beautician/Source/admin/uploads/product/product-inv.png',
              'price': '120.00',
            },
          ],
        };
      }
      return {'success': false};
    });

    final repo = ProductsRepositoryImpl(apiClient: client);
    final cubit = ProductsCubit(
      GetProductCategories(repo),
      GetProducts(repo),
    );
    await cubit.load();

    expect(cubit.state.categories.length, 1);
    expect(
      cubit.state.categories.first.image,
      'https://novabeauty.org.in/Beautician/Source/admin/uploads/product/product-inv.png',
    );
    expect(cubit.state.products.first.image, isNull);
  });

  test('placeOrder supports both direct products and from-cart orders via POST /api/v1/orders', () async {
    final client = _FakeOrdersApiClient((method, path, {query, body, headers}) {
      expect(headers?['Authorization'], 'Bearer jwt-orders-token');
      return {
        'success': true,
        'message': 'Order placed successfully',
        'order': {
          'order_id': 'PRD-988D5A',
          'otp': '445566',
        },
      };
    });

    final repo = CheckoutRepositoryImpl(apiClient: client);
    const item = CartItem(
      product: Product(
        id: '2',
        categoryId: 'face-care',
        brand: 'NOVA',
        name: 'Face Serum',
        sizeLabel: '30ml',
        rating: 4.8,
        reviewCount: 10,
        price: 599,
        mrp: 799,
        image: null,
        sizes: ['30ml'],
      ),
      size: '30ml',
      quantity: 1,
    );

    // 1. Direct order with address_id and products array
    final directConfirm = await repo.placeOrder(
      items: const [item],
      address: 'Flat 402, Gomti Nagar',
      addressId: 1,
      total: 599,
      fromCart: false,
    );
    expect(client.lastPath, ApiEndpoints.orders);
    expect(client.lastBody?['address_id'], 1);
    expect((client.lastBody?['products'] as List).first['product_id'], 2);
    expect(directConfirm.orderId, 'PRD-988D5A');
    expect(directConfirm.otp, '445566');

    // 2. From-cart order omits products array and sends address/phone
    final cartConfirm = await repo.placeOrder(
      items: const [item],
      address: 'House No 42, Sector 18',
      total: 599,
      fromCart: true,
    );
    expect(client.lastBody?.containsKey('products'), isFalse);
    expect(client.lastBody?['address'], 'House No 42, Sector 18');
    expect(cartConfirm.orderId, 'PRD-988D5A');
  });

  test('getProductOrders fetches orders from GET /api/v1/orders', () async {
    final client = _FakeOrdersApiClient((method, path, {query, body, headers}) {
      return {
        'success': true,
        'orders': [
          {
            'order_id': 'PRD-988D5A',
            'product_name': 'Face Serum',
            'quantity': 2,
            'total_amount': '1198.00',
            'status': 'shipped',
            'created_at': '2026-12-01T10:00:00.000Z',
          },
        ],
      };
    });

    final repo = BookingsRepositoryImpl(apiClient: client);
    final orders = await repo.getProductOrders();

    expect(client.lastPath, ApiEndpoints.orders);
    expect(orders.length, 1);
    expect(orders.first.code, 'PRD-988D5A');
    expect(orders.first.status, ProductOrderStatus.shipped);
    expect(orders.first.price, 1198.0);
  });

  test('OrdersRepository getTracking and getOrderDetails call live endpoints', () async {
    final client = _FakeOrdersApiClient((method, path, {query, body, headers}) {
      if (path == ApiEndpoints.trackOrder('PRD-988D5A')) {
        return {
          'success': true,
          'order': {
            'order_id': 'PRD-988D5A',
            'tracking_id': 'TRK-7788',
            'otp': '123456',
            'customer_name': 'Priya Sharma',
            'address': 'Gomti Nagar, Lucknow',
            'timeline': [
              {'title': 'Order Placed', 'status': 'done'},
              {'title': 'Shipped', 'status': 'current'},
            ],
          },
        };
      }
      return {
        'success': true,
        'order': {
          'order_id': 'PRD-988D5A',
          'product_name': 'Face Serum',
          'total_amount': '599.00',
          'status': 'completed',
        },
      };
    });

    final repo = OrdersRepositoryImpl(apiClient: client);

    final tracking = await repo.getTracking('PRD-988D5A', 'Face Serum');
    expect(tracking.orderCode, 'PRD-988D5A');
    expect(tracking.trackingId, 'TRK-7788');
    expect(tracking.otp, '123456');
    expect(tracking.steps.length, 2);
    expect(tracking.steps[1].status, TrackingStepStatus.current);

    final details = await repo.getOrderDetails('PRD-988D5A');
    expect(details, isNotNull);
    expect(details!.code, 'PRD-988D5A');
    expect(details.status, ProductOrderStatus.delivered);
  });
}
