import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/location/current_location_service.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/home/data/repositories/home_repository_impl.dart';
import 'package:novabeauty/features/home/domain/usecases/get_home_content.dart';
import 'package:novabeauty/features/home/presentation/bloc/home_cubit.dart';
import 'package:novabeauty/features/home/presentation/pages/home_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:novabeauty/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:novabeauty/features/cart/domain/usecases/cart_usecases.dart';
import 'package:novabeauty/features/cart/presentation/bloc/cart_cubit.dart';

// The home header shows a live cart badge, so HomePage needs a CartCubit.
CartCubit _cartCubit(ApiClient client) {
  final repo = CartRepositoryImpl(apiClient: client);
  return CartCubit(
    GetCartItems(repo),
    AddToCart(repo),
    UpdateCartQuantity(repo),
    RemoveFromCart(repo),
    ClearCart(repo),
  );
}

class MockBannerApiClient implements ApiClient {
  final Future<Map<String, dynamic>> Function(
    String path,
    Map<String, String>? query,
    Map<String, String>? headers,
  )? onGet;

  MockBannerApiClient({this.onGet});

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async => onGet != null ? onGet!(path, query, headers) : {};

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
  test('HomeRepository fetches promotional banners from /api/v1/banners?city=Lucknow', () async {
    bool bannerFetched = false;
    final mockClient = MockBannerApiClient(
      onGet: (path, query, headers) async {
        if (path == ApiEndpoints.banners) {
          expect(query?['city'], 'Lucknow');
          bannerFetched = true;
          return {
            'success': true,
            'count': 1,
            'banners': [
              {
                'id': 5,
                'image': 'data:image/jpeg;base64,/9j/4AAQSkZJRg==',
                'title': 'Nova Beauty',
                'link': '../source/banner-detail.php',
                'sort_order': 1,
              }
            ],
          };
        }
        return {};
      },
    );

    final repo = HomeRepositoryImpl(apiClient: mockClient);
    final banners = await repo.getBanners(city: 'Lucknow');

    expect(bannerFetched, isTrue);
    expect(banners.length, 1);
    expect(banners.first.id, 5);
    expect(banners.first.title, 'Nova Beauty');
    expect(banners.first.link, '../source/banner-detail.php');
    expect(banners.first.sortOrder, 1);
    expect(banners.first.image, 'data:image/jpeg;base64,/9j/4AAQSkZJRg==');
  });

  test('HomeRepository getHome populates banners and bannerImage', () async {
    final mockClient = MockBannerApiClient(
      onGet: (path, query, headers) async {
        return {
          'success': true,
          'count': 2,
          'banners': [
            {
              'id': 5,
              'image': 'data:image/jpeg;base64,/9j/4AAQSkZJRg==',
              'title': 'Nova Beauty 1',
              'link': 'link-1',
              'sort_order': 1,
            },
            {
              'id': 6,
              'image': 'https://example.com/banner2.png',
              'title': 'Nova Beauty 2',
              'link': 'link-2',
              'sort_order': 2,
            },
          ],
        };
      },
    );

    final repo = HomeRepositoryImpl(apiClient: mockClient);
    final home = await repo.getHome(city: 'Lucknow');

    expect(home.location, 'Lucknow');
    expect(home.banners.length, 2);
    expect(home.bannerImage, 'data:image/jpeg;base64,/9j/4AAQSkZJRg==');
    expect(home.banners[1].image, 'https://example.com/banner2.png');
  });

  testWidgets('HomePage renders base64 and network promotional banners without crash', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final mockClient = MockBannerApiClient(
      onGet: (path, query, headers) async {
        return {
          'success': true,
          'count': 1,
          'banners': [
            {
              'id': 5,
              'image': 'data:image/jpeg;base64,/9j/4AAQSkZJRg==',
              'title': 'Nova Beauty',
              'sort_order': 1,
            }
          ],
        };
      },
    );

    final repo = HomeRepositoryImpl(apiClient: mockClient);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) =>
                  HomeCubit(GetHomeContent(repo))..load(city: 'Lucknow'),
            ),
            BlocProvider(create: (_) => _cartCubit(mockClient)),
          ],
          child: const HomePage(),
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Nearby Services'), findsOneWidget);
    expect(find.text('Services'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Request Callback'),
      find.byType(CustomScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(find.text('Request Callback'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('₹1500'),
      find.byType(CustomScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(find.text('With Spa Multisession'), findsOneWidget);
    expect(find.text('Book Now'), findsOneWidget);
    expect(find.text('₹300'), findsOneWidget);
    expect(find.text('₹700'), findsOneWidget);
    expect(find.text('₹1500'), findsOneWidget);

    await tester.tap(find.text('Request Callback'));
    await tester.pumpAndSettle();
    expect(find.text('Request a Callback'), findsOneWidget);
  });

  test('HomeRepository fetches categories from /api/v1/categories?city=Lucknow', () async {
    bool categoriesFetched = false;
    final mockClient = MockBannerApiClient(
      onGet: (path, query, headers) async {
        if (path == ApiEndpoints.categories) {
          expect(query?['city'], 'Lucknow');
          categoriesFetched = true;
          return {
            'success': true,
            'count': 14,
            'categories': [
              {
                'id': 10,
                'name': 'FACIAL',
                'image': 'data:image/png;base64,iVBORw0KGgo==',
                'sort_order': 1,
              },
              {
                'id': 16,
                'name': 'CLEAN-UP',
                'image': 'data:image/png;base64,iVBORw0KGgo==',
                'sort_order': 2,
              },
            ],
          };
        }
        return {};
      },
    );

    final repo = HomeRepositoryImpl(apiClient: mockClient);
    final categories = await repo.getCategories(city: 'Lucknow');

    expect(categoriesFetched, isTrue);
    expect(categories.length, 2);
    expect(categories.first.id, '10');
    expect(categories.first.name, 'FACIAL');
    expect(categories.first.displayName, 'Facial');
    expect(categories[1].id, '16');
    expect(categories[1].name, 'CLEAN-UP');
    expect(categories[1].displayName, 'Clean Up');
  });

  testWidgets('HomePage displays live GPS current address when available', (
    tester,
  ) async {
    addTearDown(CurrentLocationService.resetForTest);
    CurrentLocationService.testFetcher = ({bool forceRefresh = false}) async {
      return const CurrentLocationInfo(
        shortTitle: 'Connaught Place',
        fullAddress: 'Block B, Connaught Place, New Delhi, 110001',
        city: 'New Delhi',
        latitude: 28.6315,
        longitude: 77.2167,
      );
    };

    final mockClient = MockBannerApiClient(onGet: (_, _, _) async => {});
    final repo = HomeRepositoryImpl(apiClient: mockClient);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => HomeCubit(GetHomeContent(repo))..load()),
            BlocProvider(create: (_) => _cartCubit(mockClient)),
          ],
          child: const HomePage(),
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Connaught Place'), findsOneWidget);
    expect(
      find.text('Block B, Connaught Place, New Delhi, 110001'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.my_location_rounded), findsOneWidget);

    await tester.tap(find.text('Connaught Place'));
    await tester.pumpAndSettle();
    expect(find.text('Use Current Location'), findsOneWidget);
  });
}
