enum SearchFilter { all, services, products, combos }

enum SearchResultType { service, product, combo }

class SearchResult {
  final SearchResultType type;
  final String id;
  final String title;
  final String subtitle;
  final double price;
  final double? rating;
  final int? reviewCount;
  final String? image;

  /// The underlying ServiceItem, Product or ComboDeal, used for navigation.
  final Object payload;

  const SearchResult({
    required this.type,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.image,
    required this.payload,
    this.rating,
    this.reviewCount,
  });

  bool matches(SearchFilter filter) => switch (filter) {
    SearchFilter.all => true,
    SearchFilter.services => type == SearchResultType.service,
    SearchFilter.products => type == SearchResultType.product,
    SearchFilter.combos => type == SearchResultType.combo,
  };
}
