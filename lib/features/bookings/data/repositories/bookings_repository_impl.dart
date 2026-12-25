import '../../../../core/location/current_location_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../shared/models/invoice_data.dart';
import '../../domain/entities/beautician.dart';
import '../../domain/entities/product_order.dart';
import '../../domain/entities/service_booking.dart';
import '../../domain/entities/time_slot.dart';
import '../../domain/repositories/bookings_repository.dart';

/// Bookings repository with live appointments backend integration
/// and fallback to cached/seeded bookings when offline.
class BookingsRepositoryImpl implements BookingsRepository {
  final ApiClient? _apiClient;

  BookingsRepositoryImpl({ApiClient? apiClient}) : _apiClient = apiClient;

  ApiClient get _client => _apiClient ?? HttpApiClient.shared;

  final List<ServiceBooking> _bookings = [];

  static final List<ProductOrder> _orders = [];

  @override
  Future<List<ServiceBooking>> getServiceBookings({
    String? status = 'upcoming',
  }) async {
    try {
      final res = await _client.get(
        ApiEndpoints.appointments,
        query: {if (status != null && status.isNotEmpty) 'status': status},
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );

      if (res['success'] == true && res['appointments'] is List) {
        final list = (res['appointments'] as List)
            .whereType<Map<String, dynamic>>()
            .map(ServiceBooking.fromJson)
            .toList();
        return list;
      }
    } catch (_) {}

    return List.unmodifiable(_bookings);
  }

  @override
  Future<ServiceBooking?> getAppointmentDetails(String bookingId) async {
    try {
      final res = await _client.get(
        ApiEndpoints.appointmentDetails(bookingId),
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );

      if (res['success'] == true) {
        if (res['appointment'] is Map<String, dynamic>) {
          return ServiceBooking.fromJson(
            res['appointment'] as Map<String, dynamic>,
          );
        } else if (res['data'] is Map<String, dynamic>) {
          return ServiceBooking.fromJson(res['data'] as Map<String, dynamic>);
        }
      }
    } catch (_) {}

    for (final b in _bookings) {
      if (b.id == bookingId || b.bookingId == bookingId) return b;
    }
    return null;
  }

  @override
  Future<List<ProductOrder>> getProductOrders() async {
    if (AuthSession.isAuthenticated) {
      try {
        final res = await _client.get(
          ApiEndpoints.orders,
          query: {'page': '1', 'limit': '20'},
          headers: {
            if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
              'Authorization': 'Bearer ${AuthSession.token}',
          },
        );
        final raw = res['orders'] ?? res['data'];
        if (res['success'] == true && raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(ProductOrder.fromJson)
              .toList();
        }
      } catch (_) {}
    }
    return _orders;
  }

  @override
  Future<List<TimeSlot>> getTimeSlots(DateTime date, {String? city}) async {
    final cachedCity = CurrentLocationService.cached?.city.trim() ?? '';
    final userCity =
        AuthSession.currentUser?['city']?.toString().trim() ?? '';
    final queryCity = (city != null && city.trim().isNotEmpty)
        ? city.trim()
        : (cachedCity.isNotEmpty
              ? cachedCity
              : (userCity.isNotEmpty ? userCity : 'Lucknow'));
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    try {
      final res = await _client.get(
        ApiEndpoints.availableSlots,
        query: {'date': dateStr, 'city': queryCity},
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );

      if (res['success'] == true && res['slots'] is List) {
        final list = (res['slots'] as List)
            .whereType<Map<String, dynamic>>()
            .map(TimeSlot.fromJson)
            .toList();
        if (list.isNotEmpty) {
          return list;
        }
      }
      if (res['success'] == false && res['message'] != null) {
        throw ApiException(res['message'].toString());
      }
    } on ApiException {
      rethrow;
    } catch (_) {}

    return const [];
  }

  Future<List<Beautician>> getBeauticians({
    String? city,
    String status = 'active',
    int page = 1,
    int limit = 20,
  }) async {
    final cachedCity = CurrentLocationService.cached?.city.trim() ?? '';
    final userCity =
        AuthSession.currentUser?['city']?.toString().trim() ?? '';
    final queryCity = (city != null && city.trim().isNotEmpty)
        ? city.trim()
        : (cachedCity.isNotEmpty
              ? cachedCity
              : (userCity.isNotEmpty ? userCity : ''));

    try {
      final res = await _client.get(
        ApiEndpoints.beauticians,
        query: {
          if (queryCity.isNotEmpty) 'city': queryCity,
          if (status.isNotEmpty) 'status': status,
          'page': '$page',
          'limit': '$limit',
        },
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );
      final raw = res['beauticians'] ?? res['data'];
      if (res['success'] == true && raw is List) {
        return raw
            .whereType<Map>()
            .map((m) => Beautician.fromJson(Map<String, dynamic>.from(m)))
            .where((b) => b.name.isNotEmpty)
            .toList();
      }
    } catch (_) {}

    return const [];
  }

  @override
  Future<void> rescheduleBooking(String bookingId, DateTime dateTime) async {
    final dateStr =
        '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}';
    final timeStr =
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}:00';

    final res = await _client.post(
      ApiEndpoints.rescheduleAppointment(bookingId),
      headers: {
        if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
          'Authorization': 'Bearer ${AuthSession.token}',
      },
      body: {'booking_date': dateStr, 'booking_time': timeStr},
    );
    if (res['success'] != true) {
      throw ApiException(
        res['message']?.toString() ?? 'Could not reschedule appointment.',
      );
    }
  }

  @override
  Future<List<BookedService>> updateAppointmentServices(
    String bookingId, {
    required String action,
    required int serviceId,
    int quantity = 1,
  }) async {
    final Map<String, dynamic> res;
    final client = _client;
    if (client is! PatchApiClient) {
      throw const ApiException('Updating services is not available right now.');
    }
    try {
      res = await (client as PatchApiClient).patch(
        ApiEndpoints.appointmentServices(bookingId),
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
        body: {'action': action, 'service_id': serviceId, 'quantity': quantity},
      );
    } catch (_) {
      throw const ApiException(
        'Could not update appointment. Please check your network.',
      );
    }
    if (res['success'] != true) {
      throw ApiException(
        res['message']?.toString() ?? 'Could not update appointment services.',
      );
    }
    final appt = res['appointment'];
    final raw = appt is Map ? appt['services'] : null;
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => BookedService.tryParse(Map<String, dynamic>.from(e)))
        .whereType<BookedService>()
        .toList();
  }

  @override
  Future<void> submitReview(
    String bookingId, {
    required int rating,
    String? reviewText,
    String type = 'appointment',
  }) async {
    final res = await _client.post(
      ApiEndpoints.reviews,
      headers: {
        if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
          'Authorization': 'Bearer ${AuthSession.token}',
      },
      body: {
        'booking_id': bookingId,
        'type': type,
        'rating': rating,
        if (reviewText != null && reviewText.trim().isNotEmpty)
          'review_text': reviewText.trim(),
      },
    );
    if (res['success'] != true) {
      throw ApiException(
        res['message']?.toString() ?? 'Could not submit your rating.',
      );
    }
  }

  @override
  Future<void> cancelBooking(String id, {String? reason}) async {
    final res = await _client.post(
      ApiEndpoints.cancelAppointment(id),
      headers: {
        if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
          'Authorization': 'Bearer ${AuthSession.token}',
      },
      body: {if (reason != null && reason.isNotEmpty) 'reason': reason},
    );
    if (res['success'] != true) {
      throw ApiException(
        res['message']?.toString() ?? 'Could not cancel appointment.',
      );
    }
    _bookings.removeWhere((b) => b.id == id || b.bookingId == id);
  }

  @override
  Future<InvoiceData?> getAppointmentInvoice(String bookingId) async {
    try {
      final res = await _client.get(
        ApiEndpoints.appointmentInvoice(bookingId),
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );
      if (res['success'] == true) {
        return InvoiceData.fromJson(res);
      }
    } catch (_) {}
    return null;
  }
}
