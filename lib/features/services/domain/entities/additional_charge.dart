class AdditionalCharge {
  final int id;
  final String name;
  final String description;
  final double amount;
  final String? label;

  const AdditionalCharge({
    required this.id,
    required this.name,
    this.description = '',
    required this.amount,
    this.label,
  });

  factory AdditionalCharge.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount'];
    final parsedAmount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse('$rawAmount') ?? 0.0;
    final rawLabel = json['label']?.toString().trim();
    return AdditionalCharge(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      name: (json['name'] ?? 'Additional Charge').toString().trim(),
      description: (json['description'] ?? '').toString().trim(),
      amount: parsedAmount,
      label: (rawLabel != null && rawLabel.isNotEmpty) ? rawLabel : null,
    );
  }

  static List<AdditionalCharge> parseList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((m) => AdditionalCharge.fromJson(Map<String, dynamic>.from(m)))
        .where((c) => c.amount > 0)
        .toList();
  }
}
