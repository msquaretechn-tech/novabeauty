class Product {
  final String id;
  final String categoryId;
  final String brand;
  final String name;
  final String sizeLabel;
  final double rating;
  final int reviewCount;
  final double price;
  final double mrp;
  final String? image;
  final List<String> sizes;

  /// Extra search keywords (e.g. "facial") beyond the name and brand.
  final List<String> tags;

  const Product({
    required this.id,
    required this.categoryId,
    required this.brand,
    required this.name,
    required this.sizeLabel,
    required this.rating,
    required this.reviewCount,
    required this.price,
    required this.mrp,
    required this.image,
    required this.sizes,
    this.tags = const [],
  });

  int get discountPercent =>
      mrp <= 0 ? 0 : (((mrp - price) / mrp) * 100).round();
}
