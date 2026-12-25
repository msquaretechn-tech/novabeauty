import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/core/routes/app_router.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:novabeauty/features/cart/domain/usecases/cart_usecases.dart';
import 'package:novabeauty/features/cart/presentation/bloc/cart_cubit.dart';
import 'package:novabeauty/features/cart/presentation/pages/cart_page.dart';
import 'package:novabeauty/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:novabeauty/features/checkout/domain/entities/bill.dart';
import 'package:novabeauty/features/checkout/domain/entities/booking_draft.dart';
import 'package:novabeauty/features/checkout/domain/entities/booking_quote.dart';
import 'package:novabeauty/features/checkout/domain/entities/payment_method.dart';
import 'package:novabeauty/features/products/domain/entities/product.dart';
import 'package:novabeauty/features/profile/domain/entities/address.dart';
import 'package:novabeauty/features/profile/domain/repositories/profile_repository.dart';
import 'package:novabeauty/features/services/domain/entities/service_item.dart';
import 'package:novabeauty/features/services/presentation/pages/service_detail_page.dart';

class _FakeApiClient implements ApiClient {
  final List<Map<String, dynamic>> requests = [];
  final Map<String, dynamic> Function(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) handler;

  _FakeApiClient(this.handler);

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async {
    requests.add({'method': 'GET', 'path': path, 'query': query});
    return handler('GET', path, query: query, headers: headers);
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    requests.add({'method': 'POST', 'path': path, 'body': body});
    return handler('POST', path, body: body, headers: headers);
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    requests.add({'method': 'PUT', 'path': path, 'body': body});
    return handler('PUT', path, body: body, headers: headers);
  }

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    requests.add({'method': 'DELETE', 'path': path, 'body': body});
    return handler('DELETE', path, body: body, headers: headers);
  }
}

class _FakeProfileRepository implements ProfileRepository {
  @override
  Future<List<Address>> getAddresses() async => const [
        Address(
          id: '10',
          label: 'Home',
          name: 'Test User',
          line: '45 Gomti Nagar, Lucknow',
          phone: '9999999999',
          isDefault: true,
        ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    AuthSession.token = 'jwt-service-token';
  });

  tearDown(() {
    AuthSession.clear();
  });

  const service1 = ServiceItem(
    id: '1',
    categoryId: 'facial',
    filter: 'All',
    name: 'Gold Radiance Facial',
    image: null,
    heroImage: null,
    rating: 4.9,
    reviewCount: 120,
    durationMinutes: 45,
    kit: 'Single-use kit',
    description: 'Glowing facial treatment',
    details: 'Full facial details',
    included: ['Cleansing', 'Mask'],
    ingredients: ['Gold extract'],
    price: 999,
    beauticianName: 'Nova Professional',
    beauticianRole: 'Beauty Expert',
  );

  const service2 = ServiceItem(
    id: '2',
    categoryId: 'threading',
    filter: 'All',
    name: 'Eyebrow Threading',
    image: null,
    heroImage: null,
    rating: 4.8,
    reviewCount: 80,
    durationMinutes: 15,
    kit: 'Hygienic thread',
    description: 'Precision eyebrow shaping',
    details: 'Quick threading',
    included: ['Shaping'],
    ingredients: ['Organic cotton thread'],
    price: 99,
    beauticianName: 'Nova Professional',
    beauticianRole: 'Beauty Expert',
  );

  test('CartCubit.addService sends item_type: service to POST /api/v1/cart', () async {
    final serverCart = <Map<String, dynamic>>[];
    final client = _FakeApiClient((method, path, {query, body, headers}) {
      if (method == 'POST' && path == ApiEndpoints.cart) {
        serverCart.add({
          'id': 501 + serverCart.length,
          'item_id': body?['item_id'],
          'item_type': body?['item_type'],
          'quantity': body?['quantity'],
          'name': body?['item_id'] == 1 ? service1.name : service2.name,
          'price': body?['item_id'] == 1 ? service1.price : service2.price,
          'duration': body?['item_id'] == 1 ? '45 mins' : '15 mins',
        });
        return {'success': true, 'items': List<Map<String, dynamic>>.from(serverCart)};
      }
      if (method == 'GET' && path == ApiEndpoints.cart) {
        return {'success': true, 'items': List<Map<String, dynamic>>.from(serverCart)};
      }
      return {'success': true};
    });

    final repo = CartRepositoryImpl(apiClient: client);
    final cubit = CartCubit(
      GetCartItems(repo),
      AddToCart(repo),
      UpdateCartQuantity(repo),
      RemoveFromCart(repo),
      ClearCart(repo),
      profileRepository: _FakeProfileRepository(),
    );

    await cubit.addService(service1);
    await cubit.addService(service2);

    final postRequests = client.requests
        .where((r) => r['method'] == 'POST' && r['path'] == ApiEndpoints.cart)
        .toList();
    expect(postRequests.length, 2);
    expect(postRequests[0]['body'], {
      'item_id': 1,
      'item_type': 'service',
      'quantity': 1,
    });
    expect(postRequests[1]['body'], {
      'item_id': 2,
      'item_type': 'service',
      'quantity': 1,
    });
    expect(cubit.state.serviceItems.length, 2);
    expect(cubit.state.hasServices, isTrue);
    expect(cubit.state.servicesTotal, 1098);
  });

  test('confirmBooking sends sanitized multiple services array to POST /api/v1/appointments', () async {
    Map<String, dynamic>? sentBody;
    final client = _FakeApiClient((method, path, {query, body, headers}) {
      if (method == 'POST' && path == ApiEndpoints.appointments) {
        sentBody = body;
        return {
          'success': true,
          'booking_id': 'APT-MULTI-1',
          'otp': '123456',
        };
      }
      return {'success': true};
    });

    final repo = CheckoutRepositoryImpl(apiClient: client);
    final draft = BookingDraft(
      serviceId: 1,
      serviceName: 'Gold Radiance Facial + 1 more',
      image: null,
      durationMinutes: 60,
      price: 1098,
      beauticianName: 'Nova Professional',
      beauticianRole: 'Beauty Expert',
      beauticianRating: 4.9,
      address: '45 Gomti Nagar, Lucknow',
      addressId: 10,
      dateTime: DateTime(2026, 11, 25, 11, 0),
      couponCode: 'FIRST ORDER',
      fromCart: true,
      services: const [
        {
          'service_id': 1,
          'quantity': 1,
          'name': 'Gold Radiance Facial',
          'price': 999.0,
          'duration_minutes': 45,
        },
        {
          'service_id': 2,
          'quantity': 1,
          'name': 'Eyebrow Threading',
          'price': 99.0,
          'duration_minutes': 15,
        },
      ],
    );

    final confirmation = await repo.confirmBooking(
      BookingQuote(draft: draft, bill: Bill.forSubtotal(1098)),
      PaymentMethod.cash,
    );

    expect(confirmation.bookingId, 'APT-MULTI-1');
    expect(sentBody, isNotNull);
    expect(sentBody!['address_id'], 10);
    expect(sentBody!['booking_date'], '2026-11-25');
    expect(sentBody!['booking_time'], '11:00:00');
    expect(sentBody!['coupon_code'], 'FIRST ORDER');
    expect(sentBody!['payment_method'], 'Cash on Delivery');
    expect(sentBody!['services'], [
      {'service_id': 1, 'quantity': 1},
      {'service_id': 2, 'quantity': 1},
    ]);
  });

  testWidgets('ServiceDetailPage Add to Cart adds service and CartPage shows Book Appointment', (tester) async {
    final serverCart = <Map<String, dynamic>>[];
    final client = _FakeApiClient((method, path, {query, body, headers}) {
      if (method == 'POST' && path == ApiEndpoints.cart) {
        final id = body?['item_id'];
        serverCart.add({
          'id': 600 + serverCart.length,
          'item_id': id,
          'item_type': body?['item_type'],
          'quantity': body?['quantity'],
          'name': id == 1 ? service1.name : service2.name,
          'price': id == 1 ? service1.price : service2.price,
          'duration': id == 1 ? '45 mins' : '15 mins',
        });
        return {'success': true, 'items': List<Map<String, dynamic>>.from(serverCart)};
      }
      if (method == 'GET' && path == ApiEndpoints.cart) {
        return {'success': true, 'items': List<Map<String, dynamic>>.from(serverCart)};
      }
      return {'success': true};
    });

    final repo = CartRepositoryImpl(apiClient: client);
    final cubit = CartCubit(
      GetCartItems(repo),
      AddToCart(repo),
      UpdateCartQuantity(repo),
      RemoveFromCart(repo),
      ClearCart(repo),
      profileRepository: _FakeProfileRepository(),
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.light,
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: const ServiceDetailPage(service: service1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add to Cart'), findsOneWidget);
    expect(find.text('Book Now'), findsOneWidget);

    await tester.tap(find.text('Add to Cart'));
    await tester.pumpAndSettle();

    expect(cubit.state.serviceItems.length, 1);

    await cubit.addService(service2);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.light,
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: const CartPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Services (2)'), findsOneWidget);
    expect(find.text('Products (0)'), findsOneWidget);
    expect(find.textContaining('Book Appointment'), findsOneWidget);
    expect(find.textContaining('Place Order'), findsNothing);

    // Add a product and verify both tabs stay separate
    const product1 = Product(
      id: '10',
      categoryId: 'face-care',
      brand: 'NOVA',
      name: 'Glow Serum',
      sizeLabel: '30ml',
      rating: 4.9,
      reviewCount: 20,
      price: 599,
      mrp: 699,
      image: null,
      sizes: ['30ml'],
    );
    await cubit.add(product1);
    await tester.pumpAndSettle();

    expect(find.text('Products (1)'), findsOneWidget);
    expect(find.text('Services (2)'), findsOneWidget);

    await tester.tap(find.text('Products (1)'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Place Order'), findsOneWidget);
    expect(find.textContaining('Book Appointment'), findsNothing);
  });
}
