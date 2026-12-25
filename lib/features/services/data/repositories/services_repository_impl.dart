import 'package:flutter/foundation.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/additional_charge.dart';
import '../../domain/entities/service_category_info.dart';
import '../../domain/entities/service_item.dart';
import '../../domain/repositories/services_repository.dart';
import '../models/service_model.dart';

/// Service catalog repository with live backend integration.
class ServicesRepositoryImpl implements ServicesRepository {
  final ApiClient? _apiClient;

  const ServicesRepositoryImpl({ApiClient? apiClient}) : _apiClient = apiClient;

  static ServicesRepositoryImpl shared = const ServicesRepositoryImpl();

  ApiClient get _client => _apiClient ?? HttpApiClient.shared;

  static const _filters = <String, List<String>>{
    'facial': ['All Facials', 'Brightening', 'Anti-Aging', 'Express'],
    'hair': ['All Hair', 'Haircut', 'Styling'],
    'cleanup': ['All Cleanups'],
    'waxing': ['All Waxing'],
    'threading': ['All Threading'],
    'manicure': ['All Manicure'],
    'pedicure': ['All Pedicure'],
    'nail-art': ['All Nail Art'],
  };

  @override
  Future<List<String>> getFilters(String categoryId) async =>
      _filters[categoryId.toLowerCase()] ?? const ['All'];

  @override
  Future<List<ServiceItem>> getServices(
    String categoryId, {
    String? city,
    int? page,
    int? limit,
  }) async {
    try {
      final queryCity =
          city ?? (AuthSession.currentUser?['city'] as String?) ?? '';
      final categoryParam = categoryId.toLowerCase() == 'all'
          ? null
          : categoryId.toUpperCase();

      final queryParams = <String, String>{
        'status': 'active',
        'page': '${page ?? 1}',
        'limit': '${limit ?? 20}',
      };
      if (categoryParam != null && categoryParam.isNotEmpty) {
        queryParams['category'] = categoryParam;
      }
      if (queryCity.isNotEmpty) {
        queryParams['city'] = queryCity;
      }

      final res = await _client.get(
        ApiEndpoints.services,
        query: queryParams,
      );

      if (res['success'] == true && res['services'] is List) {
        return (res['services'] as List)
            .whereType<Map<String, dynamic>>()
            .map(ServiceModel.fromJson)
            .toList();
      }
    } catch (_) {}

    return const [];
  }

  @override
  Future<List<ServiceItem>> getAllServices({
    String? category,
    String? city,
    String? search,
    int? page,
    int? limit,
  }) async {
    try {
      final queryCity =
          city ?? (AuthSession.currentUser?['city'] as String?) ?? '';
      final trimmedSearch = search?.trim() ?? '';
      final res = await _client.get(
        ApiEndpoints.services,
        query: {
          if (category != null &&
              category.isNotEmpty &&
              category.toLowerCase() != 'all')
            'category': category.toUpperCase(),
          if (queryCity.isNotEmpty) 'city': queryCity,
          if (trimmedSearch.isNotEmpty) 'search': trimmedSearch,
          'status': 'active',
          'page': '${page ?? 1}',
          'limit': '${limit ?? 50}',
        },
      );

      if (res['success'] == true && res['services'] is List) {
        return (res['services'] as List)
            .whereType<Map<String, dynamic>>()
            .map(ServiceModel.fromJson)
            .toList();
      }
    } catch (_) {}

    return const [];
  }

  @override
  Future<List<ServiceCategoryInfo>> getCategories() async {
    final rawCity = AuthSession.currentUser?['city'];
    final queryCity = rawCity is String ? rawCity.trim() : '';
    final attempts = <({String path, Map<String, String>? query})>[
      if (queryCity.isNotEmpty)
        (path: ApiEndpoints.categories, query: {'city': queryCity}),
      (path: ApiEndpoints.categories, query: null),
      if (queryCity.isNotEmpty)
        (path: ApiEndpoints.home, query: {'city': queryCity}),
      (path: ApiEndpoints.home, query: null),
    ];

    for (final attempt in attempts) {
      try {
        final res = await _client.get(attempt.path, query: attempt.query);
        final nested = res['data'] is Map ? res['data'] as Map : null;
        final rawList =
            res['categories'] ??
            res['service_categories'] ??
            nested?['categories'] ??
            nested?['service_categories'] ??
            (res['data'] is List ? res['data'] : null);
        if (res['success'] != false && rawList is List) {
          final list = rawList
              .whereType<Map>()
              .map((m) => ServiceCategoryInfo.fromJson(
                    Map<String, dynamic>.from(m),
                  ))
              .toList();
          if (list.isNotEmpty) {
            return list;
          }
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint(
            '[ServicesRepositoryImpl] ${attempt.path} (${attempt.query}) failed: $e',
          );
        }
      }
    }

    return const [];
  }

  @override
  Future<ServiceItem?> getServiceById(String id) async {
    try {
      final res = await _client.get(ApiEndpoints.serviceById(id));
      if (res['success'] == true && res['service'] is Map<String, dynamic>) {
        return ServiceModel.fromJson(res['service'] as Map<String, dynamic>);
      }
    } catch (_) {}

    return null;
  }

  /// Fetches vendor-level additional charges from `/api/v1/services` for [city].
  Future<List<AdditionalCharge>> getVendorAdditionalCharges({
    String? city,
  }) async {
    try {
      final queryCity = (city != null && city.trim().isNotEmpty)
          ? city.trim()
          : (AuthSession.currentUser?['city'] as String?)?.trim() ?? '';
      final res = await _client.get(
        ApiEndpoints.services,
        query: {
          if (queryCity.isNotEmpty) 'city': queryCity,
          'status': 'active',
          'page': '1',
          'limit': '1',
        },
      );
      if (res['success'] == true) {
        return AdditionalCharge.parseList(res['additional_charges']);
      }
    } catch (_) {}

    return const [];
  }
}
