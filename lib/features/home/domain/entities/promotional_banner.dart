class PromotionalBanner {
  final int id;
  final String image;
  final String? title;
  final String? position;
  final String? link;
  final int? sortOrder;

  const PromotionalBanner({
    required this.id,
    required this.image,
    this.title,
    this.position,
    this.link,
    this.sortOrder,
  });

  factory PromotionalBanner.fromJson(Map<String, dynamic> json) {
    return PromotionalBanner(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      image: (json['image'] ?? '') as String,
      title: json['title'] as String?,
      position: json['position'] as String?,
      link: json['link'] as String?,
      sortOrder: json['sort_order'] is int
          ? json['sort_order'] as int
          : int.tryParse('${json['sort_order']}'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'image': image,
    if (title != null) 'title': title,
    if (position != null) 'position': position,
    if (link != null) 'link': link,
    if (sortOrder != null) 'sort_order': sortOrder,
  };
}
