import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/offers_content.dart';
import '../../domain/repositories/offers_repository.dart';

class OffersRepositoryImpl implements OffersRepository {
  final ApiClient? _apiClient;

  const OffersRepositoryImpl({ApiClient? apiClient}) : _apiClient = apiClient;

  ApiClient get _client => _apiClient ?? HttpApiClient.shared;

  @override
  Future<OffersContent> getOffers({String? city}) async {
    List<Coupon> coupons = const [];
    try {
      final queryCity =
          city ?? (AuthSession.currentUser?['city'] as String?) ?? '';
      final res = await _client.get(
        ApiEndpoints.coupons,
        query: queryCity.isNotEmpty ? {'city': queryCity} : null,
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );
      if (res['success'] == true && res['coupons'] is List) {
        coupons = (res['coupons'] as List)
            .whereType<Map<String, dynamic>>()
            .map(Coupon.fromJson)
            .where((c) => c.code.isNotEmpty)
            .toList();
      }
    } catch (_) {}

    return OffersContent(
      banner: const OfferBanner(tag: '', title: '', subtitle: ''),
      coupons: coupons,
      combos: const [],
    );
  }
}
