import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/home_content.dart';

class NearbyServiceModel extends NearbyService {
  const NearbyServiceModel({
    required super.id,
    required super.name,
    required super.image,
    required super.rating,
    required super.reviewCount,
    required super.durationMinutes,
    required super.price,
    required super.beauticianName,
    required super.beauticianRole,
    super.offerPercentage,
    super.offerText,
    super.availableInCity,
  });

  factory NearbyServiceModel.fromJson(Map<String, dynamic> json) {
    final offerPercentage = json['offer_percentage'] is int
        ? json['offer_percentage'] as int
        : int.tryParse('${json['offer_percentage']}') ?? 0;
    return NearbyServiceModel(
      id: '${json['id'] ?? ''}',
      name: (json['name'] ?? '') as String,
      image: ApiEndpoints.resolveServiceImage(json['image']),
      rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
      reviewCount: json['reviewCount'] is int
          ? json['reviewCount'] as int
          : int.tryParse('${json['review_count'] ?? json['reviewCount']}') ?? 0,
      durationMinutes: parseDurationMinutes(
        json['duration'],
        rawMinutes: json['durationMinutes'] ?? json['duration_minutes'],
        fallback: 30,
      ),
      price: (json['price'] as num?)?.toDouble() ??
          double.tryParse('${json['price']}') ??
          0,
      beauticianName: (json['beauticianName'] ??
              json['beautician_name'] ??
              'Certified Specialist')
          as String,
      beauticianRole: (json['beauticianRole'] ??
              json['beautician_role'] ??
              json['category'] ??
              'Beauty Expert')
          as String,
      offerPercentage: offerPercentage,
      offerText: (json['offer_text'] as String?)?.trim(),
      availableInCity: json['available_in_city'] as bool? ?? true,
    );
  }
}
