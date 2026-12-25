import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/routes/app_router.dart';
import 'package:novabeauty/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:novabeauty/features/auth/domain/usecases/send_otp.dart';
import 'package:novabeauty/features/auth/domain/usecases/verify_otp.dart';
import 'package:novabeauty/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:novabeauty/features/auth/presentation/pages/signup_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeApiClient implements ApiClient {
  final Map<String, dynamic> postResponse;
  String? lastPostPath;
  Map<String, dynamic>? lastPostBody;

  _FakeApiClient(this.postResponse);

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async => {'success': true};

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    lastPostPath = path;
    lastPostBody = body;
    return postResponse;
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {'success': true};

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {'success': true};
}

Widget _wrapWithAuth(Widget child, AuthCubit cubit) {
  return BlocProvider<AuthCubit>.value(
    value: cubit,
    child: MaterialApp(
      onGenerateRoute: AppRouter.onGenerateRoute,
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('verifyOtpDetails parses is_new_user true correctly', () async {
    final repo = AuthRepositoryImpl(
      apiClient: _FakeApiClient({
        'success': true,
        'message': 'Account created & logged in via OTP successfully',
        'is_new_user': true,
        'token': 'jwt_new_user',
        'user': {
          'id': 912,
          'name': 'Priya Sharma',
          'email': null,
          'phone': '9305094400',
          'city': 'Noida',
        },
      }),
    );

    final result = await repo.verifyOtpDetails('9305094400', '791598');
    expect(result.success, isTrue);
    expect(result.isNewUser, isTrue);
    expect(result.token, 'jwt_new_user');
    expect(result.user?['phone'], '9305094400');
  });

  test('loginWithGoogle posts payload to /api/v1/auth/google and saves session', () async {
    final client = _FakeApiClient({
      'success': true,
      'message': 'Google login successful',
      'token': 'jwt_google_token',
      'user': {
        'id': 915,
        'name': 'Priya Sharma',
        'email': 'priya@gmail.com',
        'phone': '9709144011',
        'city': 'Lucknow',
      },
    });
    final repo = AuthRepositoryImpl(apiClient: client);

    final res = await repo.loginWithGoogle(
      idToken: 'google_id_token_123',
      phone: '+91 9709144011',
      city: ' Lucknow ',
      referralCode: 'refxxxxxx',
    );

    expect(res['success'], isTrue);
    expect(client.lastPostPath, '/api/v1/auth/google');
    expect(client.lastPostBody, {
      'id_token': 'google_id_token_123',
      'phone': '9709144011',
      'city': 'Lucknow',
      'referral_code': 'REFXXXXXX',
    });
    expect(AuthSession.token, 'jwt_google_token');
    expect(AuthSession.currentUser?['email'], 'priya@gmail.com');
  });

  testWidgets('SignupPage step 1 shows Enter Mobile Number', (tester) async {
    final repo = AuthRepositoryImpl(apiClient: _FakeApiClient({'success': true}));
    final cubit = AuthCubit(SendOtp(repo), VerifyOtp(repo));

    await tester.pumpWidget(
      _wrapWithAuth(const SignupPage(), cubit),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Enter Mobile Number'), findsOneWidget);
    expect(find.text('Send OTP'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('SignupPage step 3 shows Complete Registration with phone', (
    tester,
  ) async {
    final repo = AuthRepositoryImpl(apiClient: _FakeApiClient({'success': true}));
    final cubit = AuthCubit(SendOtp(repo), VerifyOtp(repo));

    await tester.pumpWidget(
      _wrapWithAuth(
        const SignupPage(
          args: SignupArgs(
            initialStep: 3,
            phone: '9709144011',
          ),
        ),
        cubit,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Complete Registration'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('OR'), findsOneWidget);
    expect(find.text('9709144011'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Email Address (Optional)'), findsOneWidget);
    expect(find.text('Create Password'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
  });
}
