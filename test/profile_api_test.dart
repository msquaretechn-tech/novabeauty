import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:novabeauty/features/auth/domain/usecases/logout.dart';
import 'package:novabeauty/features/auth/domain/usecases/send_otp.dart';
import 'package:novabeauty/features/auth/domain/usecases/verify_otp.dart';
import 'package:novabeauty/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:novabeauty/features/home/data/repositories/home_repository_impl.dart';
import 'package:novabeauty/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:novabeauty/features/cart/domain/usecases/cart_usecases.dart';
import 'package:novabeauty/features/cart/presentation/bloc/cart_cubit.dart';
import 'package:novabeauty/features/home/presentation/pages/home_page.dart';
import 'package:novabeauty/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:novabeauty/features/profile/domain/entities/address.dart';
import 'package:novabeauty/features/profile/presentation/pages/addresses_page.dart';
import 'package:novabeauty/features/profile/presentation/pages/profile_page.dart';

class MockProfileApiClient implements ApiClient {
  final Future<Map<String, dynamic>> Function(String path, Map<String, String>? headers)? onGet;
  final Future<Map<String, dynamic>> Function(String path, Map<String, dynamic>? body, Map<String, String>? headers)? onPost;
  final Future<Map<String, dynamic>> Function(String path, Map<String, dynamic>? body, Map<String, String>? headers)? onPut;
  final Future<Map<String, dynamic>> Function(String path, Map<String, dynamic>? body, Map<String, String>? headers)? onDelete;

  MockProfileApiClient({
    this.onGet,
    this.onPost,
    this.onPut,
    this.onDelete,
  });

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async => onGet != null ? onGet!(path, headers) : {};

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => onPost != null ? onPost!(path, body, headers) : {};

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => onPut != null ? onPut!(path, body, headers) : {};

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => onDelete != null ? onDelete!(path, body, headers) : {};
}

void main() {
  test('ProfileRepository fetches user profile from /api/v1/auth/me and parses fields', () async {
    final mockClient = MockProfileApiClient(
      onGet: (path, headers) async {
        expect(path, ApiEndpoints.me);
        expect(headers?['Authorization'], 'Bearer test_jwt_token_456');
        return {
          'success': true,
          'user': {
            'id': 713,
            'name': 'Priya Sharma',
            'email': 'priya.sharma@example.com',
            'phone': '9876543210',
            'city': 'Delhi',
            'role': 'customer',
            'status': 'active',
            'wallet_balance': '0.00',
            'created_at': '2026-11-11T06:20:37.000Z',
          },
        };
      },
    );

    AuthSession.setSession(authToken: 'test_jwt_token_456');

    final repo = ProfileRepositoryImpl(apiClient: mockClient);
    final profile = await repo.getProfile();

    expect(profile.user.id, 713);
    expect(profile.user.name, 'Priya Sharma');
    expect(profile.user.email, 'priya.sharma@example.com');
    expect(profile.user.phone, '9876543210');
    expect(profile.user.city, 'Delhi');
    expect(profile.user.role, 'customer');
    expect(profile.user.status, 'active');
    expect(profile.user.walletBalance, '0.00');
    expect(profile.walletBalance, 0.0);
  });

  test('AuthRepository logout calls /api/v1/auth/logout and clears session', () async {
    bool logoutCalled = false;
    final mockClient = MockProfileApiClient(
      onPost: (path, body, headers) async {
        if (path == ApiEndpoints.logout) {
          logoutCalled = true;
          expect(headers?['Authorization'], 'Bearer active_logout_token');
          return {
            'success': true,
            'message': 'Logged out successfully',
          };
        }
        return {};
      },
    );

    AuthSession.setSession(authToken: 'active_logout_token');
    expect(AuthSession.isAuthenticated, isTrue);

    final repo = AuthRepositoryImpl(apiClient: mockClient);
    final res = await repo.logout();

    expect(logoutCalled, isTrue);
    expect(res['success'], isTrue);
    expect(res['message'], 'Logged out successfully');
    expect(AuthSession.isAuthenticated, isFalse);
    expect(AuthSession.token, isNull);
  });

  test('ProfileRepository fetches addresses from /api/v1/user/addresses and adds a new address', () async {
    final mockClient = MockProfileApiClient(
      onGet: (path, headers) async {
        if (path == ApiEndpoints.addresses) {
          return {
            'success': true,
            'count': 1,
            'addresses': [
              {
                'id': 577,
                'user_id': 713,
                'full_address': 'Flat 402, Royal Palms, Gomti Nagar',
                'city': 'Lucknow',
                'landmark': 'Near City Mall',
                'lat': '26.84670000',
                'lng': '80.94620000',
                'label': 'Home',
                'created_at': '2026-11-13T11:34:48.000Z',
              }
            ],
          };
        }
        return {};
      },
      onPost: (path, body, headers) async {
        if (path == ApiEndpoints.addresses) {
          expect(body?['city'], 'Lucknow');
          expect(body?['landmark'], 'Near City Mall');
          return {
            'success': true,
            'message': 'Address added successfully',
            'address': {
              'id': 578,
              'user_id': 713,
              'full_address': body?['full_address'],
              'city': body?['city'],
              'landmark': body?['landmark'],
              'lat': '${body?['lat']}',
              'lng': '${body?['lng']}',
              'label': body?['label'],
            },
          };
        }
        return {};
      },
    );

    final repo = ProfileRepositoryImpl(apiClient: mockClient);

    // Test GET addresses
    final addresses = await repo.getAddresses();
    expect(addresses.length, 1);
    expect(addresses.first.id, '577');
    expect(addresses.first.city, 'Lucknow');
    expect(addresses.first.landmark, 'Near City Mall');
    expect(addresses.first.label, 'HOME');

    // Test POST addAddress
    final updated = await repo.addAddress(
      fullAddress: 'Flat 501, Pine Towers',
      city: 'Lucknow',
      landmark: 'Near City Mall',
      label: 'Office',
    );

    expect(updated.length, 2);
    expect(updated.first.id, '578');
    expect(updated.first.label, 'OFFICE');
  });

  testWidgets('AddressesPage shows + Add New Address and renders address card with city and landmark', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(bottom: 48 * 3);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48 * 3);
    addTearDown(tester.view.reset);

    final mockClient = MockProfileApiClient(
      onGet: (path, headers) async {
        return {
          'success': true,
          'count': 1,
          'addresses': [
            {
              'id': 577,
              'user_id': 713,
              'full_address': 'Flat 402, Royal Palms, Gomti Nagar',
              'city': 'Lucknow',
              'landmark': 'Near City Mall',
              'label': 'Home',
            }
          ],
        };
      },
      onPost: (path, body, headers) async => {
        'success': true,
        'address': {
          'id': 579,
          'full_address': body?['full_address'],
          'city': body?['city'],
          'landmark': body?['landmark'],
          'label': body?['label'],
        },
      },
    );

    ProfileRepositoryImpl.shared = ProfileRepositoryImpl(apiClient: mockClient);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const AddressesPage(),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('+ Add New Address'), findsOneWidget);
    expect(
      find.text('Flat 402, Royal Palms, Gomti Nagar, Near City Mall, Lucknow'),
      findsNWidgets(2),
    );
    expect(find.byIcon(Icons.check_circle), findsOneWidget);

    // Tap + Add New Address to open bottom sheet
    await tester.tap(find.text('+ Add New Address'));
    await tester.pumpAndSettle();

    expect(find.text('Add New Address'), findsOneWidget);
    expect(find.text('Save Address'), findsOneWidget);
    expect(
      tester.getBottomLeft(find.text('Save Address')).dy,
      lessThanOrEqualTo(844 - 48),
    );

    // Close bottom sheet
    Navigator.of(tester.element(find.text('Add New Address'))).pop();
    await tester.pumpAndSettle();

    // Verify Edit button exists and opens Edit Address sheet
    expect(find.text('Edit'), findsWidgets);
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();

    expect(find.text('Edit Address'), findsOneWidget);
    expect(find.text('Update Address'), findsOneWidget);

    // Close edit sheet
    Navigator.of(tester.element(find.text('Edit Address'))).pop();
    await tester.pumpAndSettle();

    // Verify Delete button opens confirmation dialog
    expect(find.text('Delete'), findsWidgets);
    await tester.tap(find.text('Delete').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('Are you sure you want to delete'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    // Cancel deletion
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  test('ProfileRepository updates address with PUT and deletes with DELETE', () async {
    bool putCalled = false;
    bool deleteCalled = false;

    final mockClient = MockProfileApiClient(
      onGet: (path, headers) async => {
        'success': true,
        'count': 1,
        'addresses': [
          {
            'id': 577,
            'user_id': 713,
            'full_address': 'Flat 402, Royal Palms, Gomti Nagar',
            'city': 'Lucknow',
            'landmark': 'Near City Mall',
            'lat': '26.84670000',
            'lng': '80.94620000',
            'label': 'Home',
          }
        ],
      },
      onPut: (path, body, headers) async {
        expect(path, ApiEndpoints.addressById(577));
        expect(body?['full_address'], 'Flat 402, Royal Palms, Gomti Nagar, Phase 2');
        expect(body?['landmark'], 'Opposite City Mall');
        putCalled = true;
        return {
          'success': true,
          'message': 'Address updated successfully',
          'address': {
            'id': 577,
            'user_id': 713,
            'full_address': body?['full_address'],
            'city': body?['city'],
            'landmark': body?['landmark'],
            'lat': '26.84670000',
            'lng': '80.94620000',
            'label': body?['label'],
          },
        };
      },
      onDelete: (path, body, headers) async {
        expect(path, ApiEndpoints.addressById(577));
        deleteCalled = true;
        return {
          'success': true,
          'message': 'Address deleted successfully',
        };
      },
    );

    final repo = ProfileRepositoryImpl(apiClient: mockClient);
    final initial = await repo.getAddresses();
    expect(initial.first.line, 'Flat 402, Royal Palms, Gomti Nagar');

    // Update
    final updatedList = await repo.updateAddress(
      id: '577',
      fullAddress: 'Flat 402, Royal Palms, Gomti Nagar, Phase 2',
      city: 'Lucknow',
      landmark: 'Opposite City Mall',
      label: 'Home',
    );
    expect(putCalled, isTrue);
    expect(updatedList.first.line, 'Flat 402, Royal Palms, Gomti Nagar, Phase 2');
    expect(updatedList.first.landmark, 'Opposite City Mall');

    // Delete
    final remaining = await repo.deleteAddress('577');
    expect(deleteCalled, isTrue);
    expect(remaining.isEmpty, isTrue);
  });

  test('Address.formattedFullAddress composes full address without duplicating city or Near prefix', () {
    const addr1 = Address(
      id: '1',
      label: 'HOME',
      name: 'Priya',
      line: '6/2, Block Dlf, Najafgarh Industrial Area, New Delhi, Delhi 110015, India',
      phone: '9876543210',
      city: 'New Delhi',
    );
    expect(
      addr1.formattedFullAddress,
      '6/2, Block Dlf, Najafgarh Industrial Area, New Delhi, Delhi 110015, India',
    );

    const addr2 = Address(
      id: '2',
      label: 'OFFICE',
      name: 'Priya',
      line: 'Flat 402, Royal Palms, Gomti Nagar',
      phone: '9876543210',
      landmark: 'Near City Mall',
      city: 'Lucknow',
    );
    expect(
      addr2.formattedFullAddress,
      'Flat 402, Royal Palms, Gomti Nagar, Near City Mall, Lucknow',
    );
  });

  testWidgets('ProfilePage renders user details from profile', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final mockClient = MockProfileApiClient(
      onGet: (path, headers) async {
        return {
          'success': true,
          'user': {
            'id': 713,
            'name': 'Priya Sharma',
            'email': 'priya.sharma@example.com',
            'phone': '9876543210',
            'city': 'Delhi',
            'role': 'customer',
            'status': 'active',
            'wallet_balance': '0.00',
          },
        };
      },
    );

    ProfileRepositoryImpl.shared = ProfileRepositoryImpl(apiClient: mockClient);

    final authRepo = AuthRepositoryImpl(apiClient: mockClient);

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AuthCubit(
          SendOtp(authRepo),
          VerifyOtp(authRepo),
          null,
          Logout(authRepo),
        ),
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ProfilePage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Priya Sharma'), findsOneWidget);
    expect(find.textContaining('Delhi'), findsNothing);
    expect(find.textContaining('priya.sharma@example.com'), findsOneWidget);
    expect(find.text('Nova Wallet'), findsOneWidget);
    expect(find.text('About Nova Beauty'), findsOneWidget);
    expect(find.text('Contact Us'), findsOneWidget);
    expect(find.text('Franchise'), findsNothing);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Terms & Conditions'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);
  });

  testWidgets('HomePage location pill opens Saved Addresses sheet instead of operational city', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final mockClient = MockProfileApiClient(
      onGet: (path, headers) async {
        if (path == ApiEndpoints.addresses) {
          return {
            'success': true,
            'count': 2,
            'addresses': [
              {
                'id': 1,
                'full_address': '6/2, Block Dlf, Najafgarh Industrial Area, New Delhi, Delhi 110015, India',
                'city': 'New Delhi',
                'label': 'Home',
                'is_default': true,
              },
              {
                'id': 2,
                'full_address': 'Flat 402, Royal Palms, Gomti Nagar',
                'city': 'Lucknow',
                'landmark': 'City Mall',
                'label': 'Office',
              },
            ],
          };
        }
        if (path == ApiEndpoints.categories) {
          return {
            'success': true,
            'categories': [
              for (int i = 1; i <= 6; i++)
                {'id': i, 'name': 'Category $i'},
            ],
          };
        }
        if (path == ApiEndpoints.services) {
          return {
            'success': true,
            'services': [
              for (int i = 1; i <= 4; i++)
                {
                  'id': i,
                  'name': 'Service $i',
                  'price': 999,
                  'duration': '45 mins',
                  'rating': 4.8,
                  'review_count': 12,
                },
            ],
          };
        }
        return {'success': true};
      },
    );

    AuthSession.setSession(
      authToken: 'test_token_home',
      user: {'name': 'Priya Sharma', 'city': 'New Delhi'},
    );
    addTearDown(() {
      AuthSession.token = null;
      AuthSession.currentUser = null;
    });

    ProfileRepositoryImpl.shared = ProfileRepositoryImpl(apiClient: mockClient);
    final homeRepo = HomeRepositoryImpl(apiClient: mockClient);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider(
          create: (_) {
            final r = CartRepositoryImpl(apiClient: mockClient);
            return CartCubit(GetCartItems(r), AddToCart(r), UpdateCartQuantity(r), RemoveFromCart(r), ClearCart(r));
          },
          child: HomePage(homeRepository: homeRepo),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    final pillText = find.text(
      '6/2, Block Dlf, Najafgarh Industrial Area, New Delhi, Delhi 110015, India',
    );
    expect(pillText, findsNWidgets(2));

    // Verify top header transitions to pinned white/dark-text bar when scrolled
    final initialTitleStyle = tester.widget<Text>(pillText.first).style;
    expect(initialTitleStyle?.color, Colors.white);
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -350));
    await tester.pumpAndSettle();

    expect(pillText, findsNWidgets(2));
    expect(tester.getTopLeft(find.byIcon(Icons.search)).dy, lessThan(160));
    final scrolledTitleStyle = tester.widget<Text>(pillText.first).style;
    expect(scrolledTitleStyle?.color, isNot(Colors.white));
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);

    expect(find.text('Clear Skin For Sharper Look'), findsOneWidget);
    expect(find.text('Korean HydraGlo Facial'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -280));
    await tester.pumpAndSettle();
    expect(find.text('The Relaxation Lounge'), findsOneWidget);
    expect(find.text('Full Body Dry Cupping Therapy'), findsOneWidget);
    expect(find.text('ADD'), findsWidgets);

    await tester.tap(pillText.first);
    await tester.pumpAndSettle();

    expect(find.text('Saved Addresses'), findsOneWidget);
    expect(find.text('Select Operational City'), findsNothing);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(
      find.text('Flat 402, Royal Palms, Gomti Nagar, Near City Mall, Lucknow'),
      findsNWidgets(2),
    );
  });

  test('ProfileRepositoryImpl.deleteAccount calls DELETE /api/v1/user/account and clears session', () async {
    String? deletedPath;
    Map<String, String>? deletedHeaders;

    await AuthSession.setSession(
      authToken: 'token-to-delete',
      user: {'name': 'Priya Sharma', 'email': 'priya@example.com'},
    );

    final repo = ProfileRepositoryImpl(
      apiClient: MockProfileApiClient(
        onDelete: (path, body, headers) async {
          deletedPath = path;
          deletedHeaders = headers;
          return {'success': true, 'message': 'Account deleted successfully'};
        },
      ),
    );

    final res = await repo.deleteAccount();

    expect(deletedPath, ApiEndpoints.deleteAccount);
    expect(deletedHeaders?['Authorization'], 'Bearer token-to-delete');
    expect(res['success'], isTrue);
    expect(AuthSession.token, isNull);
    expect(AuthSession.currentUser, isNull);
  });

  test('ProfileRepositoryImpl.deleteAccount throws ApiException on failure without clearing session', () async {
    await AuthSession.setSession(
      authToken: 'keep-me',
      user: {'name': 'Priya Sharma'},
    );
    addTearDown(() {
      AuthSession.token = null;
      AuthSession.currentUser = null;
    });

    final repo = ProfileRepositoryImpl(
      apiClient: MockProfileApiClient(
        onDelete: (path, body, headers) async {
          return {'success': false, 'message': 'Active bookings exist'};
        },
      ),
    );

    await expectLater(
      repo.deleteAccount(),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Active bookings exist')),
    );
    expect(AuthSession.token, 'keep-me');
    expect(AuthSession.currentUser?['name'], 'Priya Sharma');
  });
}
