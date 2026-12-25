import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/services/data/repositories/services_repository_impl.dart';
import 'package:novabeauty/features/services/domain/usecases/services_usecases.dart';
import 'package:novabeauty/features/services/presentation/bloc/services_cubit.dart';
import 'package:novabeauty/features/services/presentation/pages/all_services_page.dart';
import 'package:novabeauty/features/services/presentation/pages/services_page.dart';
import 'package:novabeauty/shared/widgets/app_image.dart';

class MockServicesApiClient implements ApiClient {
  final Future<Map<String, dynamic>> Function(
    String path,
    Map<String, String>? query,
    Map<String, String>? headers,
  )? onGet;

  MockServicesApiClient({this.onGet});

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
  test('ServicesRepository fetches services list from /api/v1/services with category and city', () async {
    bool servicesFetched = false;
    final mockClient = MockServicesApiClient(
      onGet: (path, query, headers) async {
        if (path == ApiEndpoints.services) {
          expect(query?['category'], 'WAXING');
          expect(query?['city'], 'Lucknow');
          servicesFetched = true;
          return {
            'success': true,
            'total': 70,
            'page': 1,
            'limit': 20,
            'totalPages': 4,
            'services': [
              {
                'id': 136,
                'name': 'HONEY BIKINI WAX',
                'price': 799,
                'duration': '1 hr',
                'category': 'WAXING',
                'about': 'Gentle honey wax treatment suitable for sensitive skin.',
                'included': 'Honey wax application, post-wax care.',
                'experts': 'Waxing Expert.',
                'image': 'service_new_1784302251_6a5a4aab5e352.jpg',
                'offer_percentage': 0,
                'offer_text': '',
                'gst_percentage': '0.00',
                'included_list': [
                  'Honey wax application',
                  'post-wax care.'
                ],
                'experts_list': [
                  'Waxing Expert.'
                ],
              }
            ],
          };
        }
        return {};
      },
    );

    final repo = ServicesRepositoryImpl(apiClient: mockClient);
    final services = await repo.getServices('waxing', city: 'Lucknow');

    expect(servicesFetched, isTrue);
    expect(services.length, 1);
    expect(services.first.id, '136');
    expect(services.first.name, 'HONEY BIKINI WAX');
    expect(services.first.price, 799.0);
    expect(services.first.durationMinutes, 60);
    expect(services.first.categoryId, 'waxing');
    expect(services.first.beauticianRole, 'Waxing Expert.');
    expect(services.first.included.length, 2);
    expect(
      services.first.image,
      'https://novabeauty.org.in/Beautician/Source/admin/uploads/services/service_new_1784302251_6a5a4aab5e352.jpg',
    );
  });

  test('ServicesCubit loads services and updates visible list', () async {
    final mockClient = MockServicesApiClient(
      onGet: (path, query, headers) async {
        return {
          'success': true,
          'total': 1,
          'services': [
            {
              'id': 136,
              'name': 'HONEY BIKINI WAX',
              'price': 799,
              'duration': '1 hr',
              'category': 'WAXING',
              'about': 'Gentle honey wax treatment.',
            }
          ],
        };
      },
    );

    final repo = ServicesRepositoryImpl(apiClient: mockClient);
    final cubit = ServicesCubit(
      GetServiceFilters(repo),
      GetServices(repo),
      'waxing',
    );

    await cubit.load(city: 'Lucknow');

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.all.length, 1);
    expect(cubit.state.visible.length, 1);
    expect(cubit.state.visible.first.name, 'HONEY BIKINI WAX');
  });

  testWidgets('ServicesPage renders shimmer loader and services cards', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final mockClient = MockServicesApiClient(
      onGet: (path, query, headers) async {
        return {
          'success': true,
          'total': 1,
          'services': [
            {
              'id': 136,
              'name': 'HONEY BIKINI WAX',
              'price': 799,
              'duration': '1 hr',
              'category': 'WAXING',
              'about': 'Gentle honey wax treatment.',
            }
          ],
        };
      },
    );

    final repo = ServicesRepositoryImpl(apiClient: mockClient);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ServicesPage(
          categoryId: 'waxing',
          title: 'Waxing Services',
          repository: repo,
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Waxing Services'), findsOneWidget);
    expect(find.text('HONEY BIKINI WAX'), findsOneWidget);
    expect(find.textContaining('799'), findsOneWidget);
  });

  testWidgets('AllServicesPage renders dynamic categories from /api/v1/categories', (tester) async {
    final mockClient = MockServicesApiClient(
      onGet: (path, query, headers) async {
        if (path == ApiEndpoints.categories) {
          return {
            'success': true,
            'categories': [
              {
                'id': 10,
                'name': 'FACIAL',
                'image': 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
                'service_count': 14,
              },
              {
                'id': 16,
                'name': 'CLEAN-UP',
                'image': 'https://example.com/cleanup.png',
              },
            ],
          };
        }
        return {};
      },
    );

    final repo = ServicesRepositoryImpl(apiClient: mockClient);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AllServicesPage(repository: repo),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('All Services'), findsOneWidget);
    expect(find.text('Facial'), findsOneWidget);
    expect(find.text('14 Services'), findsOneWidget);
    expect(find.text('Clean Up'), findsOneWidget);
    expect(find.text('Explore services'), findsOneWidget);
  });

  testWidgets('AppImage never passes both cacheWidth and cacheHeight to avoid stretching', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppImage(
            'https://novabeauty.org.in/Beautician/Source/admin/uploads/services/test.jpg',
            width: 68,
            height: 68,
          ),
        ),
      ),
    );
    await tester.pump();

    final image = tester.widget<Image>(find.byType(Image));
    final provider = image.image;
    expect(provider, isA<ResizeImage>());
    final resized = provider as ResizeImage;
    expect(resized.width != null && resized.height != null, isFalse);
  });
}
