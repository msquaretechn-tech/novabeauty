class Address {
  final String id;
  final String label;
  final String name;
  final String line;
  final String phone;
  final bool isDefault;
  final String? city;
  final String? landmark;
  final double? lat;
  final double? lng;
  final int? userId;
  final DateTime? createdAt;

  const Address({
    required this.id,
    required this.label,
    required this.name,
    required this.line,
    required this.phone,
    this.isDefault = false,
    this.city,
    this.landmark,
    this.lat,
    this.lng,
    this.userId,
    this.createdAt,
  });

  /// Returns the full composed address string including landmark and city
  /// without duplicating the city if it is already present in [line].
  String get formattedFullAddress {
    final trimmedLine = line.trim();
    final trimmedLandmark = landmark?.trim() ?? '';
    final trimmedCity = city?.trim() ?? '';

    final parts = <String>[
      if (trimmedLine.isNotEmpty) trimmedLine,
      if (trimmedLandmark.isNotEmpty)
        trimmedLandmark.toLowerCase().startsWith('near ')
            ? trimmedLandmark
            : 'Near $trimmedLandmark',
      if (trimmedCity.isNotEmpty &&
          !trimmedLine.toLowerCase().contains(trimmedCity.toLowerCase()))
        trimmedCity,
    ];
    return parts.join(', ');
  }

  factory Address.fromJson(
    Map<String, dynamic> json, {
    String? defaultName,
    String? defaultPhone,
  }) {
    final rawLabel = (json['label'] as String?)?.trim();
    final displayLabel = (rawLabel != null && rawLabel.isNotEmpty)
        ? rawLabel.toUpperCase()
        : 'HOME';

    return Address(
      id: '${json['id'] ?? ''}',
      label: displayLabel,
      name: (json['name'] as String?) ?? defaultName ?? 'Priya Sharma',
      line: (json['full_address'] ?? json['line'] ?? '') as String,
      phone: (json['phone'] as String?) ?? defaultPhone ?? '+91 98765 43210',
      isDefault: json['is_default'] == true,
      city: json['city'] as String?,
      landmark: json['landmark'] as String?,
      lat: double.tryParse('${json['lat']}'),
      lng: double.tryParse('${json['lng']}'),
      userId: json['user_id'] is int
          ? json['user_id'] as int
          : int.tryParse('${json['user_id']}'),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'full_address': line,
    if (city != null) 'city': city,
    if (landmark != null) 'landmark': landmark,
    if (lat != null) 'lat': lat,
    if (lng != null) 'lng': lng,
    'label': label,
  };

  Address copyWith({
    String? id,
    String? label,
    String? name,
    String? line,
    String? phone,
    bool? isDefault,
    String? city,
    String? landmark,
    double? lat,
    double? lng,
    int? userId,
    DateTime? createdAt,
  }) => Address(
    id: id ?? this.id,
    label: label ?? this.label,
    name: name ?? this.name,
    line: line ?? this.line,
    phone: phone ?? this.phone,
    isDefault: isDefault ?? this.isDefault,
    city: city ?? this.city,
    landmark: landmark ?? this.landmark,
    lat: lat ?? this.lat,
    lng: lng ?? this.lng,
    userId: userId ?? this.userId,
    createdAt: createdAt ?? this.createdAt,
  );
}
