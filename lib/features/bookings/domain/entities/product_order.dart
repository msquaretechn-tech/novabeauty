enum ProductOrderStatus { delivered, shipped, processing }

class ProductOrder {
  final String code;
  final String productName;
  final String? image;
  final int quantity;
  final DateTime placedAt;
  final double price;
  final ProductOrderStatus status;
  final int rating;

  const ProductOrder({
    required this.code,
    required this.productName,
    required this.image,
    required this.quantity,
    required this.placedAt,
    required this.price,
    required this.status,
    this.rating = 0,
  });

  factory ProductOrder.fromJson(Map<String, dynamic> json) {
    final code = (json['order_id'] ?? json['orderCode'] ?? json['id'] ?? '')
        .toString();

    String name =
        (json['product_names'] ??
                json['product_name'] ??
                json['productName'] ??
                '')
            .toString();
    int qty = json['quantity'] is int
        ? json['quantity'] as int
        : int.tryParse('${json['quantity']}') ?? 1;
    String? img = json['image']?.toString();

    if (json['items'] is List && (json['items'] as List).isNotEmpty) {
      final first = (json['items'] as List).first;
      if (first is Map<String, dynamic>) {
        if (name.isEmpty) {
          name = (first['name'] ?? first['product_name'] ?? 'Product Order')
              .toString();
        }
        qty = first['quantity'] is int
            ? first['quantity'] as int
            : int.tryParse('${first['quantity']}') ?? qty;
        img ??= first['image']?.toString();
      }
    }
    if (name.isEmpty) name = 'Product Order';

    final rawPrice =
        json['total_amount'] ??
        json['total'] ??
        json['amount'] ??
        json['price'] ??
        0;
    final price = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse('$rawPrice') ?? 0.0;

    final rawDate =
        (json['created_at'] ?? json['placed_at'] ?? json['placedAt'])
            ?.toString();
    final placedAt = rawDate != null
        ? (DateTime.tryParse(rawDate) ?? DateTime.now())
        : DateTime.now();

    final statusStr = (json['status'] ?? 'pending').toString().toLowerCase();
    final status = switch (statusStr) {
      'delivered' || 'completed' => ProductOrderStatus.delivered,
      'shipped' ||
      'assigned' ||
      'out_for_delivery' => ProductOrderStatus.shipped,
      _ => ProductOrderStatus.processing,
    };

    return ProductOrder(
      code: code,
      productName: name,
      image: img,
      quantity: qty,
      placedAt: placedAt,
      price: price,
      status: status,
      rating: json['rating'] is num
          ? (json['rating'] as num).round()
          : int.tryParse('${json['rating']}') ?? 0,
    );
  }
}
