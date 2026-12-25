import '../../../../core/location/current_location_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../profile/data/repositories/profile_repository_impl.dart';
import '../../../services/data/repositories/services_repository_impl.dart';
import '../../domain/entities/city_item.dart';
import '../../domain/entities/home_content.dart';
import '../../domain/entities/promotional_banner.dart';
import '../../domain/repositories/home_repository.dart';
import '../models/nearby_service_model.dart';

class HomeRepositoryImpl implements HomeRepository {
  final ApiClient? _apiClient;

  const HomeRepositoryImpl({ApiClient? apiClient}) : _apiClient = apiClient;

  ApiClient get _client => _apiClient ?? HttpApiClient.shared;

  @override
  Future<List<CityItem>> getCities() async {
    try {
      final res = await _client.get(ApiEndpoints.cities);
      final rawList = res['cities'] ?? res['data'];
      if (res['success'] != false && rawList is List) {
        return rawList
            .map((item) {
              if (item is Map<String, dynamic>) {
                return CityItem.fromJson(item);
              }
              if (item is String && item.trim().isNotEmpty) {
                return CityItem(id: 0, name: item.trim(), state: '');
              }
              return null;
            })
            .whereType<CityItem>()
            .where((c) => c.name.trim().isNotEmpty)
            .toList();
      }
    } catch (_) {}

    return const [];
  }

  @override
  Future<List<PromotionalBanner>> getBanners({String? city}) async {
    try {
      final queryCity =
          city ?? (AuthSession.currentUser?['city'] as String?) ?? '';
      final res = await _client.get(
        ApiEndpoints.banners,
        query: queryCity.isNotEmpty ? {'city': queryCity} : null,
      );
      if (res['success'] == true && res['banners'] is List) {
        return (res['banners'] as List)
            .whereType<Map<String, dynamic>>()
            .map(PromotionalBanner.fromJson)
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  @override
  Future<List<ServiceCategory>> getCategories({String? city}) async {
    try {
      final queryCity =
          city ?? (AuthSession.currentUser?['city'] as String?) ?? '';
      final res = await _client.get(
        ApiEndpoints.categories,
        query: queryCity.isNotEmpty ? {'city': queryCity} : null,
      );
      if (res['success'] == true && res['categories'] is List) {
        final list = (res['categories'] as List)
            .whereType<Map<String, dynamic>>()
            .map(ServiceCategory.fromJson)
            .toList();
        if (list.isNotEmpty) {
          return list;
        }
      }
    } catch (_) {}

    return const [];
  }

  @override
  Future<HomeContent> getHome({String? city}) async {
    final userMap = AuthSession.currentUser;
    final fullName = (userMap?['name'] as String?) ?? '';
    final firstName = fullName.isEmpty ? 'Guest' : fullName.split(' ').first;

    String? locationTitle;
    String? fullAddress;
    final persistedCity = CurrentLocationService.useSavedAddressOverride
        ? (CurrentLocationService.selectedCity?.trim() ?? '')
        : '';
    String location =
        city ??
        (persistedCity.isNotEmpty
            ? persistedCity
            : (userMap?['city'] as String?) ?? '');
    bool isCurrentLocation = false;

    if (!CurrentLocationService.useSavedAddressOverride) {
      final gps = await CurrentLocationService.fetchCurrentLocation();
      if (gps != null) {
        isCurrentLocation = true;
        locationTitle = gps.shortTitle;
        fullAddress = gps.fullAddress;
        if (city == null && gps.city.isNotEmpty) {
          location = gps.city;
        }
      }
    }

    final explicitCity = (city?.trim().isNotEmpty == true)
        ? city!.trim()
        : persistedCity;
    if (explicitCity.isNotEmpty &&
        CurrentLocationService.useSavedAddressOverride) {
      final cachedManual = CurrentLocationService.cached;
      final matchesCached =
          cachedManual != null &&
          cachedManual.city.trim().toLowerCase() == explicitCity.toLowerCase();
      locationTitle =
          matchesCached && cachedManual.shortTitle.trim().isNotEmpty
          ? cachedManual.shortTitle
          : explicitCity;
      location = explicitCity;
      if (matchesCached &&
          cachedManual.fullAddress.trim().isNotEmpty &&
          cachedManual.fullAddress.trim().toLowerCase() !=
              explicitCity.toLowerCase()) {
        fullAddress = cachedManual.fullAddress;
      }
      if (fullAddress == null && AuthSession.isAuthenticated) {
        try {
          final profileRepo = _apiClient == null
              ? ProfileRepositoryImpl.shared
              : ProfileRepositoryImpl(apiClient: _apiClient);
          final addresses = await profileRepo.getAddresses();
          final matching = addresses.where(
            (a) => (a.city ?? '').trim().toLowerCase() == explicitCity.toLowerCase(),
          );
          final active =
              matching.where((a) => a.isDefault).firstOrNull ??
              matching.firstOrNull;
          if (active != null && active.formattedFullAddress.isNotEmpty) {
            fullAddress = active.formattedFullAddress;
          }
        } catch (_) {}
      }
      fullAddress ??= 'Services in $explicitCity';
    } else if (!isCurrentLocation && AuthSession.isAuthenticated) {
      try {
        final profileRepo = _apiClient == null
            ? ProfileRepositoryImpl.shared
            : ProfileRepositoryImpl(apiClient: _apiClient);
        final addresses = await profileRepo.getAddresses();
        final active =
            addresses.where((a) => a.isDefault).firstOrNull ??
            addresses.firstOrNull;
        if (active != null && active.formattedFullAddress.isNotEmpty) {
          fullAddress = active.formattedFullAddress;
        }
      } catch (_) {}
    }

    if (fullAddress == null || fullAddress.isEmpty) {
      final userAddr = (userMap?['address'] as String?)?.trim() ?? '';
      if (userAddr.isNotEmpty) fullAddress = userAddr;
    }

    final queryCity = city ?? (location.isNotEmpty ? location : null);

    try {
      final res = await _client.get(
        ApiEndpoints.home,
        query: queryCity != null && queryCity.isNotEmpty
            ? {'city': queryCity}
            : null,
      );
      if (res['success'] == true && _hasUnifiedHomePayload(res)) {
        final locationJson = res['location'] is Map<String, dynamic>
            ? res['location'] as Map<String, dynamic>
            : null;
        final apiCity = (locationJson?['city'] as String?)?.trim() ?? '';
        final resolvedLocation = location.isNotEmpty ? location : apiCity;
        final resolvedLocationTitle =
            (locationTitle != null && locationTitle.isNotEmpty)
            ? locationTitle
            : (apiCity.isNotEmpty ? apiCity : null);
        final serviceAvailable =
            locationJson?['service_available'] as bool? ?? true;
        final nearbyBeauticiansCount =
            _parseInt(locationJson?['nearby_beauticians_count']);
        final locationMessage = (locationJson?['message'] as String?)?.trim();

        final badgesJson = res['header_badges'] is Map<String, dynamic>
            ? res['header_badges'] as Map<String, dynamic>
            : null;
        final unreadNotificationsCount =
            _parseInt(badgesJson?['unread_notifications_count']);
        final cartCount = _parseInt(badgesJson?['cart_count']);

        final categories = _parseList(
          res['service_categories'] ?? res['categories'],
          ServiceCategory.fromJson,
        )..sort((a, b) => (a.sortOrder ?? 999).compareTo(b.sortOrder ?? 999));

        final bannersRaw = res['banners'];
        List<PromotionalBanner> topBanners = const [];
        List<PromotionalBanner> middleBanners = const [];
        List<PromotionalBanner> bottomBanners = const [];

        if (bannersRaw is Map<String, dynamic>) {
          topBanners = _parseList(bannersRaw['top'], PromotionalBanner.fromJson);
          if (topBanners.isEmpty) {
            topBanners = _parseList(bannersRaw['all'], PromotionalBanner.fromJson);
          }
          middleBanners = _parseList(
            bannersRaw['middle'],
            PromotionalBanner.fromJson,
          );
          bottomBanners = _parseList(
            bannersRaw['bottom'],
            PromotionalBanner.fromJson,
          );
        } else if (bannersRaw is List) {
          topBanners = _parseList(bannersRaw, PromotionalBanner.fromJson);
        }

        final featuredSections = _parseList(
          res['category_services'],
          HomeServiceSection.fromJson,
        ).where((s) => s.items.isNotEmpty).toList();

        final nearby = _parseList(
          res['nearby_services'],
          NearbyServiceModel.fromJson,
        );

        final effectiveBanner =
            topBanners.isNotEmpty ? topBanners.first.image : '';

        return HomeContent(
          userName: firstName,
          location: resolvedLocation,
          locationTitle: resolvedLocationTitle,
          fullAddress: fullAddress,
          isCurrentLocation: isCurrentLocation,
          serviceAvailable: serviceAvailable,
          nearbyBeauticiansCount: nearbyBeauticiansCount,
          locationMessage:
              (locationMessage != null && locationMessage.isNotEmpty)
              ? locationMessage
              : null,
          unreadNotificationsCount: unreadNotificationsCount,
          cartCount: cartCount,
          bannerImage: effectiveBanner,
          banners: topBanners,
          middleBanners: middleBanners,
          bottomBanners: bottomBanners,
          categories: categories,
          featuredSections: featuredSections,
          nearby: nearby,
        );
      }
    } catch (_) {}

    final banners = await getBanners(city: queryCity);
    final categories = await getCategories(city: queryCity);
    final services = await ServicesRepositoryImpl(
      apiClient: _apiClient,
    ).getAllServices(city: queryCity, limit: 4);

    final effectiveBanner = banners.isNotEmpty ? banners.first.image : '';

    return HomeContent(
      userName: firstName,
      location: location,
      locationTitle: locationTitle,
      fullAddress: fullAddress,
      isCurrentLocation: isCurrentLocation,
      bannerImage: effectiveBanner,
      banners: banners,
      categories: categories,
      featuredSections: const [],
      nearby: services
          .map(
            (s) => NearbyServiceModel(
              id: s.id,
              name: s.name,
              image: s.image,
              rating: s.rating,
              reviewCount: s.reviewCount,
              durationMinutes: s.durationMinutes,
              price: s.price,
              beauticianName: s.beauticianName,
              beauticianRole: s.beauticianRole,
            ),
          )
          .toList(),
    );
  }

  static bool _hasUnifiedHomePayload(Map<String, dynamic> res) {
    return res.containsKey('service_categories') ||
        res.containsKey('category_services') ||
        res.containsKey('nearby_services') ||
        res['banners'] is Map<String, dynamic>;
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse('${value ?? ''}') ?? 0;
  }

  static List<T> _parseList<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (raw is! List) return const [];
    return raw.whereType<Map<String, dynamic>>().map(fromJson).toList();
  }
}
