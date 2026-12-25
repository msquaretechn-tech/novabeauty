enum NotificationCategory {
  booking,
  order,
  offer,
  wallet,
  general;

  static NotificationCategory fromString(String? value) {
    return NotificationCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => NotificationCategory.general,
    );
  }
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final NotificationCategory category;
  final DateTime createdAt;
  final bool isRead;
  final String? route;
  final String? imageUrl;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.createdAt,
    this.isRead = false,
    this.route,
    this.imageUrl,
  });

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      category: category,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      route: route,
      imageUrl: imageUrl,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'category': category.name,
    'createdAt': createdAt.toIso8601String(),
    'isRead': isRead,
    if (route != null) 'route': route,
    if (imageUrl != null) 'imageUrl': imageUrl,
  };

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      body: '${json['body'] ?? ''}',
      category: NotificationCategory.fromString(json['category']?.toString()),
      createdAt:
          DateTime.tryParse('${json['createdAt'] ?? ''}') ?? DateTime.now(),
      isRead: json['isRead'] == true,
      route: json['route']?.toString(),
      imageUrl: json['imageUrl']?.toString(),
    );
  }
}
