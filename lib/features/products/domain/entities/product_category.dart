class ProductCategory {
  final String id;
  final String name;
  final String? slug;
  final int? productCount;
  final String? image;

  const ProductCategory({
    required this.id,
    required this.name,
    this.slug,
    this.productCount,
    this.image,
  });
}
