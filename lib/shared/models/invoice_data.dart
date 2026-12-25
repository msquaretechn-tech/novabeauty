class InvoiceParty {
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final String? city;

  const InvoiceParty({
    required this.name,
    this.phone,
    this.email,
    this.address,
    this.city,
  });

  factory InvoiceParty.fromJson(dynamic raw) {
    if (raw is String) {
      return InvoiceParty(name: raw);
    }
    if (raw is! Map<String, dynamic>) {
      return const InvoiceParty(name: 'Customer');
    }
    return InvoiceParty(
      name: (raw['name'] ?? raw['customer_name'] ?? 'Customer').toString(),
      phone: raw['phone']?.toString(),
      email: raw['email']?.toString(),
      address: raw['address']?.toString(),
      city: raw['city']?.toString(),
    );
  }
}

class InvoiceLineItem {
  final String name;
  final int quantity;
  final double price;
  final double total;
  final String? duration;

  const InvoiceLineItem({
    required this.name,
    required this.quantity,
    required this.price,
    required this.total,
    this.duration,
  });

  factory InvoiceLineItem.fromJson(Map<String, dynamic> json) {
    final qty = _parseInt(json['quantity'] ?? json['qty'], fallback: 1);
    final unitPrice = _parseDouble(json['price'] ?? json['unit_price']);
    final rawTotal = _parseDouble(json['total'] ?? json['amount']);
    return InvoiceLineItem(
      name: (json['name'] ?? json['title'] ?? json['service_name'] ?? 'Item')
          .toString(),
      quantity: qty,
      price: unitPrice > 0 ? unitPrice : (qty > 0 ? rawTotal / qty : rawTotal),
      total: rawTotal > 0 ? rawTotal : unitPrice * qty,
      duration: json['duration']?.toString(),
    );
  }
}

class InvoiceSummary {
  final double subtotal;
  final double discount;
  final String? couponCode;
  final double gstAmount;
  final double deliveryFee;
  final double walletUsed;
  final double total;

  const InvoiceSummary({
    required this.subtotal,
    this.discount = 0,
    this.couponCode,
    this.gstAmount = 0,
    this.deliveryFee = 0,
    this.walletUsed = 0,
    required this.total,
  });

  factory InvoiceSummary.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? root,
  }) {
    final src = json;
    final fallback = root ?? const <String, dynamic>{};
    return InvoiceSummary(
      subtotal: _parseDouble(src['subtotal'] ?? fallback['subtotal']),
      discount: _parseDouble(
        src['discount'] ??
            src['coupon_discount'] ??
            fallback['discount'] ??
            fallback['coupon_discount'],
      ),
      couponCode: (src['coupon_code'] ?? fallback['coupon_code'])?.toString(),
      gstAmount: _parseDouble(
        src['gst_amount'] ??
            src['gst'] ??
            src['tax'] ??
            fallback['gst_amount'],
      ),
      deliveryFee: _parseDouble(
        src['delivery_fee'] ?? src['shipping'] ?? fallback['delivery_fee'],
      ),
      walletUsed: _parseDouble(src['wallet_used'] ?? fallback['wallet_used']),
      total: _parseDouble(
        src['total'] ??
            src['total_amount'] ??
            src['grand_total'] ??
            fallback['total'] ??
            fallback['total_amount'],
      ),
    );
  }
}

class InvoiceData {
  final String invoiceNumber;
  final String invoiceDate;
  final String? referenceId;
  final String? status;
  final String paymentMethod;
  final InvoiceParty? billTo;
  final List<InvoiceLineItem> items;
  final InvoiceSummary summary;

  const InvoiceData({
    required this.invoiceNumber,
    required this.invoiceDate,
    this.referenceId,
    this.status,
    required this.paymentMethod,
    this.billTo,
    required this.items,
    required this.summary,
  });

  factory InvoiceData.fromJson(Map<String, dynamic> raw) {
    final map = raw['invoice'] is Map<String, dynamic>
        ? raw['invoice'] as Map<String, dynamic>
        : raw['data'] is Map<String, dynamic>
            ? raw['data'] as Map<String, dynamic>
            : raw;

    final rawItems = map['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(InvoiceLineItem.fromJson)
              .toList()
        : const <InvoiceLineItem>[];

    final summaryJson = map['summary'] is Map<String, dynamic>
        ? map['summary'] as Map<String, dynamic>
        : map;

    return InvoiceData(
      invoiceNumber: (map['invoice_number'] ?? map['invoice_no'] ?? '')
          .toString(),
      invoiceDate: (map['invoice_date'] ?? map['date'] ?? '').toString(),
      referenceId:
          (map['booking_id'] ?? map['order_id'])?.toString(),
      status: map['status']?.toString(),
      paymentMethod:
          (map['payment_method'] ?? 'Cash on Delivery').toString(),
      billTo: map['bill_to'] != null
          ? InvoiceParty.fromJson(map['bill_to'])
          : null,
      items: items,
      summary: InvoiceSummary.fromJson(summaryJson, root: map),
    );
  }
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  return int.tryParse('${value ?? ''}') ?? fallback;
}

double _parseDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse('${value ?? ''}') ?? 0;
}
