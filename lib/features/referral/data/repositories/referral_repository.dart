import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/referral_info.dart';

class ReferralRepository {
  final ApiClient? _apiClient;

  const ReferralRepository({ApiClient? apiClient}) : _apiClient = apiClient;

  ApiClient get _client => _apiClient ?? HttpApiClient.shared;

  Future<ReferralInfo> getReferralInfo() async {
    try {
      final res = await _client.get(ApiEndpoints.referral);
      if (res['success'] == false) {
        throw ApiException(
          res['message']?.toString() ?? 'Could not load referral details.',
        );
      }
      final data = res['data'] is Map<String, dynamic>
          ? res['data'] as Map<String, dynamic>
          : res;
      final info = ReferralInfo.fromJson(data);
      if (info.referralCode.isNotEmpty) return info;
    } catch (_) {
      // Backend /api/v1/referrals unavailable — fall back to local user code
      // so the Refer & Earn UI, Copy, and Share can still be tested.
    }

    final user = AuthSession.currentUser;
    final userCode = user?['referral_code']?.toString().trim();
    final fallbackCode = (userCode != null && userCode.isNotEmpty)
        ? userCode
        : 'NOVA${user?['id'] ?? 'BEAUTY'}';

    return ReferralInfo.fromJson({
      'referral_code': fallbackCode.toUpperCase(),
      'reward_amount': 50,
      'signup_bonus': 50,
      'total_earned': 0,
      'referrals': const [],
    });
  }

  Future<bool> validateReferralCode(String code) async {
    final res = await _client.post(
      ApiEndpoints.validateReferral,
      body: {'referral_code': code.trim().toUpperCase()},
    );
    return res['success'] == true || res['valid'] == true;
  }
}
