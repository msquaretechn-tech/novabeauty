import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/routes/app_router.dart';
import 'package:novabeauty/features/onboarding/presentation/pages/splash_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthSession.clear();
  });

  group('AuthSession Persistence', () {
    test('setSession persists token and user, and init restores them', () async {
      SharedPreferences.setMockInitialValues({});

      AuthSession.setSession(
        authToken: 'persisted_jwt_token_123',
        user: {
          'id': 713,
          'name': 'Priya Sharma',
          'email': 'priya.sharma@example.com',
          'phone': '9876543210',
          'city': 'Delhi',
        },
      );

      // Verify immediate memory state
      expect(AuthSession.isAuthenticated, isTrue);
      expect(AuthSession.token, equals('persisted_jwt_token_123'));
      expect(AuthSession.currentUser?['name'], equals('Priya Sharma'));

      // Wait a tick for SharedPreferences async future to complete
      await Future<void>.delayed(const Duration(milliseconds: 100));

      // Simulate app process termination / reload:
      // static memory is completely cleared
      AuthSession.token = null;
      AuthSession.currentUser = null;
      expect(AuthSession.isAuthenticated, isFalse);

      // Call init() as executed in main() on app launch
      await AuthSession.init();

      // Verify restored from persistent storage
      expect(AuthSession.isAuthenticated, isTrue);
      expect(AuthSession.token, equals('persisted_jwt_token_123'));
      expect(AuthSession.currentUser?['id'], equals(713));
      expect(AuthSession.currentUser?['email'], equals('priya.sharma@example.com'));
      expect(AuthSession.currentUser?['city'], equals('Delhi'));
    });

    test('clear() removes token and user from memory and storage', () async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'old_token',
        'auth_user': '{"id": 713, "name": "Priya"}',
      });

      await AuthSession.init();
      expect(AuthSession.isAuthenticated, isTrue);

      AuthSession.clear();
      expect(AuthSession.isAuthenticated, isFalse);
      expect(AuthSession.token, isNull);
      expect(AuthSession.currentUser, isNull);

      await Future<void>.delayed(const Duration(milliseconds: 100));

      // Re-init to confirm persistent disk storage was purged
      await AuthSession.init();
      expect(AuthSession.isAuthenticated, isFalse);
      expect(AuthSession.token, isNull);
      expect(AuthSession.currentUser, isNull);
    });
  });

  group('SplashPage auto-routing based on session', () {
    testWidgets('Routes to Shell when user is authenticated', (tester) async {
      AuthSession.setSession(
        authToken: 'valid_token',
        user: {'name': 'Priya'},
      );

      String? pushedRoute;
      await tester.pumpWidget(
        MaterialApp(
          onGenerateRoute: (settings) {
            if (settings.name == AppRoutes.splash) {
              return MaterialPageRoute(builder: (_) => const SplashPage());
            }
            pushedRoute = settings.name;
            return MaterialPageRoute(builder: (_) => const Scaffold());
          },
          initialRoute: AppRoutes.splash,
        ),
      );

      // Advance past splash 4-second duration
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(pushedRoute, equals(AppRoutes.shell));
    });

    testWidgets('Routes to Onboarding when user is unauthenticated', (tester) async {
      AuthSession.clear();

      String? pushedRoute;
      await tester.pumpWidget(
        MaterialApp(
          onGenerateRoute: (settings) {
            if (settings.name == AppRoutes.splash) {
              return MaterialPageRoute(builder: (_) => const SplashPage());
            }
            pushedRoute = settings.name;
            return MaterialPageRoute(builder: (_) => const Scaffold());
          },
          initialRoute: AppRoutes.splash,
        ),
      );

      // Advance past splash 4-second duration
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(pushedRoute, equals(AppRoutes.onboarding));
    });
  });
}
