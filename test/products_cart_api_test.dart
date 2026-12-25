import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:novabeauty/features/cart/domain/entities/cart_item.dart';
import 'package:novabeauty/features/products/data/repositories/products_repository_impl.dart';
import 'package:novabeauty/features/products/domain/entities/product.dart';

class _FakeShopApiClient implements ApiClient {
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

  _FakeShopApiClient(this.handler);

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
  }) async {
    lastMethod = 'PUT';
    lastPath = path;
    lastBody = body;
    lastHeaders = headers;
    return handler('PUT', path, body: body, headers: headers);
  }

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    lastMethod = 'DELETE';
    lastPath = path;
    lastBody = body;
    lastHeaders = headers;
    return handler('DELETE', path, body: body, headers: headers);
  }
}

void main() {
  setUp(() {
    AuthSession.token = 'jwt-shop-token';
  });

  tearDown(() {
    AuthSession.token = null;
  });

  group('Products API (Shop / Retail)', () {
    test('getProducts calls /api/v1/products with search and pagination', () async {
      final client = _FakeShopApiClient((method, path, {query, body, headers}) {
        return {
          'success': true,
          'products': [
            {
              'id': 1,
              'name': 'Glow Face Serum',
              'brand': 'NOVA ESSENTIALS',
              'category': 'Face Care',
              'price': 599,
              'mrp': 799,
              'size': '30ml',
              'rating': 4.9,
              'review_count': 42,
              'image': 'serum.jpg',
            },
          ],
        };
      });

      final repo = ProductsRepositoryImpl(apiClient: client);
      final products = await repo.getProducts(search: 'Serum', page: 1, limit: 20);

      expect(client.lastMethod, 'GET');
      expect(client.lastPath, ApiEndpoints.products);
      expect(client.lastQuery?['search'], 'Serum');
      expect(client.lastQuery?['page'], '1');
      expect(client.lastQuery?['limit'], '20');
      expect(products.length, 1);
      expect(products.first.id, '1');
      expect(products.first.name, 'Glow Face Serum');
      expect(products.first.price, 599.0);
    });

    test('getProductById calls /api/v1/products/:id and parses product', () async {
      final client = _FakeShopApiClient((method, path, {query, body, headers}) {
        return {
          'success': true,
          'product': {
            'id': 5,
            'name': 'Hydrating Night Cream',
            'brand': 'NOVA LUXE',
            'category': 'Face Care',
            'price': 899,
            'mrp': 1099,
            'size': '50g',
          },
        };
      });

      final repo = ProductsRepositoryImpl(apiClient: client);
      final product = await repo.getProductById('5');

      expect(client.lastMethod, 'GET');
      expect(client.lastPath, ApiEndpoints.productById('5'));
      expect(product, isNotNull);
      expect(product!.id, '5');
      expect(product.name, 'Hydrating Night Cream');
      expect(product.price, 899.0);
    });
  });

  group('Cart Management APIs', () {
    test('getItems, add, setQuantity, remove, and clear call all 5 /api/v1/cart endpoints', () async {
      final serverCart = <Map<String, dynamic>>[
        {
          'id': 101,
          'item_id': 1,
          'item_type': 'product',
          'quantity': 1,
          'name': 'Glow Face Serum',
          'price': 599,
          'size': '30ml',
        },
      ];

      final client = _FakeShopApiClient((method, path, {query, body, headers}) {
        expect(headers?['Authorization'], 'Bearer jwt-shop-token');

        if (method == 'GET' && path == ApiEndpoints.cart) {
          return {'success': true, 'items': List<Map<String, dynamic>>.from(serverCart)};
        }
        if (method == 'POST' && path == ApiEndpoints.cart) {
          serverCart.add({
            'id': 102,
            'item_id': body?['item_id'],
            'item_type': body?['item_type'],
            'quantity': body?['quantity'],
            'name': 'Vitamin C Mist',
            'price': 499,
            'size': '100ml',
          });
          return {'success': true, 'items': List<Map<String, dynamic>>.from(serverCart)};
        }
        if (method == 'PUT' && path == ApiEndpoints.cartItemById('102')) {
          serverCart[1]['quantity'] = body?['quantity'];
          return {'success': true, 'items': List<Map<String, dynamic>>.from(serverCart)};
        }
        if (method == 'DELETE' && path == ApiEndpoints.cartItemById('102')) {
          serverCart.removeWhere((e) => '${e['id']}' == '102');
          return {'success': true, 'items': List<Map<String, dynamic>>.from(serverCart)};
        }
        if (method == 'DELETE' && path == ApiEndpoints.cart) {
          serverCart.clear();
          return {'success': true, 'items': []};
        }
        return {'success': false};
      });

      final repo = CartRepositoryImpl(apiClient: client);

      // 1. GET /api/v1/cart
      var items = await repo.getItems();
      expect(client.lastMethod, 'GET');
      expect(client.lastPath, ApiEndpoints.cart);
      expect(items.length, 1);
      expect(items.first.id, '101');

      // 2. POST /api/v1/cart
      const newProduct = Product(
        id: '2',
        categoryId: 'face-care',
        brand: 'NOVA',
        name: 'Vitamin C Mist',
        sizeLabel: '100ml',
        rating: 4.8,
        reviewCount: 10,
        price: 499,
        mrp: 599,
        image: null,
        sizes: ['100ml'],
      );
      items = await repo.add(const CartItem(product: newProduct, size: '100ml', quantity: 1));
      expect(client.lastMethod, 'POST');
      expect(client.lastPath, ApiEndpoints.cart);
      expect(client.lastBody?['item_id'], 2);
      expect(client.lastBody?['item_type'], 'product');
      expect(client.lastBody?['quantity'], 1);
      expect(items.length, 2);

      // 3. PUT /api/v1/cart/102
      items = await repo.setQuantity('102', 3);
      expect(client.lastMethod, 'PUT');
      expect(client.lastPath, ApiEndpoints.cartItemById('102'));
      expect(client.lastBody?['quantity'], 3);
      expect(items[1].quantity, 3);

      // 4. DELETE /api/v1/cart/102
      items = await repo.remove('102');
      expect(client.lastMethod, 'DELETE');
      expect(client.lastPath, ApiEndpoints.cartItemById('102'));
      expect(items.length, 1);

      // 5. DELETE /api/v1/cart
      items = await repo.clear();
      expect(client.lastMethod, 'DELETE');
      expect(client.lastPath, ApiEndpoints.cart);
      expect(items, isEmpty);
    });
  });
}
