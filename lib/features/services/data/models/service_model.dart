import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/additional_charge.dart';
import '../../domain/entities/service_item.dart';

class ServiceModel extends ServiceItem {
  const ServiceModel({
    required super.id,
    required super.categoryId,
    required super.filter,
    required super.name,
    required super.image,
    required super.heroImage,
    required super.rating,
    required super.reviewCount,
    required super.durationMinutes,
    required super.kit,
    required super.description,
    required super.details,
    required super.included,
    required super.ingredients,
    required super.price,
    required super.beauticianName,
    required super.beauticianRole,
    super.additionalCharges,
    super.additionalChargesTotal,
    super.extraChargesLabel,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    // 1. Duration parsing
    int durationMins = 45;
    if (json['durationMinutes'] is int) {
      durationMins = json['durationMinutes'] as int;
    } else if (json['duration'] != null) {
      final str = json['duration'].toString().toLowerCase();
      int parsedMinutes = 0;
      final hrMatch = RegExp(r'(\d+)\s*(?:hr|hour)').firstMatch(str);
      final minMatch = RegExp(r'(\d+)\s*(?:min|minute)').firstMatch(str);
      if (hrMatch != null) {
        parsedMinutes += (int.tryParse(hrMatch.group(1)!) ?? 0) * 60;
      }
      if (minMatch != null) {
        parsedMinutes += int.tryParse(minMatch.group(1)!) ?? 0;
      }
      if (parsedMinutes > 0) {
        durationMins = parsedMinutes;
      } else {
        final parsed = int.tryParse(str.replaceAll(RegExp(r'[^0-9]'), ''));
        if (parsed != null) durationMins = parsed;
      }
    }

    // 2. Included list parsing
    List<String> inc = [];
    if (json['included_list'] is List) {
      inc = (json['included_list'] as List).map((e) => e.toString()).toList();
    } else if (json['included'] is List) {
      inc = (json['included'] as List).map((e) => e.toString()).toList();
    } else if (json['included'] is String) {
      inc = (json['included'] as String)
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }

    // 3. Experts / Beautician parsing
    String expertRole =
        (json['experts'] ?? json['beauticianRole'] ?? 'Beauty Professional')
            .toString();
    String expertName =
        (json['beauticianName'] ?? 'Nova Beautician').toString();
    if (json['experts_list'] is List &&
        (json['experts_list'] as List).isNotEmpty) {
      expertName = (json['experts_list'] as List).first.toString();
    }

    // 4. Category ID
    final catId = (json['categoryId'] ?? json['category'] ?? 'all')
        .toString()
        .toLowerCase()
        .trim();

    // 5. Price
    final parsedPrice = json['price'] is num
        ? (json['price'] as num).toDouble()
        : double.tryParse('${json['price']}') ?? 0.0;

    // 6. Name
    final rawName =
        (json['name'] ?? '').toString().replaceAll(RegExp(r'\s+'), ' ').trim();

    // 7. Rating & Reviews
    final parsedRating = json['rating'] is num
        ? (json['rating'] as num).toDouble()
        : double.tryParse('${json['rating']}') ?? 4.8;
    final parsedReviews = json['reviewCount'] is int
        ? json['reviewCount'] as int
        : int.tryParse('${json['review_count']}') ?? 124;

    // 8. Description / About
    final desc =
        (json['about'] ?? json['description'] ?? '').toString().trim();

    final charges = AdditionalCharge.parseList(json['additional_charges']);
    final rawChargesTotal = json['additional_charges_total'];
    final chargesTotal = rawChargesTotal is num
        ? rawChargesTotal.toDouble()
        : double.tryParse('$rawChargesTotal') ??
              charges.fold<double>(0.0, (sum, c) => sum + c.amount);
    final rawExtraLabel = json['extra_charges_label']?.toString().trim();

    return ServiceModel(
      id: '${json['id'] ?? ''}',
      categoryId: catId,
      filter: (json['filter'] ?? catId).toString(),
      name: rawName,
      image: ApiEndpoints.resolveServiceImage(json['image']),
      heroImage: ApiEndpoints.resolveServiceImage(
        json['heroImage'] ?? json['image'],
      ),
      rating: parsedRating,
      reviewCount: parsedReviews,
      durationMinutes: durationMins,
      kit: (json['kit'] ?? 'Included').toString(),
      description: desc,
      details: (json['details'] ?? desc).toString(),
      included: inc,
      ingredients: json['ingredients'] is List
          ? List<String>.from(json['ingredients'] as List)
          : const [],
      price: parsedPrice,
      beauticianName: expertName,
      beauticianRole: expertRole,
      additionalCharges: charges,
      additionalChargesTotal: chargesTotal,
      extraChargesLabel: (rawExtraLabel != null && rawExtraLabel.isNotEmpty)
          ? rawExtraLabel
          : null,
    );
  }
}
