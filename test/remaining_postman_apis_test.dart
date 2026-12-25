import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:novabeauty/features/bookings/data/repositories/bookings_repository_impl.dart';
import 'package:novabeauty/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:novabeauty/shared/models/app_user.dart';

class _FakeApiClient implements ApiClient {
  String? lastPath;
  Map<String, dynamic>? lastBody;
  Map<String, String>? lastHeaders;
  Map<String, dynamic> nextResponse = {'success': true};

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async {
    lastPath = path;
    lastHeaders = headers;
    return nextResponse;
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    lastPath = path;
    lastBody = body;
    lastHeaders = headers;
    return nextResponse;
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    lastPath = path;
    lastBody = body;
    lastHeaders = headers;
    return nextResponse;
  }

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    lastPath = path;
    lastBody = body;
    lastHeaders = headers;
    return nextResponse;
  }
}

void main() {
  setUp(() async {
    await AuthSession.clear();
  });

  group('Auth OTP & Password Reset APIs', () {
    test('sendOtp calls /api/v1/auth/send-otp with normalized phone', () async {
      final client = _FakeApiClient()..nextResponse = {'success': true};
      final repo = AuthRepositoryImpl(apiClient: client);

      await repo.sendOtp('+919876543210');

      expect(client.lastPath, ApiEndpoints.sendOtp);
      expect(client.lastBody?['phone'], '9876543210');
    });

    test('verifyOtp calls /api/v1/auth/verify-otp and stores session', () async {
      final client = _FakeApiClient()
        ..nextResponse = {
          'success': true,
          'token': 'jwt_otp_123',
          'user': {'id': 1, 'name': 'Priya', 'city': 'Noida'},
        };
      final repo = AuthRepositoryImpl(apiClient: client);

      final ok = await repo.verifyOtp('+919876543210', '123456');

      expect(ok, isTrue);
      expect(client.lastPath, ApiEndpoints.verifyOtp);
      expect(client.lastBody?['phone'], '9876543210');
      expect(client.lastBody?['otp'], '123456');
      expect(AuthSession.token, 'jwt_otp_123');
    });

    test('forgotPassword and resetPassword hit expected endpoints', () async {
      final client = _FakeApiClient()..nextResponse = {'success': true};
      final repo = AuthRepositoryImpl(apiClient: client);

      await repo.forgotPassword('test@novabeauty.com');
      expect(client.lastPath, ApiEndpoints.forgotPassword);
      expect(client.lastBody?['email'], 'test@novabeauty.com');

      await repo.resetPassword(
        email: 'test@novabeauty.com',
        otp: '123456',
        newPassword: 'newPassword123',
      );
      expect(client.lastPath, ApiEndpoints.resetPassword);
      expect(client.lastBody?['otp'], '123456');
      expect(client.lastBody?['new_password'], 'newPassword123');
    });
  });

  group('Bookings Reschedule & Cancel APIs', () {
    test('rescheduleBooking calls POST /api/v1/appointments/:id/reschedule', () async {
      AuthSession.token = 'jwt_tok';
      final client = _FakeApiClient()..nextResponse = {'success': true};
      final repo = BookingsRepositoryImpl(apiClient: client);

      await repo.rescheduleBooking('ORD-0171E4', DateTime(2026, 12, 15, 15, 0));

      expect(client.lastPath, '/api/v1/appointments/ORD-0171E4/reschedule');
      expect(client.lastHeaders?['Authorization'], 'Bearer jwt_tok');
      expect(client.lastBody?['booking_date'], '2026-12-15');
      expect(client.lastBody?['booking_time'], '15:00:00');
    });

    test('cancelBooking calls POST /api/v1/appointments/:id/cancel', () async {
      AuthSession.token = 'jwt_tok';
      final client = _FakeApiClient()..nextResponse = {'success': true};
      final repo = BookingsRepositoryImpl(apiClient: client);

      await repo.cancelBooking('ORD-0171E4', reason: 'Schedule changed');

      expect(client.lastPath, '/api/v1/appointments/ORD-0171E4/cancel');
      expect(client.lastHeaders?['Authorization'], 'Bearer jwt_tok');
      expect(client.lastBody?['reason'], 'Schedule changed');
    });
  });

  group('Profile Update API', () {
    test('updateProfile calls PUT /api/v1/user/profile', () async {
      AuthSession.token = 'jwt_tok';
      final client = _FakeApiClient()
        ..nextResponse = {
          'success': true,
          'user': {
            'id': 1,
            'name': 'Priya Sharma',
            'email': 'priya@example.com',
            'phone': '9876543210',
            'city': 'Noida',
          },
        };
      final repo = ProfileRepositoryImpl(apiClient: client);

      final updated = await repo.updateProfile(
        const AppUser(
          name: 'Priya Sharma',
          email: 'priya@example.com',
          phone: '9876543210',
          city: 'Noida',
        ),
      );

      expect(client.lastPath, ApiEndpoints.userProfile);
      expect(client.lastHeaders?['Authorization'], 'Bearer jwt_tok');
      expect(updated.city, 'Noida');
    });
  });
}
