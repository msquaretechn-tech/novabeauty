import 'dart:async';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/referral/referral_link_service.dart';
import '../../domain/repositories/auth_repository.dart';

class OtpVerifyResult {
  final bool success;
  final bool isNewUser;
  final String? token;
  final Map<String, dynamic>? user;
  final String? message;

  const OtpVerifyResult({
    required this.success,
    this.isNewUser = false,
    this.token,
    this.user,
    this.message,
  });
}

class AuthRepositoryImpl implements AuthRepository {
  final ApiClient? _apiClient;

  const AuthRepositoryImpl({ApiClient? apiClient}) : _apiClient = apiClient;

  ApiClient get _client => _apiClient ?? HttpApiClient.shared;

  String _normalizePhone(String raw) {
    final trimmed = raw.trim().replaceAll(' ', '');
    if (trimmed.startsWith('+91') && trimmed.length > 10) {
      return trimmed.substring(3);
    }
    return trimmed;
  }

  @override
  Future<void> sendOtp(String phone) async {
    final res = await _client.post(
      ApiEndpoints.sendOtp,
      body: {'phone': _normalizePhone(phone)},
    );
    if (res['success'] != true) {
      throw ApiException(
        res['message']?.toString() ?? 'Could not send OTP.',
      );
    }
  }

  Future<OtpVerifyResult> verifyOtpDetails(
    String phone,
    String code, {
    String? referralCode,
  }) async {
    try {
      final normalizedReferral = referralCode?.trim().toUpperCase();
      final res = await _client.post(
        ApiEndpoints.verifyOtp,
        body: {
          'phone': _normalizePhone(phone),
          'otp': code.trim(),
          if (normalizedReferral != null && normalizedReferral.isNotEmpty)
            'referral_code': normalizedReferral,
        },
      );
      if (res['success'] == true) {
        final token = res['token'] as String?;
        final user = res['user'] is Map<String, dynamic>
            ? res['user'] as Map<String, dynamic>
            : null;
        final isNewUser =
            res['is_new_user'] == true ||
            res['is_new_user']?.toString().toLowerCase() == 'true';
        if (token != null && token.isNotEmpty) {
          await AuthSession.setSession(authToken: token, user: user);
          unawaited(
            NotificationService.instance.syncTokenWithBackend(
              apiClient: _client,
            ),
          );
        }
        await ReferralLinkService.instance.clearPendingCode();
        return OtpVerifyResult(
          success: true,
          isNewUser: isNewUser,
          token: token,
          user: user,
          message: res['message']?.toString(),
        );
      }
      return OtpVerifyResult(
        success: false,
        message: res['message']?.toString(),
      );
    } catch (_) {
      return const OtpVerifyResult(success: false);
    }
  }

  @override
  Future<bool> verifyOtp(
    String phone,
    String code, {
    String? referralCode,
  }) async {
    final result = await verifyOtpDetails(
      phone,
      code,
      referralCode: referralCode,
    );
    return result.success;
  }

  @override
  Future<Map<String, dynamic>> loginWithEmail(
    String email,
    String password,
  ) async {
    final res = await _client.post(
      ApiEndpoints.login,
      body: {
        'email': email.trim(),
        'password': password,
      },
    );
    if (res['success'] == true && res['token'] != null) {
      await AuthSession.setSession(
        authToken: res['token'] as String,
        user: res['user'] is Map<String, dynamic>
            ? res['user'] as Map<String, dynamic>
            : null,
      );
      unawaited(
        NotificationService.instance.syncTokenWithBackend(apiClient: _client),
      );
    }
    return res;
  }

  Future<Map<String, dynamic>> loginWithGoogle({
    required String idToken,
    String? name,
    String? phone,
    String? city,
    String? referralCode,
  }) async {
    final normalizedName = name?.trim() ?? '';
    final normalizedPhone = phone != null ? _normalizePhone(phone) : '';
    final normalizedCity = city?.trim() ?? '';
    final normalizedReferral = referralCode?.trim().toUpperCase() ?? '';
    final res = await _client.post(
      ApiEndpoints.googleAuth,
      body: {
        'id_token': idToken,
        if (normalizedName.isNotEmpty) 'name': normalizedName,
        if (normalizedPhone.isNotEmpty) 'phone': normalizedPhone,
        if (normalizedCity.isNotEmpty) 'city': normalizedCity,
        if (normalizedReferral.isNotEmpty) 'referral_code': normalizedReferral,
      },
    );
    if (res['success'] == true && res['token'] != null) {
      await AuthSession.setSession(
        authToken: res['token'] as String,
        user: res['user'] is Map<String, dynamic>
            ? res['user'] as Map<String, dynamic>
            : null,
      );
      await ReferralLinkService.instance.clearPendingCode();
      unawaited(
        NotificationService.instance.syncTokenWithBackend(apiClient: _client),
      );
    }
    return res;
  }

  @override
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String city,
    String? referralCode,
  }) async {
    final normalizedReferral = referralCode?.trim().toUpperCase();
    final res = await _client.post(
      ApiEndpoints.register,
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
        'city': city.trim(),
        if (normalizedReferral != null && normalizedReferral.isNotEmpty)
          'referral_code': normalizedReferral,
      },
    );
    if (res['success'] == true && res['token'] != null) {
      await AuthSession.setSession(
        authToken: res['token'] as String,
        user: res['user'] is Map<String, dynamic>
            ? res['user'] as Map<String, dynamic>
            : null,
      );
      await ReferralLinkService.instance.clearPendingCode();
      unawaited(
        NotificationService.instance.syncTokenWithBackend(apiClient: _client),
      );
    }
    return res;
  }

  @override
  Future<Map<String, dynamic>> getCurrentUser() async {
    final res = await _client.get(ApiEndpoints.me);
    if (res['success'] == true && res['user'] is Map<String, dynamic>) {
      await AuthSession.updateUser(res['user'] as Map<String, dynamic>);
    }
    return res;
  }

  @override
  Future<Map<String, dynamic>> forgotPassword(String email) async {
    return _client.post(
      ApiEndpoints.forgotPassword,
      body: {'email': email.trim()},
    );
  }

  @override
  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    return _client.post(
      ApiEndpoints.resetPassword,
      body: {
        'email': email.trim(),
        'otp': otp.trim(),
        'new_password': newPassword,
      },
    );
  }

  @override
  Future<Map<String, dynamic>> logout() async {
    try {
      await NotificationService.instance.removeTokenFromBackend(
        apiClient: _client,
      );
      final res = await _client.post(
        ApiEndpoints.logout,
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );
      await AuthSession.clear();
      return res;
    } catch (_) {
      await AuthSession.clear();
      return {'success': true, 'message': 'Logged out successfully'};
    }
  }
}

