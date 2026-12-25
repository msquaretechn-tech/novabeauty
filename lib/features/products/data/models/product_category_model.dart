import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/product_category.dart';

class ProductCategoryModel extends ProductCategory {
  const ProductCategoryModel({
    required super.id,
    required super.name,
    super.slug,
    super.productCount,
    super.image,
  });

  factory ProductCategoryModel.fromJson(Map<String, dynamic> json) {
    final rawName =
        (json['name'] ?? json['category'] ?? json['title'] ?? '').toString();
    final rawId = rawName.isNotEmpty
        ? rawName
        : (json['id'] ?? '').toString();
    final rawCount = json['product_count'];
    final count = rawCount is int ? rawCount : int.tryParse('$rawCount');
    return ProductCategoryModel(
      id: rawId,
      name: rawName,
      slug: json['slug']?.toString(),
      productCount: count,
      image: ApiEndpoints.resolveProductImage(json['image']),
    );
  }
}
