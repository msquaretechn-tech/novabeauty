class OfferBanner {
  final String tag;
  final String title;
  final String subtitle;
  final String? image;

  const OfferBanner({
    required this.tag,
    required this.title,
    required this.subtitle,
    this.image,
  });
}

class Coupon {
  final String code;
  final String title;
  final String condition;
  final double minOrderAmount;
  final bool isApplicable;

  const Coupon({
    required this.code,
    required this.title,
    required this.condition,
    this.minOrderAmount = 0,
    this.isApplicable = true,
  });

  factory Coupon.fromJson(Map<String, dynamic> json) {
    final subtitle = (json['subtitle'] ?? '').toString().trim();
    final minOrder = json['min_order_amount'] is num
        ? (json['min_order_amount'] as num).toDouble()
        : double.tryParse('${json['min_order_amount']}') ?? 0;
    final maxDiscount = json['max_discount_amount'] is num
        ? (json['max_discount_amount'] as num).toDouble()
        : double.tryParse('${json['max_discount_amount']}');

    final parts = <String>[
      if (subtitle.isNotEmpty) subtitle,
      if (minOrder > 0) 'Min order ₹${minOrder.toInt()}',
      if (maxDiscount != null && maxDiscount > 0)
        'Up to ₹${maxDiscount.toInt()} off',
    ];

    return Coupon(
      code: (json['code'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      condition: parts.isNotEmpty ? parts.join(' · ') : 'Valid at checkout',
      minOrderAmount: minOrder,
      isApplicable: json['is_applicable'] != false,
    );
  }
}

class ComboDeal {
  final String id;
  final String title;
  final double price;
  final double mrp;
  final List<String?> images;

  const ComboDeal({
    required this.id,
    required this.title,
    required this.price,
    required this.mrp,
    required this.images,
  });

  double get savings => mrp - price;
}

class OffersContent {
  final OfferBanner banner;
  final List<Coupon> coupons;
  final List<ComboDeal> combos;

  const OffersContent({
    required this.banner,
    required this.coupons,
    required this.combos,
  });
}
