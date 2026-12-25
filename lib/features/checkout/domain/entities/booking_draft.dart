/// A service booking being assembled across reschedule -> summary -> payment.
class BookingDraft {
  final dynamic serviceId;
  final String serviceName;
  final String? image;
  final int durationMinutes;
  final double price;
  final int? beauticianId;
  final String beauticianName;
  final String beauticianRole;
  final double beauticianRating;
  final String address;
  final dynamic addressId;
  final DateTime? dateTime;
  final int quantity;
  final String? couponCode;
  final List<Map<String, dynamic>>? services;
  final String? bookingId;
  final bool fromCart;
  final String? specialInstructions;

  const BookingDraft({
    this.serviceId,
    required this.serviceName,
    required this.image,
    required this.durationMinutes,
    required this.price,
    this.beauticianId,
    required this.beauticianName,
    required this.beauticianRole,
    required this.beauticianRating,
    required this.address,
    this.addressId,
    this.dateTime,
    this.quantity = 1,
    this.couponCode,
    this.services,
    this.bookingId,
    this.fromCart = false,
    this.specialInstructions,
  });

  BookingDraft withDateTime(DateTime value) => BookingDraft(
    serviceId: serviceId,
    serviceName: serviceName,
    image: image,
    durationMinutes: durationMinutes,
    price: price,
    beauticianId: beauticianId,
    beauticianName: beauticianName,
    beauticianRole: beauticianRole,
    beauticianRating: beauticianRating,
    address: address,
    addressId: addressId,
    dateTime: value,
    quantity: quantity,
    couponCode: couponCode,
    services: services,
    bookingId: bookingId,
    fromCart: fromCart,
    specialInstructions: specialInstructions,
  );

  BookingDraft copyWith({
    dynamic serviceId,
    String? serviceName,
    String? image,
    int? durationMinutes,
    double? price,
    int? beauticianId,
    String? beauticianName,
    String? beauticianRole,
    double? beauticianRating,
    String? address,
    dynamic addressId,
    bool clearAddressId = false,
    DateTime? dateTime,
    int? quantity,
    String? couponCode,
    List<Map<String, dynamic>>? services,
    bool? fromCart,
    String? specialInstructions,
  }) => BookingDraft(
    serviceId: serviceId ?? this.serviceId,
    serviceName: serviceName ?? this.serviceName,
    image: image ?? this.image,
    durationMinutes: durationMinutes ?? this.durationMinutes,
    price: price ?? this.price,
    beauticianId: beauticianId ?? this.beauticianId,
    beauticianName: beauticianName ?? this.beauticianName,
    beauticianRole: beauticianRole ?? this.beauticianRole,
    beauticianRating: beauticianRating ?? this.beauticianRating,
    address: address ?? this.address,
    addressId: clearAddressId ? null : (addressId ?? this.addressId),
    dateTime: dateTime ?? this.dateTime,
    quantity: quantity ?? this.quantity,
    couponCode: couponCode ?? this.couponCode,
    services: services ?? this.services,
    bookingId: bookingId,
    fromCart: fromCart ?? this.fromCart,
    specialInstructions: specialInstructions ?? this.specialInstructions,
  );
}
