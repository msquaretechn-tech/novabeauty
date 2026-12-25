import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/product.dart';

class ProductModel extends Product {
  const ProductModel({
    required super.id,
    required super.categoryId,
    required super.brand,
    required super.name,
    required super.sizeLabel,
    required super.rating,
    required super.reviewCount,
    required super.price,
    required super.mrp,
    required super.image,
    required super.sizes,
    super.tags,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawId = '${json['id'] ?? json['product_id'] ?? ''}';
    final rawCategory =
        (json['categoryId'] ??
                json['category_id'] ??
                json['category'] ??
                'face-care')
            .toString()
            .toLowerCase()
            .replaceAll(' ', '-');
    final rawPrice = json['price'] ?? json['selling_price'] ?? 0;
    final parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse('$rawPrice') ?? 0.0;
    final rawMrp = json['mrp'] ?? json['original_price'] ?? parsedPrice;
    final parsedMrp = rawMrp is num
        ? rawMrp.toDouble()
        : double.tryParse('$rawMrp') ?? parsedPrice;
    final rawSize =
        (json['sizeLabel'] ?? json['size'] ?? json['unit'] ?? 'Standard')
            .toString();
    final rawSizes = json['sizes'] is List
        ? List<String>.from((json['sizes'] as List).map((e) => '$e'))
        : <String>[rawSize];
    final rawRating = json['rating'] ?? 4.8;
    final parsedRating = rawRating is num
        ? rawRating.toDouble()
        : double.tryParse('$rawRating') ?? 4.8;
    final rawReviews = json['reviewCount'] ?? json['review_count'] ?? 0;
    final parsedReviews = rawReviews is int
        ? rawReviews
        : int.tryParse('$rawReviews') ?? 0;

    return ProductModel(
      id: rawId,
      categoryId: rawCategory,
      brand: (json['brand'] ?? json['company'] ?? 'NOVA BEAUTY').toString(),
      name: (json['name'] ?? json['title'] ?? '').toString(),
      sizeLabel: rawSize,
      rating: parsedRating,
      reviewCount: parsedReviews,
      price: parsedPrice,
      mrp: parsedMrp,
      image: ApiEndpoints.resolveProductImage(json['image']),
      sizes: rawSizes,
      tags: json['tags'] is List
          ? List<String>.from((json['tags'] as List).map((e) => '$e'))
          : const [],
    );
  }
}
