import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/core/routes/app_router.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:novabeauty/features/auth/presentation/pages/location_page.dart';
import 'package:novabeauty/features/home/data/repositories/home_repository_impl.dart';
import 'package:novabeauty/features/services/data/repositories/services_repository_impl.dart';

class _FakeRemainingApiClient implements ApiClient {
  String? lastGetPath;
  Map<String, String>? lastGetQuery;
  String? lastPostPath;
  Map<String, dynamic>? lastPostBody;

  Map<String, dynamic>? getResponse;
  Map<String, dynamic>? postResponse;

  _FakeRemainingApiClient({this.getResponse, this.postResponse});

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async {
    lastGetPath = path;
    lastGetQuery = query;
    return getResponse ?? {'success': true};
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    lastPostPath = path;
    lastPostBody = body;
    return postResponse ?? {'success': true};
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
    AuthSession.token = null;
    AuthSession.currentUser = null;
  });

  tearDown(() {
    AuthSession.token = null;
    AuthSession.currentUser = null;
  });

  group('Customer Register API', () {
    test('AuthRepository register calls /api/v1/auth/register and sets session', () async {
      final fakeClient = _FakeRemainingApiClient(
        postResponse: {
          'success': true,
          'message': 'Registration successful',
          'token': 'jwt-registered-token-789',
          'user': {
            'id': 105,
            'name': 'Priya Sharma',
            'email': 'priya.sharma@example.com',
            'phone': '9876543210',
            'city': 'Lucknow',
          },
        },
      );

      final repo = AuthRepositoryImpl(apiClient: fakeClient);
      final res = await repo.register(
        name: 'Priya Sharma',
        email: 'priya.sharma@example.com',
        phone: '9876543210',
        password: 'Priya@123',
        city: 'Lucknow',
      );

      expect(fakeClient.lastPostPath, equals(ApiEndpoints.register));
      expect(fakeClient.lastPostBody?['name'], equals('Priya Sharma'));
      expect(fakeClient.lastPostBody?['email'], equals('priya.sharma@example.com'));
      expect(fakeClient.lastPostBody?['phone'], equals('9876543210'));
      expect(fakeClient.lastPostBody?['password'], equals('Priya@123'));
      expect(fakeClient.lastPostBody?['city'], equals('Lucknow'));

      expect(res['success'], isTrue);
      expect(AuthSession.token, equals('jwt-registered-token-789'));
      expect(AuthSession.currentUser?['name'], equals('Priya Sharma'));
    });
  });

  group('Operational Cities API', () {
    test('HomeRepository getCities calls /api/v1/cities and parses items', () async {
      final fakeClient = _FakeRemainingApiClient(
        getResponse: {
          'success': true,
          'count': 3,
          'cities': [
            {'id': 1, 'name': 'Lucknow', 'state': 'Uttar Pradesh', 'status': 'active'},
            {'id': 4, 'name': 'Ahmedabad', 'state': 'Gujarat', 'status': 'active'},
            {'id': 9, 'name': 'Meerut', 'state': 'Uttar Pradesh', 'status': 'active'},
          ],
        },
      );

      final repo = HomeRepositoryImpl(apiClient: fakeClient);
      final cities = await repo.getCities();

      expect(fakeClient.lastGetPath, equals(ApiEndpoints.cities));
      expect(cities.length, equals(3));
      expect(cities.first.name, equals('Lucknow'));
      expect(cities.first.state, equals('Uttar Pradesh'));
      expect(cities[1].name, equals('Ahmedabad'));
    });

    testWidgets('LocationPage displays cities modal and allows selecting city', (tester) async {
      final fakeClient = _FakeRemainingApiClient(
        getResponse: {
          'success': true,
          'count': 2,
          'cities': [
            {'id': 1, 'name': 'Lucknow', 'state': 'Uttar Pradesh', 'status': 'active'},
            {'id': 4, 'name': 'Ahmedabad', 'state': 'Gujarat', 'status': 'active'},
          ],
        },
      );

      final homeRepo = HomeRepositoryImpl(apiClient: fakeClient);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: LocationPage(homeRepository: homeRepo),
          routes: {
            AppRoutes.shell: (_) => const Scaffold(body: Text('ShellPage')),
          },
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Select Operational City'), findsOneWidget);
      await tester.tap(find.text('Select Operational City'));
      await tester.pumpAndSettle();

      expect(find.text('Nova Beauty is currently live in the following cities:'), findsOneWidget);
      expect(find.text('Lucknow'), findsOneWidget);
      expect(find.text('Ahmedabad'), findsOneWidget);

      await tester.tap(find.text('Ahmedabad'));
      await tester.pumpAndSettle();

      expect(AuthSession.currentUser?['city'], equals('Ahmedabad'));
    });
  });

  group('Single Service by ID API', () {
    test('ServicesRepository getServiceById calls /api/v1/services/:id and parses response', () async {
      final fakeClient = _FakeRemainingApiClient(
        getResponse: {
          'success': true,
          'service': {
            'id': 2,
            'name': 'KOREAN WAXING RITUAL',
            'price': 1199,
            'duration': '1 hr 20 mins',
            'category': 'WAXING',
            'about': 'Experience smooth skin.',
            'included_list': [
              'Skin consultation',
              'Korean premium wax application',
            ],
            'experts_list': [
              'Certified Waxing Specialist',
            ],
          },
        },
      );

      final repo = ServicesRepositoryImpl(apiClient: fakeClient);
      final service = await repo.getServiceById('2');

      expect(fakeClient.lastGetPath, equals(ApiEndpoints.serviceById('2')));
      expect(service, isNotNull);
      expect(service!.name, equals('KOREAN WAXING RITUAL'));
      expect(service.price, equals(1199.0));
      expect(service.durationMinutes, equals(80));
      expect(service.included.length, equals(2));
      expect(service.beauticianName, equals('Certified Waxing Specialist'));
    });
  });
}
