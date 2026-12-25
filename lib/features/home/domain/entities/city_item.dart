/// Operational city returned by GET /api/v1/cities.
class CityItem {
  final int id;
  final String name;
  final String state;
  final String status;

  const CityItem({
    required this.id,
    required this.name,
    required this.state,
    this.status = 'active',
  });

  factory CityItem.fromJson(Map<String, dynamic> json) {
    return CityItem(
      id: json['id'] is int ? json['id'] as int : int.tryParse('${json['id']}') ?? 0,
      name: json['name']?.toString() ?? '',
      state: json['state']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'state': state,
    'status': status,
  };
}
