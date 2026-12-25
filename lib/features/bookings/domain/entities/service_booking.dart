import '../../../../core/network/api_endpoints.dart';
import '../../../checkout/domain/entities/booking_draft.dart';
import '../../../services/domain/entities/additional_charge.dart';
import 'beautician.dart';

enum BookingStatus {
  confirmed,
  pending,
  completed,
  cancelled;

  static BookingStatus fromString(String? value) {
    switch (value?.toLowerCase().trim()) {
      case 'confirmed':
      case 'accepted':
        return BookingStatus.confirmed;
      case 'completed':
      case 'done':
        return BookingStatus.completed;
      case 'cancelled':
      case 'canceled':
        return BookingStatus.cancelled;
      case 'pending':
      default:
        return BookingStatus.pending;
    }
  }
}

/// One service line inside a booked appointment.
class BookedService {
  final int serviceId;
  final String name;
  final int quantity;
  final double price;
  final int durationMinutes;
  final String? image;

  const BookedService({
    required this.serviceId,
    required this.name,
    this.quantity = 1,
    required this.price,
    required this.durationMinutes,
    this.image,
  });

  double get lineTotal => price * quantity;

  static double _num(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

  static int _int(dynamic v, int fallback) =>
      v is int ? v : int.tryParse('$v') ?? fallback;

  /// Returns null when the entry has no usable service id.
  static BookedService? tryParse(Map<String, dynamic> json) {
    final id = _int(json['service_id'] ?? json['id'], -1);
    final rawName = json['service_name'] ?? json['name'] ?? json['title'];
    // The API may list services by name and qty only (no id).
    if (id < 0 && rawName == null) return null;
    return BookedService(
      serviceId: id,
      name: (rawName ?? 'Service').toString(),
      quantity: _int(json['quantity'] ?? json['qty'], 1).clamp(1, 99),
      price: _num(json['price'] ?? json['unit_price'] ?? json['amount']),
      durationMinutes: _int(json['duration_minutes'] ?? json['duration'], 45),
      image: ApiEndpoints.resolveServiceImage(json['image']),
    );
  }
}

class ServiceBooking {
  final String id;
  final String? bookingId;
  final String serviceName;
  final String? image;
  final String beauticianName;
  final String beauticianRole;
  final String? beauticianImage;
  final double beauticianRating;
  final int beauticianExperience;
  final List<String> beauticianSkills;
  final DateTime dateTime;
  final double price;
  final int durationMinutes;
  final BookingStatus status;
  final String? address;
  final String? city;
  final String? otp;
  final String? paymentMethod;
  final String? formattedDate;
  final String? formattedTime;
  final String? customerName;
  final String? customerPhone;
  final double? subtotal;
  final double? gstAmount;
  final double? servicesPrice;
  final double? extraCharges;
  final String? extraReason;
  final List<AdditionalCharge> additionalCharges;
  final int? serviceId;
  final DateTime? createdAt;
  final String? specialInstructions;

  /// Star rating already given by the customer (0 = not rated).
  final int rating;

  /// Services in this appointment as sent by the API. May be empty when the
  /// server only describes the booking by its main service; use
  /// [displayServices] for rendering.
  final List<BookedService> services;

  ServiceBooking withServices(List<BookedService> list) => ServiceBooking(
    id: id,
    bookingId: bookingId,
    serviceName: list.isEmpty ? serviceName : list.map((s) => s.quantity > 1 ? "${s.name} (x${s.quantity})" : s.name).join(", "),
    image: image,
    beauticianName: beauticianName,
    beauticianRole: beauticianRole,
    beauticianImage: beauticianImage,
    beauticianRating: beauticianRating,
    beauticianExperience: beauticianExperience,
    beauticianSkills: beauticianSkills,
    dateTime: dateTime,
    price: price,
    durationMinutes: durationMinutes,
    status: status,
    address: address,
    city: city,
    otp: otp,
    paymentMethod: paymentMethod,
    formattedDate: formattedDate,
    formattedTime: formattedTime,
    customerName: customerName,
    customerPhone: customerPhone,
    subtotal: subtotal,
    gstAmount: gstAmount,
    servicesPrice: servicesPrice,
    extraCharges: extraCharges,
    extraReason: extraReason,
    additionalCharges: additionalCharges,
    serviceId: serviceId,
    createdAt: createdAt,
    specialInstructions: specialInstructions,
    rating: rating,
    services: list,
  );

  /// The services to show: the API list, or the single main service.
  List<BookedService> get displayServices {
    if (services.isNotEmpty) return services;
    // The API may only give one combined "A, B (x3), C" name: split it.
    final parts = serviceName
        .split(RegExp(r",\s+"))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.length > 1) {
      return [
        for (final p in parts)
          BookedService(
            serviceId: -1,
            name: p.replaceFirst(RegExp(r"\s*\(x\d+\)\s*$"), ""),
            quantity:
                int.tryParse(
                  RegExp(r"\(x(\d+)\)\s*$").firstMatch(p)?.group(1) ?? "",
                ) ??
                1,
            price: 0,
            durationMinutes: durationMinutes,
          ),
      ];
    }
    final id = serviceId;
    if (id == null) return const [];
    return [
      BookedService(
        serviceId: id,
        name: serviceName,
        price: price,
        durationMinutes: durationMinutes,
        image: image,
      ),
    ];
  }

  const ServiceBooking({
    required this.id,
    this.bookingId,
    required this.serviceName,
    required this.image,
    required this.beauticianName,
    required this.beauticianRole,
    this.beauticianImage,
    this.beauticianRating = 0,
    this.beauticianExperience = 0,
    this.beauticianSkills = const [],
    required this.dateTime,
    required this.price,
    required this.durationMinutes,
    required this.status,
    this.address,
    this.city,
    this.otp,
    this.paymentMethod,
    this.formattedDate,
    this.formattedTime,
    this.customerName,
    this.customerPhone,
    this.subtotal,
    this.gstAmount,
    this.servicesPrice,
    this.extraCharges,
    this.extraReason,
    this.additionalCharges = const [],
    this.serviceId,
    this.createdAt,
    this.specialInstructions,
    this.rating = 0,
    this.services = const [],
  });

  factory ServiceBooking.fromJson(Map<String, dynamic> json) {
    final status = BookingStatus.fromString(json['status']?.toString());

    DateTime parsedDateTime = DateTime.now();
    final rawDate = json['booking_date'] ?? json['formatted_date'];
    if (rawDate != null) {
      final d = DateTime.tryParse(rawDate.toString());
      if (d != null) {
        int hour = 10;
        int minute = 0;
        final rawTime = json['booking_time'] ?? json['formatted_time'];
        if (rawTime != null) {
          final timeStr = rawTime.toString().trim();
          final parts = timeStr.split(':');
          if (parts.isNotEmpty) {
            hour = int.tryParse(parts[0]) ?? hour;
          }
          if (parts.length > 1) {
            final minPart = parts[1].replaceAll(RegExp(r'[^0-9]'), '');
            minute = int.tryParse(minPart) ?? 0;
            if (timeStr.toLowerCase().contains('pm') && hour < 12) {
              hour += 12;
            } else if (timeStr.toLowerCase().contains('am') && hour == 12) {
              hour = 0;
            }
          }
        }
        parsedDateTime = DateTime(d.year, d.month, d.day, hour, minute);
      }
    }

    final rawPrice = json['amount'] ?? json['subtotal'] ?? json['price'];
    final price = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse('$rawPrice') ?? 0.0;

    final nestedBeautician = json['beautician'] is Map
        ? Map<String, dynamic>.from(json['beautician'] as Map)
        : null;
    final bName =
        (json['beautician_name'] ??
                json['beauticianName'] ??
                nestedBeautician?['name'] ??
                (json['beautician_id'] != null
                    ? 'Nova Professional #${json['beautician_id']}'
                    : 'Nova Professional'))
            .toString();
    final bRole =
        (json['beautician_role'] ??
                json['beauticianRole'] ??
                nestedBeautician?['role'] ??
                'Beauty Expert')
            .toString();
    final rawBPic =
        (json['beautician_image'] ??
                json['beautician_profile_pic'] ??
                json['beautician_pic'] ??
                nestedBeautician?['profile_pic'] ??
                nestedBeautician?['photo'])
            ?.toString()
            .trim();
    final bImage = (rawBPic != null && rawBPic.isNotEmpty) ? rawBPic : null;
    final rawBRating =
        json['beautician_rating'] ?? nestedBeautician?['rating'];
    final bRating = rawBRating is num
        ? rawBRating.toDouble()
        : double.tryParse('$rawBRating') ?? 0.0;
    final rawBExp =
        json['beautician_experience'] ??
        nestedBeautician?['experience'] ??
        json['experience'];
    final bExperience = rawBExp is num
        ? rawBExp.toInt()
        : int.tryParse('$rawBExp') ?? 0;
    final bSkills = Beautician.parseSkills(
      json['beautician_skills'] ??
          nestedBeautician?['skills'] ??
          nestedBeautician?['specialties'] ??
          json['skills'],
    );

    final sName =
        (json['service_name'] ?? json['serviceName'] ?? 'Beauty Service')
            .toString();

    final id = '${json['id'] ?? json['booking_id'] ?? ''}';
    final bookingId = json['booking_id']?.toString();

    final subtotalVal = json['subtotal'] != null
        ? (json['subtotal'] is num
              ? (json['subtotal'] as num).toDouble()
              : double.tryParse('${json['subtotal']}'))
        : null;

    final gstVal = json['gst_amount'] != null
        ? (json['gst_amount'] is num
              ? (json['gst_amount'] as num).toDouble()
              : double.tryParse('${json['gst_amount']}'))
        : null;

    double? parseMoney(dynamic v) => v == null
        ? null
        : (v is num ? v.toDouble() : double.tryParse('$v'));

    final servicesPriceVal = parseMoney(
      json['services_price'] ?? json['service_price'] ?? json['base_amount'],
    );
    final additionalChargesList = AdditionalCharge.parseList(
      json['additional_charges'],
    );
    final serviceExtraPriceVal = parseMoney(json['service_extra_price']);
    final additionalTotalVal = parseMoney(json['additional_charges_total']);
    final additionalChargesSum = additionalChargesList.fold<double>(
      0.0,
      (sum, c) => sum + c.amount,
    );
    final extraPriceVal = parseMoney(
      json['extra_price'] ??
          json['service_extra_charges'] ??
          json['extra_charges'] ??
          json['extra_amount'],
    );
    // API mirrors the same extra charge across service_extra_price,
    // additional_charges_total, and extra_price — take the first positive
    // value instead of summing them (which triple-counts).
    final extraChargesVal = [
      serviceExtraPriceVal,
      additionalTotalVal,
      additionalChargesSum > 0 ? additionalChargesSum : null,
      extraPriceVal,
    ].firstWhere((v) => v != null && v > 0, orElse: () => null);
    final rawExtraReason = json['extra_reason']?.toString().trim();
    final extraReasonVal =
        (rawExtraReason != null && rawExtraReason.isNotEmpty)
        ? rawExtraReason
        : null;

    DateTime? createdDateTime;
    if (json['created_at'] != null) {
      createdDateTime = DateTime.tryParse(json['created_at'].toString());
    }

    final sId = json['service_id'] is int
        ? json['service_id'] as int
        : int.tryParse('${json['service_id']}');

    final rawServices =
        json['services'] ?? json['appointment_services'] ?? json['items'];
    final services = rawServices is List
        ? rawServices
              .whereType<Map<String, dynamic>>()
              .map(BookedService.tryParse)
              .whereType<BookedService>()
              .toList()
        : const <BookedService>[];

    final rawInstructions =
        (json['special_instructions'] ??
                json['instructions'] ??
                json['notes'])
            ?.toString()
            .trim();
    final specialInstructions =
        (rawInstructions != null && rawInstructions.isNotEmpty)
        ? rawInstructions
        : null;

    return ServiceBooking(
      services: services,
      id: id,
      bookingId: bookingId,
      serviceName: sName,
      image:
          ApiEndpoints.resolveServiceImage(json['image']) ??
          services.map((s) => s.image).whereType<String>().firstOrNull,
      beauticianName: bName,
      beauticianRole: bRole,
      beauticianImage: bImage,
      beauticianRating: bRating,
      beauticianExperience: bExperience,
      beauticianSkills: bSkills,
      dateTime: parsedDateTime,
      price: price,
      durationMinutes: json['duration_minutes'] is int
          ? json['duration_minutes'] as int
          : int.tryParse('${json['duration_minutes']}') ?? 45,
      status: status,
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      otp: json['otp']?.toString(),
      paymentMethod: json['payment_method']?.toString(),
      formattedDate: json['formatted_date']?.toString(),
      formattedTime: json['formatted_time']?.toString(),
      customerName: json['customer_name']?.toString(),
      customerPhone: json['customer_phone']?.toString(),
      subtotal: subtotalVal,
      gstAmount: gstVal,
      servicesPrice: servicesPriceVal,
      extraCharges: extraChargesVal,
      extraReason: extraReasonVal,
      additionalCharges: additionalChargesList,
      serviceId: sId,
      createdAt: createdDateTime,
      specialInstructions: specialInstructions,
      rating: json['rating'] is num
          ? (json['rating'] as num).round()
          : int.tryParse('${json['rating']}') ?? 0,
    );
  }

  /// Builds a new [BookingDraft] (without [BookingDraft.bookingId]) to rebook
  /// this service booking through the date/time & checkout flow.
  BookingDraft toRebookDraft() {
    final validServices = services.where((s) => s.serviceId > 0).toList();
    final totalDuration = validServices.isNotEmpty
        ? validServices.fold<int>(
            0,
            (sum, s) => sum + (s.durationMinutes * s.quantity),
          )
        : durationMinutes;
    final firstId = validServices.isNotEmpty
        ? validServices.first.serviceId
        : serviceId;
    return BookingDraft(
      serviceId: firstId,
      serviceName: serviceName,
      image: image,
      durationMinutes: totalDuration > 0 ? totalDuration : 45,
      price: price,
      beauticianName: beauticianName,
      beauticianRole: beauticianRole,
      beauticianRating: 4.9,
      address: address ?? '',
      services: validServices.isNotEmpty
          ? validServices
                .map(
                  (s) => <String, dynamic>{
                    'service_id': s.serviceId,
                    'quantity': s.quantity,
                    'name': s.name,
                    'price': s.price,
                    'duration_minutes': s.durationMinutes > 0
                        ? s.durationMinutes
                        : 45,
                    'image': s.image,
                  },
                )
                .toList()
          : null,
    );
  }
}
