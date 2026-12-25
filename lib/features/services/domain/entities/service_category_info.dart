import '../../../../core/network/api_endpoints.dart';

/// A top-level service group shown on the All Services screen.
class ServiceCategoryInfo {
  final String id;
  final String name;
  final String subtitle;
  final String? image;

  const ServiceCategoryInfo({
    required this.id,
    required this.name,
    required this.subtitle,
    this.image,
  });

  /// Screen title used when this category's services are listed.
  String get listTitle =>
      id.toLowerCase() == 'facial' || name.toLowerCase() == 'facial'
          ? 'Facial Treatment'
          : name;

  factory ServiceCategoryInfo.fromJson(Map<String, dynamic> json) {
    final rawName = (json['name'] ?? '').toString().trim();
    final clean = rawName.replaceAll('-', ' ').trim();
    final displayName = clean.isEmpty
        ? 'Service'
        : clean
            .split(' ')
            .where((w) => w.isNotEmpty)
            .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
            .join(' ');

    final rawSubtitle = (json['subtitle'] ?? '').toString().trim();
    final rawCount =
        json['service_count'] ?? json['services_count'] ?? json['count'];
    final count = rawCount is int
        ? rawCount
        : int.tryParse('${rawCount ?? ''}');
    final subtitle = rawSubtitle.isNotEmpty
        ? rawSubtitle
        : (count != null && count > 0
              ? '$count ${count == 1 ? 'Service' : 'Services'}'
              : 'Explore services');

    return ServiceCategoryInfo(
      id: rawName.isNotEmpty ? rawName : '${json['id'] ?? ''}',
      name: displayName,
      subtitle: subtitle,
      image: ApiEndpoints.resolveServiceImage(json['image']),
    );
  }
}
