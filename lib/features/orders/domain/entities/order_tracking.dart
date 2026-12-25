enum TrackingStepStatus { done, current, pending }

class TrackingStep {
  final String title;
  final DateTime? timestamp;
  final TrackingStepStatus status;

  const TrackingStep({
    required this.title,
    required this.status,
    this.timestamp,
  });

  factory TrackingStep.fromJson(Map<String, dynamic> json) {
    final s = (json['status'] ?? 'pending').toString().toLowerCase();
    final stepStatus = switch (s) {
      'done' || 'completed' || 'true' => TrackingStepStatus.done,
      'current' || 'active' || 'in_progress' => TrackingStepStatus.current,
      _ => TrackingStepStatus.pending,
    };
    final ts = (json['timestamp'] ?? json['time'] ?? json['date'])?.toString();
    return TrackingStep(
      title: (json['title'] ?? json['label'] ?? json['step'] ?? '').toString(),
      status: stepStatus,
      timestamp: ts != null ? DateTime.tryParse(ts) : null,
    );
  }
}

class OrderTracking {
  final String orderCode;
  final String productName;
  final String? image;
  final DateTime placedAt;
  final DateTime estimatedDelivery;
  final List<TrackingStep> steps;
  final String recipient;
  final String address;
  final String? trackingId;
  final String? otp;
  final String? deliveryPartnerName;
  final String? deliveryPartnerPhone;

  const OrderTracking({
    required this.orderCode,
    required this.productName,
    required this.image,
    required this.placedAt,
    required this.estimatedDelivery,
    required this.steps,
    required this.recipient,
    required this.address,
    this.trackingId,
    this.otp,
    this.deliveryPartnerName,
    this.deliveryPartnerPhone,
  });

  factory OrderTracking.fromJson(
    Map<String, dynamic> json, {
    String fallbackOrderCode = '',
    String fallbackProductName = '',
  }) {
    final data = json['order'] is Map<String, dynamic>
        ? json['order'] as Map<String, dynamic>
        : (json['tracking'] is Map<String, dynamic>
            ? json['tracking'] as Map<String, dynamic>
            : json);

    final code = (data['order_id'] ??
            data['orderCode'] ??
            data['id'] ??
            fallbackOrderCode)
        .toString();

    final rawTimeline = data['timeline'] ?? data['steps'];
    final steps = rawTimeline is List
        ? rawTimeline
            .whereType<Map<String, dynamic>>()
            .map(TrackingStep.fromJson)
            .toList()
        : <TrackingStep>[];

    final placedRaw = (data['created_at'] ?? data['placed_at'])?.toString();
    final placedAt =
        placedRaw != null ? (DateTime.tryParse(placedRaw) ?? DateTime.now()) : DateTime.now();

    final estRaw = data['estimated_delivery']?.toString();
    final est = estRaw != null
        ? (DateTime.tryParse(estRaw) ?? placedAt.add(const Duration(days: 5)))
        : placedAt.add(const Duration(days: 5));

    final partner = data['delivery_partner'] is Map<String, dynamic>
        ? data['delivery_partner'] as Map<String, dynamic>
        : null;

    return OrderTracking(
      orderCode: code,
      productName: (data['product_name'] ?? fallbackProductName).toString(),
      image: data['image']?.toString(),
      placedAt: placedAt,
      estimatedDelivery: est,
      steps: steps,
      recipient:
          (data['customer_name'] ?? data['recipient'] ?? 'Customer').toString(),
      address: (data['address'] ?? '').toString(),
      trackingId: data['tracking_id']?.toString(),
      otp: data['otp']?.toString(),
      deliveryPartnerName:
          (partner?['name'] ?? data['delivery_partner_name'])?.toString(),
      deliveryPartnerPhone:
          (partner?['phone'] ?? data['delivery_partner_phone'])?.toString(),
    );
  }
}
