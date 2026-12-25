import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/app.dart';
import 'package:novabeauty/core/constants/app_constants.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/routes/app_router.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:novabeauty/features/auth/domain/usecases/login_with_email.dart';
import 'package:novabeauty/features/auth/domain/usecases/send_otp.dart';
import 'package:novabeauty/features/auth/domain/usecases/verify_otp.dart';
import 'package:novabeauty/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:novabeauty/features/auth/presentation/pages/email_login_page.dart';
import 'package:novabeauty/features/auth/presentation/pages/location_page.dart';
import 'package:novabeauty/features/auth/presentation/pages/login_page.dart';

class MockApiClient implements ApiClient {
  final Future<Map<String, dynamic>> Function(String path, Map<String, dynamic>? body) onPost;

  MockApiClient({required this.onPost});

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async => {};

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => onPost(path, body);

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

Widget createTestApp({required ApiClient client}) {
  final repo = AuthRepositoryImpl(apiClient: client);
  return BlocProvider(
    create: (_) => AuthCubit(
      SendOtp(repo),
      VerifyOtp(repo),
      LoginWithEmail(repo),
    ),
    child: MaterialApp(
      theme: AppTheme.light,
      initialRoute: AppRoutes.emailLogin,
      onGenerateRoute: AppRouter.onGenerateRoute,
    ),
  );
}

void main() {
  testWidgets('Full navigation: Onboarding -> Mobile Login -> Email Login -> Back to Mobile Login', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const NovaBeautyApp());
    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();

    // Skip onboarding
    final skipBtn = find.text('Skip');
    expect(skipBtn, findsOneWidget);
    await tester.tap(skipBtn);
    await tester.pumpAndSettle();

    // Verify Mobile Login page
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Enter Mobile Number'), findsOneWidget);
    expect(find.text('✦ NOVA BEAUTY ✦'), findsOneWidget);

    // Verify "Continue with Email" button exists
    final emailBtn = find.text('Continue with Email');
    expect(emailBtn, findsOneWidget);

    // Tap "Continue with Email"
    await tester.ensureVisible(emailBtn);
    await tester.tap(emailBtn);
    await tester.pumpAndSettle();

    // Verify Email Login page is shown
    expect(find.byType(EmailLoginPage), findsOneWidget);
    expect(find.text('✦ NOVA BEAUTY ✦'), findsOneWidget);
    expect(find.text('Welcome back! Sign in to continue ✨'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Continue with Mobile'), findsOneWidget);
    expect(find.textContaining('Register Here'), findsOneWidget);

    // Test returning to mobile login
    final mobileBtn = find.text('Continue with Mobile');
    await tester.ensureVisible(mobileBtn);
    await tester.tap(mobileBtn);
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('Email login with successful API response logs user in and navigates to LocationPage', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final mockClient = MockApiClient(
      onPost: (path, body) async {
        expect(path, '/api/v1/auth/login');
        expect(body?['email'], 'priya.sharma@example.com');
        expect(body?['password'], 'Priya@123');
        return {
          'success': true,
          'message': 'Login successful',
          'token': 'mock_jwt_token_123',
          'user': {
            'id': 713,
            'name': 'Priya Sharma',
            'email': 'priya.sharma@example.com',
            'phone': '9876543210',
            'role': 'customer',
            'city': 'Delhi',
            'wallet_balance': '0.00',
          },
        };
      },
    );

    await tester.pumpWidget(createTestApp(client: mockClient));
    await tester.pumpAndSettle();

    expect(find.byType(EmailLoginPage), findsOneWidget);

    // Enter credentials from postman
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'priya.sharma@example.com');
    await tester.enterText(textFields.at(1), 'Priya@123');
    await tester.pump();

    // Tap Login
    await tester.tap(find.text('Login'));
    await tester.pump();
    await tester.pumpAndSettle();

    // Verifies navigation to LocationPage
    expect(find.byType(LocationPage), findsOneWidget);
    expect(find.text('Enable Location'), findsOneWidget);
  });

  testWidgets('Email login with failed API response shows error message', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final mockClient = MockApiClient(
      onPost: (path, body) async {
        return {
          'success': false,
          'message': 'Invalid email or password',
        };
      },
    );

    await tester.pumpWidget(createTestApp(client: mockClient));
    await tester.pumpAndSettle();

    // Enter wrong credentials
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'priya.sharma@example.com');
    await tester.enterText(textFields.at(1), 'wrong_pass');
    await tester.pump();

    // Tap Login
    await tester.tap(find.text('Login'));
    await tester.pump();
    await tester.pumpAndSettle();

    // Stays on EmailLoginPage and shows message
    expect(find.byType(EmailLoginPage), findsOneWidget);
    expect(find.text('Invalid email or password'), findsOneWidget);
  });

  testWidgets('Forgot password opens modal bottom sheet', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final mockClient = MockApiClient(onPost: (path, body) async => {});
    await tester.pumpWidget(createTestApp(client: mockClient));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();

    expect(find.text('Reset Password'), findsOneWidget);
    expect(find.text('Send Reset OTP'), findsOneWidget);
  });

  testWidgets('Register navigates to 3-step signup page', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final mockClient = MockApiClient(onPost: (path, body) async => {});
    await tester.pumpWidget(createTestApp(client: mockClient));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Register Here'));
    await tester.pumpAndSettle();

    expect(find.text('Enter Mobile Number'), findsOneWidget);
    expect(find.text('Send OTP'), findsOneWidget);
  });
}
