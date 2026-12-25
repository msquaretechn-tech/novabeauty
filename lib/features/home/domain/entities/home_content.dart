import '../../../../core/network/api_endpoints.dart';
import 'promotional_banner.dart';

/// Parses a duration string (e.g. `"40 mins"`, `"1 hr 20 mins"`, `"2 hrs 27 mins"`)
/// or an explicit integer minute count into total minutes.
int parseDurationMinutes(
  dynamic rawDuration, {
  dynamic rawMinutes,
  int fallback = 45,
}) {
  if (rawMinutes is int && rawMinutes > 0) return rawMinutes;
  final parsedMinutes = int.tryParse('${rawMinutes ?? ''}');
  if (parsedMinutes != null && parsedMinutes > 0) return parsedMinutes;

  final text = (rawDuration ?? '').toString().trim().toLowerCase();
  if (text.isEmpty) return fallback;

  final directInt = int.tryParse(text);
  if (directInt != null && directInt > 0) return directInt;

  int total = 0;
  final hrMatch = RegExp(r'(\d+)\s*(?:hrs?|hours?)').firstMatch(text);
  if (hrMatch != null) {
    total += (int.tryParse(hrMatch.group(1)!) ?? 0) * 60;
  }
  final minMatch = RegExp(r'(\d+)\s*(?:mins?|minutes?)').firstMatch(text);
  if (minMatch != null) {
    total += int.tryParse(minMatch.group(1)!) ?? 0;
  }
  return total > 0 ? total : fallback;
}

String _formatSectionTitle(String raw) {
  if (raw.isEmpty) return raw;
  final clean = raw.replaceAll('-', ' ').trim();
  return clean.split(RegExp(r'\s+')).map((word) {
    if (word.isEmpty) return word;
    return word[0].toUpperCase() + word.substring(1).toLowerCase();
  }).join(' ');
}

class ServiceCategory {
  final String id;
  final String name;
  final String? image;
  final int? sortOrder;

  const ServiceCategory({
    required this.id,
    required this.name,
    this.image,
    this.sortOrder,
  });

  String get displayName {
    if (name.isEmpty) return name;
    final clean = name.replaceAll('-', ' ').trim();
    return clean.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  factory ServiceCategory.fromJson(Map<String, dynamic> json) {
    return ServiceCategory(
      id: '${json['id'] ?? ''}',
      name: (json['name'] ?? '') as String,
      image: json['image'] as String?,
      sortOrder: json['sort_order'] is int
          ? json['sort_order'] as int
          : int.tryParse('${json['sort_order']}'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (image != null) 'image': image,
    if (sortOrder != null) 'sort_order': sortOrder,
  };
}

class NearbyService {
  final String id;
  final String name;
  final String? image;
  final double rating;
  final int reviewCount;
  final int durationMinutes;
  final double price;
  final String beauticianName;
  final String beauticianRole;
  final int offerPercentage;
  final String? offerText;
  final bool availableInCity;

  const NearbyService({
    required this.id,
    required this.name,
    required this.image,
    required this.rating,
    required this.reviewCount,
    required this.durationMinutes,
    required this.price,
    required this.beauticianName,
    required this.beauticianRole,
    this.offerPercentage = 0,
    this.offerText,
    this.availableInCity = true,
  });
}

class FeaturedServiceItem {
  final String id;
  final String title;
  final String? image;
  final String? badge;
  final double price;
  final double? originalPrice;
  final int durationMinutes;
  final String? category;

  const FeaturedServiceItem({
    required this.id,
    required this.title,
    this.image,
    this.badge,
    required this.price,
    this.originalPrice,
    required this.durationMinutes,
    this.category,
  });

  factory FeaturedServiceItem.fromJson(Map<String, dynamic> json) {
    final price = double.tryParse('${json['price']}') ?? 0;
    final offerPercentage = json['offer_percentage'] is int
        ? json['offer_percentage'] as int
        : int.tryParse('${json['offer_percentage']}') ?? 0;
    final offerText = (json['offer_text'] as String?)?.trim();
    final explicitBadge = (json['badge'] as String?)?.trim();
    final badge = (explicitBadge != null && explicitBadge.isNotEmpty)
        ? explicitBadge
        : (offerText != null && offerText.isNotEmpty)
            ? offerText
            : (offerPercentage > 0 ? '$offerPercentage% OFF' : null);

    double? originalPrice = json['original_price'] != null
        ? double.tryParse('${json['original_price']}')
        : null;
    if (originalPrice == null &&
        offerPercentage > 0 &&
        offerPercentage < 100 &&
        price > 0) {
      originalPrice = (price / (1 - offerPercentage / 100)).roundToDouble();
    }

    return FeaturedServiceItem(
      id: '${json['id'] ?? ''}',
      title: (json['title'] ?? json['name'] ?? '') as String,
      image: ApiEndpoints.resolveServiceImage(json['image']),
      badge: badge,
      price: price,
      originalPrice: originalPrice,
      durationMinutes: parseDurationMinutes(
        json['duration'],
        rawMinutes: json['duration_minutes'],
      ),
      category: json['category'] as String?,
    );
  }
}

class HomeServiceSection {
  final String id;
  final String title;
  final String? categoryImage;
  final List<FeaturedServiceItem> items;

  const HomeServiceSection({
    required this.id,
    required this.title,
    this.categoryImage,
    required this.items,
  });

  String get displayTitle => _formatSectionTitle(title);

  factory HomeServiceSection.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] ?? json['services'];
    return HomeServiceSection(
      id: '${json['category_id'] ?? json['id'] ?? ''}',
      title: (json['category_name'] ?? json['title'] ?? '') as String,
      categoryImage: json['category_image'] as String?,
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(FeaturedServiceItem.fromJson)
                .toList()
          : const [],
    );
  }
}

class HomeContent {
  final String userName;
  final String location;
  final String? locationTitle;
  final String? fullAddress;
  final bool isCurrentLocation;
  final bool serviceAvailable;
  final int nearbyBeauticiansCount;
  final String? locationMessage;
  final int unreadNotificationsCount;
  final int cartCount;
  final String bannerImage;
  final List<PromotionalBanner> banners;
  final List<PromotionalBanner> middleBanners;
  final List<PromotionalBanner> bottomBanners;
  final List<ServiceCategory> categories;
  final List<HomeServiceSection> featuredSections;
  final List<NearbyService> nearby;

  const HomeContent({
    required this.userName,
    required this.location,
    this.locationTitle,
    this.fullAddress,
    this.isCurrentLocation = false,
    this.serviceAvailable = true,
    this.nearbyBeauticiansCount = 0,
    this.locationMessage,
    this.unreadNotificationsCount = 0,
    this.cartCount = 0,
    required this.bannerImage,
    this.banners = const [],
    this.middleBanners = const [],
    this.bottomBanners = const [],
    required this.categories,
    this.featuredSections = const [],
    required this.nearby,
  });
}
