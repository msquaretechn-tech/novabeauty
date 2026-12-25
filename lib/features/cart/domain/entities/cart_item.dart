import '../../../../core/network/api_endpoints.dart';
import '../../../products/data/models/product_model.dart';
import '../../../products/domain/entities/product.dart';

class CartItem {
  final dynamic cartItemId;
  final String itemType;
  final Product product;
  final String size;
  final int quantity;
  final int durationMinutes;

  const CartItem({
    this.cartItemId,
    this.itemType = 'product',
    required this.product,
    required this.size,
    required this.quantity,
    this.durationMinutes = 0,
  });

  bool get isService => itemType.toLowerCase() == 'service';
  bool get isProduct => !isService;

  String get id =>
      cartItemId != null ? '$cartItemId' : '$itemType|${product.id}|$size';

  double get lineTotal => product.price * quantity;

  CartItem copyWith({dynamic cartItemId, int? quantity}) => CartItem(
    cartItemId: cartItemId ?? this.cartItemId,
    itemType: itemType,
    product: product,
    size: size,
    quantity: quantity ?? this.quantity,
    durationMinutes: durationMinutes,
  );

  static int _parseDuration(dynamic raw) {
    if (raw is int) return raw;
    if (raw == null) return 0;
    final str = raw.toString().toLowerCase();
    int mins = 0;
    final hrMatch = RegExp(r'(\d+)\s*(?:hr|hour)').firstMatch(str);
    final minMatch = RegExp(r'(\d+)\s*(?:min|minute)').firstMatch(str);
    if (hrMatch != null) mins += (int.tryParse(hrMatch.group(1)!) ?? 0) * 60;
    if (minMatch != null) mins += int.tryParse(minMatch.group(1)!) ?? 0;
    if (mins > 0) return mins;
    return int.tryParse(str.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final itemType = (json['item_type'] ?? 'product').toString().toLowerCase();
    final isService = itemType == 'service';

    final rawMap = isService && json['service'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(json['service'] as Map<String, dynamic>)
        : (json['product'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(
                  json['product'] as Map<String, dynamic>,
                )
              : <String, dynamic>{
                  'id':
                      json['item_id'] ??
                      json['service_id'] ??
                      json['product_id'] ??
                      json['id'] ??
                      '',
                  'name':
                      json['name'] ??
                      json['item_name'] ??
                      json['service_name'] ??
                      'Item',
                  'price': json['price'] ?? json['unit_price'] ?? 0,
                  'mrp': json['mrp'] ?? json['price'] ?? 0,
                  'image': json['image'],
                  'sizeLabel':
                      json['size'] ??
                      (isService
                          ? (json['duration'] ?? 'Service')
                          : 'Standard'),
                });

    if (isService && rawMap['image'] != null) {
      rawMap['image'] = ApiEndpoints.resolveServiceImage(rawMap['image']);
    }

    final product = ProductModel.fromJson(rawMap);
    final qty = json['quantity'] is int
        ? json['quantity'] as int
        : int.tryParse('${json['quantity']}') ?? 1;
    final durationMins = _parseDuration(
      json['duration_minutes'] ??
          json['durationMinutes'] ??
          json['duration'] ??
          rawMap['duration_minutes'] ??
          rawMap['duration'],
    );

    return CartItem(
      cartItemId:
          json['cart_item_id'] ??
          json['id'] ??
          json['cartItemId'] ??
          json['cart_id'],
      itemType: itemType,
      product: product,
      size: (json['size'] ?? product.sizeLabel).toString(),
      quantity: qty,
      durationMinutes: durationMins > 0 ? durationMins : (isService ? 45 : 0),
    );
  }
}
