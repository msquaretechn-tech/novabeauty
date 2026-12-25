import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/wallet_info.dart';

class WalletRepository {
  final ApiClient? _apiClient;

  const WalletRepository({ApiClient? apiClient}) : _apiClient = apiClient;

  ApiClient get _client => _apiClient ?? HttpApiClient.shared;

  Future<WalletInfo> getWallet({
    String? type,
    int page = 1,
    int limit = 20,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (type != null && type.trim().isNotEmpty) 'type': type.trim(),
    };

    try {
      final res = await _client.get(ApiEndpoints.wallet, query: query);
      if (res['success'] == false) {
        throw ApiException(
          res['message']?.toString() ?? 'Could not load wallet.',
        );
      }
      final data = res['data'] is Map<String, dynamic>
          ? res['data'] as Map<String, dynamic>
          : res;
      return WalletInfo.fromJson(data);
    } on ApiException {
      rethrow;
    } catch (_) {
      final fallbackBalance =
          double.tryParse('${AuthSession.currentUser?['wallet_balance'] ?? 0}') ??
          0;
      return WalletInfo(
        walletBalance: fallbackBalance,
        totalCredited: 0,
        totalDebited: 0,
        transactions: const [],
      );
    }
  }
}
