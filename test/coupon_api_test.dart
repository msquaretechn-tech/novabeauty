import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:novabeauty/features/cart/domain/usecases/cart_usecases.dart';
import 'package:novabeauty/features/cart/presentation/bloc/cart_cubit.dart';
import 'package:novabeauty/features/cart/presentation/pages/cart_page.dart';
import 'package:novabeauty/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:novabeauty/features/checkout/domain/entities/booking_draft.dart';
import 'package:novabeauty/features/checkout/domain/usecases/apply_coupon.dart';
import 'package:novabeauty/features/checkout/presentation/pages/booking_summary_page.dart';
import 'package:novabeauty/features/offers/data/repositories/offers_repository_impl.dart';
import 'package:novabeauty/features/profile/data/repositories/profile_repository_impl.dart';

class _FakeCouponApiClient implements ApiClient {
  String? lastPath;
  Map<String, dynamic>? lastBody;
  Map<String, String>? lastHeaders;
  Map<String, dynamic> responseToReturn;

  _FakeCouponApiClient({required this.responseToReturn});

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    lastPath = path;
    lastBody = body;
    lastHeaders = headers;
    return responseToReturn;
  }

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async {
    lastPath = path;
    lastHeaders = headers;
    return responseToReturn;
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) => throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) => throw UnimplementedError();
}

void main() {
  setUp(() {
    AuthSession.token = 'test-token-123';
    AuthSession.currentUser = {'city': 'Lucknow'};
  });

  tearDown(() {
    AuthSession.token = null;
    AuthSession.currentUser = null;
  });

  test('applyCouponDetails calls /api/v1/coupons/apply with correct payload and parses response', () async {
    final fakeClient = _FakeCouponApiClient(
      responseToReturn: {
        'success': true,
        'order_id': 'PRD-1001',
        'message': 'Coupon applied successfully',
        'coupon': {
          'code': 'FIRST ORDER',
          'title': 'save 50% of your first order',
          'subtitle': 'city coupon',
          'discount_type': 'percent',
          'discount_percentage': 50,
          'discount_amount': 600,
          'original_amount': 1200,
          'final_amount': 600,
        },
      },
    );

    final repo = CheckoutRepositoryImpl(apiClient: fakeClient);
    final result = await repo.applyCouponDetails(
      code: 'FIRST ORDER',
      cartTotal: 1200,
      city: 'Lucknow',
    );

    expect(fakeClient.lastPath, equals(ApiEndpoints.applyCoupon));
    expect(fakeClient.lastBody?['coupon_code'], equals('FIRST ORDER'));
    expect(fakeClient.lastBody?['cart_total'], equals(1200));
    expect(fakeClient.lastBody?['city'], equals('Lucknow'));

    expect(result.success, isTrue);
    expect(result.message, equals('Coupon applied successfully'));
    expect(result.code, equals('FIRST ORDER'));
    expect(result.discountPercentage, equals(50.0));
    expect(result.discountAmount, equals(600.0));
    expect(result.finalAmount, equals(600.0));
  });

  test('applyCouponDetails handles invalid coupon error response', () async {
    final fakeClient = _FakeCouponApiClient(
      responseToReturn: {
        'success': false,
        'message': 'Coupon expired or invalid',
      },
    );

    final repo = CheckoutRepositoryImpl(apiClient: fakeClient);
    final result = await repo.applyCouponDetails(
      code: 'INVALID100',
      cartTotal: 500,
    );

    expect(result.success, isFalse);
    expect(result.message, equals('Coupon expired or invalid'));
    expect(result.discountAmount, equals(0.0));
  });

  testWidgets('BookingSummaryPage applies coupon via API and updates bill details', (tester) async {
    final fakeClient = _FakeCouponApiClient(
      responseToReturn: {
        'success': true,
        'order_id': 'PRD-1001',
        'message': 'Coupon applied successfully',
        'coupon': {
          'code': 'FIRST ORDER',
          'title': 'save 50% of your first order',
          'subtitle': 'city coupon',
          'discount_type': 'percent',
          'discount_percentage': 50,
          'discount_amount': 600,
          'original_amount': 1200,
          'final_amount': 600,
        },
      },
    );

    final repo = CheckoutRepositoryImpl(apiClient: fakeClient);

    const draft = BookingDraft(
      serviceId: 1,
      serviceName: 'THREADING – FOREHEAD',
      image: null,
      durationMinutes: 30,
      price: 1200,
      beauticianName: 'Suman Rao',
      beauticianRole: 'Senior Stylist',
      beauticianRating: 4.8,
      address: 'House 45, Gomti Nagar, Lucknow',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BookingSummaryPage(draft: draft, repository: repo),
      ),
    );

    await tester.pumpAndSettle();

    // Verify initial state
    expect(find.text('Bill Details'), findsOneWidget);
    expect(find.text('Enter coupon code (e.g. FIRST ORDER)...'), findsOneWidget);

    // Enter coupon code
    await tester.enterText(find.byType(TextField), 'FIRST ORDER');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    // Verify applied coupon state
    expect(find.text('FIRST ORDER Applied'), findsOneWidget);
    expect(find.text('save 50% of your first order'), findsOneWidget);
    expect(find.text('- ₹600'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);

    // Tap Remove
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    // Verify reset
    expect(find.text('FIRST ORDER Applied'), findsNothing);
    expect(find.text('- ₹0'), findsOneWidget);
  });

  test('OffersRepositoryImpl fetches coupons from GET /api/v1/coupons', () async {
    final fakeClient = _FakeCouponApiClient(
      responseToReturn: {
        'success': true,
        'count': 2,
        'coupons': [
          {
            'id': 8,
            'code': 'FIRST ORDER',
            'title': 'save 50% of your first order',
            'subtitle': 'city coupon',
            'min_order_amount': 1000,
            'max_discount_amount': 1000,
            'is_applicable': true,
          },
          {
            'id': 9,
            'code': 'SECOND ORDER',
            'title': 'save 30% of your Second order',
            'subtitle': 'city coupon',
            'min_order_amount': 300,
            'max_discount_amount': null,
            'is_applicable': true,
          },
        ],
      },
    );

    final offers = await OffersRepositoryImpl(apiClient: fakeClient).getOffers(
      city: 'Lucknow',
    );

    expect(fakeClient.lastPath, '/api/v1/coupons');
    expect(offers.coupons.length, 2);
    expect(offers.coupons.first.code, 'FIRST ORDER');
    expect(offers.coupons.first.title, 'save 50% of your first order');
    expect(offers.coupons.first.condition, contains('Min order ₹1000'));
    expect(offers.coupons[1].code, 'SECOND ORDER');
  });

  testWidgets('CartPage applies coupon directly via API and updates cart total', (
    tester,
  ) async {
    final fakeClient = _FakeCouponApiClient(
      responseToReturn: {
        'success': true,
        'order_id': 'PRD-1001',
        'message': 'Coupon applied successfully',
        'coupon': {
          'code': 'FIRST ORDER',
          'title': 'save 50% of your first order',
          'discount_amount': 600,
          'original_amount': 1200,
          'final_amount': 600,
        },
        'items': [
          {
            'id': 1,
            'item_id': 10,
            'item_type': 'product',
            'quantity': 1,
            'name': 'Testing Product',
            'price': 1200,
            'size': 'Standard',
          },
        ],
      },
    );

    AuthSession.setSession(authToken: 'test-token', user: {'city': 'Lucknow'});
    addTearDown(AuthSession.clear);

    final cartRepo = CartRepositoryImpl(apiClient: fakeClient);
    final checkoutRepo = CheckoutRepositoryImpl(apiClient: fakeClient);
    final profileRepo = ProfileRepositoryImpl(apiClient: fakeClient);
    final cubit = CartCubit(
      GetCartItems(cartRepo),
      AddToCart(cartRepo),
      UpdateCartQuantity(cartRepo),
      RemoveFromCart(cartRepo),
      ClearCart(cartRepo),
      profileRepository: profileRepo,
      applyCoupon: ApplyCoupon(checkoutRepo),
    );
    await cubit.load();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider.value(value: cubit, child: const CartPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Enter coupon code (e.g. FIRST ORDER)...'), findsOneWidget);
    expect(find.text('View Available Coupons'), findsOneWidget);
    expect(find.text('Place Order — ₹1,200'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'FIRST ORDER');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(fakeClient.lastPath, ApiEndpoints.applyCoupon);
    expect(find.text('FIRST ORDER Applied'), findsOneWidget);
    expect(find.text('Coupon Discount'), findsOneWidget);
    expect(find.text('-₹600'), findsOneWidget);
    expect(find.text('Place Order — ₹600'), findsOneWidget);

    await checkoutRepo.placeOrder(
      items: cubit.state.items,
      address: 'Baljit nagar',
      total: 600,
      fromCart: true,
      couponCode: cubit.state.couponCode,
    );
    expect(fakeClient.lastPath, ApiEndpoints.orders);
    expect(fakeClient.lastBody?['coupon_code'], 'FIRST ORDER');

    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(find.text('FIRST ORDER Applied'), findsNothing);
    expect(find.text('Place Order — ₹1,200'), findsOneWidget);
  });
}
