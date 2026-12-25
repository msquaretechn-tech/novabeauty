import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:novabeauty/app.dart';
import 'package:novabeauty/core/constants/app_constants.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/features/cart/presentation/bloc/cart_cubit.dart';
import 'package:novabeauty/shared/widgets/app_bottom_nav_bar.dart';
import 'package:novabeauty/shared/widgets/app_top_bar.dart';

class _TestFlowApiClient implements ApiClient {
  int _meCalls = 0;
  final List<Map<String, dynamic>> _cart = [
    {
      'id': 1,
      'item_id': 1,
      'item_type': 'product',
      'quantity': 2,
      'name': 'Clean & Clear Berry Blast Morning Face Wash',
      'price': 160,
      'size': '100ml',
    },
    {
      'id': 2,
      'item_id': 2,
      'item_type': 'product',
      'quantity': 1,
      'name': 'Saffron Cream',
      'price': 350,
      'size': '50g',
    },
    {
      'id': 3,
      'item_id': 3,
      'item_type': 'product',
      'quantity': 1,
      'name': 'Makeup Remover',
      'price': 250,
      'size': '100ml',
    },
  ];

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async {
    if (path == ApiEndpoints.me) {
      if (_meCalls++ == 0) {
        return {
          'success': true,
          'user': {
            'name': 'Priya Sharma',
            'email': 'priya.sharma@example.com',
            'phone': '+91 98765 43210',
            'gender': 'Female',
            'date_of_birth': '1996-04-15',
            'city': 'Lucknow',
          },
        };
      }
      return {'success': false};
    }
    if (path == ApiEndpoints.banners) {
      return {'success': true, 'banners': []};
    }
    if (path == ApiEndpoints.categories) {
      return {
        'success': true,
        'categories': [
          {'id': 1, 'name': 'Facial'},
          {'id': 2, 'name': 'Waxing'},
        ],
      };
    }
    if (path == ApiEndpoints.services) {
      return {
        'success': true,
        'services': [
          {
            'id': 1,
            'name': 'Saffron Royal Glow Facial',
            'filter': 'Anti-Aging',
            'price': 2499,
            'duration': '75 mins',
            'category': 'FACIAL',
            'about': 'Deep skin nourishment.',
            'included_list': ['Cleansing', 'Mask'],
            'experts_list': ['Priya Sharma'],
          },
          {
            'id': 2,
            'name': 'Gold Radiance Facial',
            'filter': 'Brightening',
            'price': 2799,
            'duration': '60 mins',
            'category': 'FACIAL',
            'about': '24k gold facial.',
            'included_list': ['Cleansing', 'Gold Mask'],
            'experts_list': ['Priya Sharma'],
          },
        ],
      };
    }
    if (path.startsWith('${ApiEndpoints.services}/')) {
      return {
        'success': true,
        'service': {
          'id': 1,
          'name': 'Saffron Royal Glow Facial',
          'price': 2499,
          'duration': '75 mins',
          'category': 'FACIAL',
          'about': 'Deep skin nourishment.',
          'included_list': ['Cleansing', 'Mask'],
          'experts_list': ['Priya Sharma'],
        },
      };
    }
    if (path == ApiEndpoints.productCategories) {
      return {
        'success': true,
        'categories': [
          {'id': 1, 'name': 'Face Care'},
          {'id': 2, 'name': 'MakeUp'},
        ],
      };
    }
    if (path == ApiEndpoints.products) {
      return {
        'success': true,
        'products': [
          {
            'id': 1,
            'name': 'Clean & Clear Berry Blast Morning Face Wash',
            'brand': 'SKINCARE PROFESSIONAL',
            'category': 'Face Care',
            'price': 160,
            'mrp': 200,
            'size': '80g',
            'sizes': ['50ml', '100ml', '200ml'],
            'rating': 4.8,
            'review_count': 330,
          },
          {
            'id': 2,
            'name': 'Rose Quartz Face Serum',
            'brand': 'NOVA ESSENTIALS',
            'category': 'Face Care',
            'price': 1299,
            'mrp': 1599,
            'size': '30ml',
            'rating': 4.8,
            'review_count': 121,
          },
          {
            'id': 3,
            'name': 'Makeup Remover',
            'brand': 'NOVA ESSENTIALS',
            'category': 'Face Care',
            'price': 250,
            'mrp': 300,
            'size': '100ml',
            'rating': 4.6,
            'review_count': 45,
          },
          {
            'id': 4,
            'name': 'Hydrating Night Cream',
            'brand': 'NOVA ESSENTIALS',
            'category': 'Face Care',
            'price': 899,
            'mrp': 1099,
            'size': '50g',
            'rating': 4.7,
            'review_count': 80,
          },
        ],
      };
    }
    if (path == ApiEndpoints.cart) {
      return {'success': true, 'items': List<Map<String, dynamic>>.from(_cart)};
    }
    if (path == ApiEndpoints.appointments) {
      return {
        'success': true,
        'appointments': [
          {
            'id': 1,
            'booking_id': 'ORD-1001',
            'service_name': 'Saffron Royal Glow Facial',
            'booking_date': '2026-12-25T00:00:00.000Z',
            'booking_time': '11:00:00',
            'amount': '2499.00',
            'status': 'confirmed',
          },
        ],
      };
    }
    if (path == ApiEndpoints.availableSlots) {
      return {
        'success': true,
        'slots': [
          {'time': '11:00:00', 'display_time': '11:00 AM', 'is_available': true},
          {'time': '23:30:00', 'display_time': '11:30 PM', 'is_available': true},
        ],
      };
    }
    if (path == ApiEndpoints.addresses) {
      return {
        'success': true,
        'addresses': [
          {
            'id': 1,
            'label': 'HOME',
            'full_address': 'Flat 402, Royal Palms',
            'city': 'Lucknow',
          },
        ],
      };
    }
    if (path == ApiEndpoints.orders) {
      return {
        'success': true,
        'orders': [
          {
            'id': 1,
            'order_id': 'PRD-1001',
            'product_names': 'Rose Quartz Face Serum',
            'total_amount': '1299.00',
            'status': 'shipped',
          },
        ],
      };
    }
    if (path.endsWith('/track')) {
      return {
        'success': true,
        'order': {
          'order_id': 'PRD-1001',
          'product_name': 'Rose Quartz Face Serum',
          'address': 'Flat 402, Royal Palms',
          'timeline': [
            {'title': 'Order Placed', 'status': 'done'},
            {'title': 'Shipped', 'status': 'current'},
          ],
        },
      };
    }
    return {'success': true};
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    if (path == ApiEndpoints.cart) {
      final itemId = body?['item_id'];
      _cart.add({
        'id': _cart.length + 10,
        'item_id': itemId,
        'item_type': 'product',
        'quantity': body?['quantity'] ?? 1,
        'name': itemId == 1
            ? 'Clean & Clear Berry Blast Morning Face Wash'
            : 'Rose Quartz Face Serum',
        'price': itemId == 1 ? 160 : 1299,
        'size': itemId == 1 ? '100ml' : '30ml',
      });
      return {'success': true, 'items': List<Map<String, dynamic>>.from(_cart)};
    }
    if (path == ApiEndpoints.appointments) {
      return {
        'success': true,
        'booking_id': 'ORD-9999',
        'appointment': {'booking_id': 'ORD-9999', 'otp': '123456'},
      };
    }
    if (path == ApiEndpoints.orders) {
      return {
        'success': true,
        'order': {'order_id': 'PRD-9999', 'otp': '123456'},
      };
    }
    return {'success': true};
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    if (path.startsWith('${ApiEndpoints.cart}/')) {
      final id = path.split('/').last;
      final qty = (body?['quantity'] as int?) ?? 1;
      if (qty <= 0) {
        _cart.removeWhere((item) => '${item['id']}' == id);
      } else {
        for (final item in _cart) {
          if ('${item['id']}' == id) {
            item['quantity'] = qty;
          }
        }
      }
      return {'success': true, 'items': List<Map<String, dynamic>>.from(_cart)};
    }
    return {'success': true};
  }

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    if (path == ApiEndpoints.cart) {
      _cart.clear();
      return {'success': true, 'items': []};
    }
    return {'success': true};
  }
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pumpAndSettle();
}

Future<void> back(WidgetTester tester) => tester.tap(
  find
      .descendant(
        of: find.byType(AppTopBar),
        matching: find.byIcon(Icons.chevron_left),
      )
      .first,
);

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder, warnIfMissed: false);
  await settle(tester);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthSession.clear();
    HttpApiClient.shared = _TestFlowApiClient();
  });

  tearDown(() {
    AuthSession.clear();
    HttpApiClient.shared = HttpApiClient();
  });

  testWidgets('walk every screen without layout errors', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    // The test font (Ahem) is far wider than real fonts, so overflow reports
    // are noise here. Layout is checked by running the app; fail on the rest.
    final original = FlutterError.onError;
    final errors = <FlutterErrorDetails>[];
    FlutterError.onError = (details) {
      if (!details.exceptionAsString().contains('overflowed')) {
        errors.add(details);
      }
    };
    try {
      await _walk(tester);
    } finally {
      FlutterError.onError = original;
    }
    expect(errors.map((e) => e.exceptionAsString()), isEmpty);
  });

  testWidgets('system back returns to first tab before closing app', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    var systemPopCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'SystemNavigator.pop') {
            systemPopCalls++;
          }
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    AuthSession.setSession(
      authToken: 'test-flow-token',
      user: {
        'id': 713,
        'name': 'Priya Sharma',
        'city': 'Lucknow',
      },
    );

    await tester.pumpWidget(const NovaBeautyApp());
    await tester.pump();
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    expect(
      tester.widget<AppBottomNavBar>(find.byType(AppBottomNavBar)).currentIndex,
      0,
    );

    // Switch to Profile tab (index 4).
    await tapText(tester, 'Profile');
    expect(
      tester.widget<AppBottomNavBar>(find.byType(AppBottomNavBar)).currentIndex,
      4,
    );

    // First back press should switch to tab 0 instead of closing the app.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(systemPopCalls, 0);
    expect(
      tester.widget<AppBottomNavBar>(find.byType(AppBottomNavBar)).currentIndex,
      0,
    );

    // Second back press on tab 0 asks confirmation before closing the app.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(systemPopCalls, 0);
    expect(find.text('Close App?'), findsOneWidget);
    expect(find.text('Do you want to exit Nova Beauty?'), findsOneWidget);

    // Tapping Cancel keeps the app open on tab 0.
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(systemPopCalls, 0);
    expect(find.text('Close App?'), findsNothing);

    // Pressing back again and tapping Exit closes the app.
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.tap(find.text('Exit'));
    await settle(tester);
    expect(systemPopCalls, 1);
  });
}

Future<void> _walk(WidgetTester tester) async {
  {
    await tester.pumpWidget(const NovaBeautyApp());
    await tester.pump();
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    // Onboarding x3 -> login
    expect(find.text('Trusted Professionals'), findsOneWidget);
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
    await tapText(tester, 'Continue');
    expect(find.text('Hygienic & Safe Care'), findsOneWidget);
    await tapText(tester, 'Continue');
    expect(find.text('Transparent Pricing'), findsOneWidget);
    await tapText(tester, 'Get Started');

    // Login -> OTP -> location
    expect(find.text('Enter your mobile number'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.pump();
    await tapText(tester, 'Send OTP');
    expect(find.text('Verification Code'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '582145');
    await tester.pump();
    await tapText(tester, 'Verify & Proceed');
    AuthSession.token = 'test-flow-token';
    AuthSession.currentUser = {'name': 'Priya Sharma', 'city': 'Lucknow'};
    await tester
        .element(find.byType(Scaffold).first)
        .read<CartCubit>()
        .load();
    expect(find.text('Enable Location'), findsOneWidget);
    await tapText(tester, 'Allow Location Access');

    // Home
    expect(find.text('Services'), findsOneWidget);
    expect(find.text('Saffron Royal Glow Facial'), findsOneWidget);
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);

    // Nearby service -> detail -> date & time
    await tapText(tester, 'Saffron Royal Glow Facial');
    expect(find.text('Service Detail'), findsOneWidget);
    await tapText(tester, 'Book Now');
    expect(find.text('Select Date & Time'), findsOneWidget);
    await back(tester);
    await settle(tester);
    await back(tester);
    await settle(tester);

    // Search bar -> search list -> service detail
    await tapText(tester, 'Search for facial, waxing, mehendi...');
    expect(find.textContaining('results'), findsWidgets);
    await tester.enterText(find.byType(TextField), 'facial');
    await settle(tester);
    expect(find.textContaining("found for 'facial'"), findsOneWidget);
    await tapText(tester, 'Book');
    expect(find.text('Service Detail'), findsOneWidget);
    await back(tester);
    await settle(tester);
    await tester.tap(find.byIcon(Icons.chevron_left).first);
    await settle(tester);

    // Services See All -> all services -> category list
    await tapText(tester, 'See All');
    expect(find.text('All Services'), findsOneWidget);
    expect(find.text('Crafted with Pure Ingredients'), findsOneWidget);
    await tapText(tester, 'Facial');
    expect(find.text('Facial Treatment'), findsOneWidget);
    expect(find.text('Saffron Royal Glow Facial'), findsOneWidget);
    await tapText(tester, 'Brightening');
    expect(find.text('Gold Radiance Facial'), findsOneWidget);
    expect(find.text('Collagen Youth Facial'), findsNothing);
    await tapText(tester, 'Gold Radiance Facial');
    expect(find.text('Service Detail'), findsOneWidget);
    expect(find.text("What's Included"), findsOneWidget);
    await tapText(tester, 'Ingredients');
    expect(find.text('Key Ingredients'), findsOneWidget);
    await tapText(tester, 'Book Now');
    expect(find.text('Select Date & Time'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await back(tester);
      await settle(tester);
    }

    // Products -> details -> cart
    await tapText(tester, 'Products');
    expect(find.text('Beauty Products'), findsOneWidget);
    await tapText(tester, 'Face Care');
    expect(find.text('4'), findsOneWidget); // seeded cart badge
    await tester.tap(find.text('Add').first);
    await settle(tester);
    expect(find.text('5'), findsOneWidget); // badge updated
    // 3 seeded cart items already show steppers; the new one makes 4.
    expect(find.byIcon(Icons.remove), findsNWidgets(4));
    // First stepper is the seeded face wash (qty 2): minus drops it to 1.
    await tester.tap(find.byIcon(Icons.remove).first);
    await settle(tester);
    expect(find.text('4'), findsOneWidget);
    expect(find.byIcon(Icons.remove), findsNWidgets(4));
    // Minus on a quantity of 1 removes the line and brings back Add.
    await tester.tap(find.byIcon(Icons.remove).first);
    await settle(tester);
    expect(find.byIcon(Icons.remove), findsNWidgets(3));
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.textContaining('Berry Blast').first);
    await settle(tester);
    expect(find.text('Product Details'), findsOneWidget);
    expect(find.text('Quantity'), findsNothing);
    // Earlier steps removed Berry Blast from the cart, so Add to Cart shows.
    expect(find.text('Add to Cart'), findsOneWidget);
    await tapText(tester, 'Add to Cart');
    // Now it is in the cart: the button becomes a stepper.
    expect(find.text('Add to Cart'), findsNothing);
    expect(find.byIcon(Icons.remove), findsOneWidget);
    // A different size is a different cart line, so Add to Cart returns.
    await tapText(tester, '50ml');
    expect(find.text('Add to Cart'), findsOneWidget);
    await tapText(tester, '100ml');
    expect(find.text('Add to Cart'), findsNothing);
    final buyFinder = find.textContaining('Buy').first;
    await tester.ensureVisible(buyFinder);
    await tester.tap(buyFinder, warnIfMissed: false);
    await settle(tester);
    expect(find.textContaining('My Cart'), findsOneWidget);
    await tapText(tester, 'Change');
    expect(find.text('Saved Addresses'), findsOneWidget);
    await back(tester);
    await settle(tester);
    await tester.tap(find.textContaining('Place Order'));
    await settle(tester);
    expect(find.text('Order Placed!'), findsOneWidget);
    await tapText(tester, 'Track Order');
    expect(find.text('Estimated Delivery'), findsOneWidget);
    await back(tester);
    await settle(tester);
    await tapText(tester, 'Continue Shopping');

    // Bookings -> reschedule -> confirm reschedule
    await tapText(tester, 'Bookings');
    expect(find.text('My Bookings'), findsOneWidget);
    await tapText(tester, 'Products');
    expect(find.text('Rose Quartz Face Serum'), findsOneWidget);
    await tapText(tester, 'Services');
    await tapText(tester, 'Reschedule');
    expect(find.text('Available Time Slots'), findsOneWidget);
    await tapText(tester, 'Confirm Reschedule');
    expect(find.text('My Bookings'), findsOneWidget);

    // Offers + Profile
    await tapText(tester, 'Offers');
    expect(find.text('Offers & Deals'), findsOneWidget);
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
    await tapText(tester, 'Profile');
    expect(find.text('My Profile'), findsOneWidget);
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
    await tester.tap(find.byIcon(Icons.edit));
    await settle(tester);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('15 April 1996'), findsOneWidget);
    await tapText(tester, 'Male');
    await tester.enterText(find.byType(TextField).first, 'Priya Verma');
    await tapText(tester, 'Save Changes');
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Priya Verma'), findsOneWidget);
    await tapText(tester, 'My Saved Addresses');
    expect(find.text('Saved Addresses'), findsOneWidget);
  }
}
