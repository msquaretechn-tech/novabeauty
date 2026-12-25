import '../../../../core/location/current_location_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../cart/domain/entities/cart_item.dart';
import '../../../profile/data/repositories/profile_repository_impl.dart';
import '../../domain/entities/booking_confirmation.dart';
import '../../domain/entities/booking_quote.dart';
import '../../domain/entities/coupon_apply_result.dart';
import '../../domain/entities/order_confirmation.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/repositories/checkout_repository.dart';

/// Validation or server rejection error during booking confirmation.
class BookingValidationException extends ApiException {
  const BookingValidationException(super.message);
}

/// Checkout repository with live appointments booking API integration.
class CheckoutRepositoryImpl implements CheckoutRepository {
  final ApiClient? _apiClient;

  const CheckoutRepositoryImpl({ApiClient? apiClient}) : _apiClient = apiClient;

  ApiClient get _client => _apiClient ?? HttpApiClient.shared;

  @override
  Future<CouponApplyResult> applyCouponDetails({
    required String code,
    required double cartTotal,
    String? city,
  }) async {
    final queryCity =
        city ?? (AuthSession.currentUser?['city'] as String?) ?? '';
    final body = {
      'coupon_code': code.trim(),
      'cart_total': cartTotal,
      if (queryCity.isNotEmpty) 'city': queryCity,
    };

    try {
      final res = await _client.post(
        ApiEndpoints.applyCoupon,
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
        body: body,
      );

      if (res['success'] == true) {
        return CouponApplyResult.fromJson(res);
      } else {
        return CouponApplyResult.failure(
          res['message']?.toString() ?? 'Invalid coupon code',
        );
      }
    } catch (e) {
      return CouponApplyResult.failure(
        'Could not verify coupon. Please check your network.',
      );
    }
  }

  @override
  Future<double?> applyCoupon(String code, double subtotal, {String? city}) async {
    final result = await applyCouponDetails(code: code, cartTotal: subtotal, city: city);
    return result.success && result.discountAmount > 0 ? result.discountAmount : null;
  }

  @override
  Future<BookingConfirmation> confirmBooking(
    BookingQuote quote,
    PaymentMethod method,
  ) async {
    final date = quote.draft.dateTime ?? DateTime.now();
    final bookingDate =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final bookingTime =
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:00';

    // Resolve address_id
    int addressId = 1;
    final activeCity =
        (CurrentLocationService.cached?.city.trim().isNotEmpty == true)
        ? CurrentLocationService.cached!.city.trim()
        : (AuthSession.currentUser?['city']?.toString().trim() ?? '');
    bool resolvedAddress = false;
    if (quote.draft.addressId != null) {
      if (activeCity.isNotEmpty && AuthSession.isAuthenticated) {
        try {
          final addresses = await ProfileRepositoryImpl.shared.getAddresses();
          final matching = addresses
              .where(
                (a) =>
                    (a.city ?? '').trim().toLowerCase() ==
                    activeCity.toLowerCase(),
              )
              .toList();
          final draftId = '${quote.draft.addressId}';
          final exact = matching.where((a) => a.id == draftId).firstOrNull;
          if (exact != null) {
            addressId = int.tryParse(exact.id) ?? 1;
            resolvedAddress = true;
          } else if (matching.isNotEmpty) {
            final fallback = matching.firstWhere(
              (a) => a.isDefault,
              orElse: () => matching.first,
            );
            addressId = int.tryParse(fallback.id) ?? 1;
            resolvedAddress = true;
          } else if (addresses.any((a) => a.id == draftId)) {
            throw BookingValidationException(
              'Please add a service address in $activeCity before booking.',
            );
          }
        } on BookingValidationException {
          rethrow;
        } catch (_) {}
      }
      if (!resolvedAddress) {
        addressId = int.tryParse('${quote.draft.addressId}') ?? 1;
        resolvedAddress = true;
      }
    }
    if (!resolvedAddress) {
      bool foundAddress = false;
      try {
        final addresses = await ProfileRepositoryImpl.shared.getAddresses();
        final matching = activeCity.isEmpty
            ? addresses
            : addresses
                  .where(
                    (a) =>
                        (a.city ?? '').trim().toLowerCase() ==
                        activeCity.toLowerCase(),
                  )
                  .toList();
        if (matching.isNotEmpty) {
          final defaultAddr = matching.firstWhere(
            (a) => a.isDefault,
            orElse: () => matching.first,
          );
          addressId = int.tryParse(defaultAddr.id) ?? 1;
          foundAddress = true;
        }
      } catch (_) {}
      if (!foundAddress && AuthSession.isAuthenticated) {
        if (activeCity.isNotEmpty) {
          throw BookingValidationException(
            'Please add a service address in $activeCity before booking.',
          );
        }
        if (quote.draft.address.trim().isEmpty) {
          throw const BookingValidationException(
            'Please add a service address before booking.',
          );
        }
      }
    }

    // Resolve services (sanitize to exact API shape: service_id + quantity)
    List<Map<String, dynamic>> servicesList = [];
    if (quote.draft.services != null && quote.draft.services!.isNotEmpty) {
      servicesList = quote.draft.services!
          .map(
            (s) => <String, dynamic>{
              'service_id': int.tryParse('${s['service_id']}') ?? s['service_id'],
              'quantity': s['quantity'] is int
                  ? s['quantity'] as int
                  : int.tryParse('${s['quantity']}') ?? 1,
            },
          )
          .toList();
    } else {
      final sId = int.tryParse('${quote.draft.serviceId}') ??
          int.tryParse(
            quote.draft.serviceName.replaceAll(RegExp(r'[^0-9]'), ''),
          ) ??
          1;
      servicesList = [
        {
          'service_id': sId,
          'quantity': quote.draft.quantity > 0 ? quote.draft.quantity : 1,
        },
      ];
    }

    final paymentMethodStr = switch (method) {
      PaymentMethod.cash => 'Cash on Delivery',
      PaymentMethod.upi => 'UPI',
      PaymentMethod.card => 'Credit / Debit Card',
      PaymentMethod.razorpay => 'Razorpay',
    };

    final couponCode = quote.draft.couponCode ?? '';
    final specialInstructions = quote.draft.specialInstructions?.trim() ?? '';

    final body = {
      'address_id': addressId,
      'booking_date': bookingDate,
      'booking_time': bookingTime,
      'services': servicesList,
      if (quote.draft.beauticianId != null && quote.draft.beauticianId! > 0)
        'beautician_id': quote.draft.beauticianId,
      if (couponCode.isNotEmpty) 'coupon_code': couponCode,
      if (specialInstructions.isNotEmpty)
        'special_instructions': specialInstructions,
      'payment_method': paymentMethodStr,
      ...await _currentLocationFields(),
    };

    try {
      final res = await _client.post(
        ApiEndpoints.appointments,
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
        body: body,
      );

      if (res['success'] == false) {
        throw BookingValidationException(
          res['message']?.toString() ??
              'Could not complete booking. Please try again.',
        );
      }

      String bookingId = '';
      String? otp;

      final nested = res['booking'] ?? res['appointment'] ?? res['data'];
      if (nested is Map<String, dynamic>) {
        bookingId = (nested['booking_id'] ?? nested['id'])?.toString() ?? '';
        otp = nested['otp']?.toString();
      }

      if (bookingId.isEmpty && res['booking_id'] != null) {
        bookingId = res['booking_id'].toString();
      }
      if (otp == null && res['otp'] != null) {
        otp = res['otp'].toString();
      }
      if (bookingId.isEmpty && res['id'] != null) {
        bookingId = '${res['id']}';
      }

      if (bookingId.isNotEmpty) {
        return BookingConfirmation(
          bookingId: bookingId,
          quote: quote,
          method: method,
          otp: otp,
          message: res['message']?.toString(),
          rawResponse: res,
        );
      }
    } catch (e) {
      if (e is BookingValidationException) rethrow;
      throw const BookingValidationException(
        'Could not complete booking. Please check your network.',
      );
    }

    throw const BookingValidationException(
      'Could not complete booking. Please try again.',
    );
  }

  @override
  Future<OrderConfirmation> placeOrder({
    required List<CartItem> items,
    required String address,
    required double total,
    dynamic addressId,
    String paymentMethod = 'Cash on Delivery',
    bool fromCart = false,
    String? couponCode,
  }) async {
    if (AuthSession.isAuthenticated) {
      final cleanCoupon = couponCode?.trim() ?? '';
      final body = <String, dynamic>{
        if (addressId != null)
          'address_id': int.tryParse('$addressId') ?? addressId
        else ...{
          'address': address,
          if (AuthSession.currentUser?['city'] != null)
            'city': AuthSession.currentUser!['city'],
          if (AuthSession.currentUser?['phone'] != null)
            'phone': AuthSession.currentUser!['phone'],
        },
        'payment_method': paymentMethod,
        ...await _currentLocationFields(),
        if (cleanCoupon.isNotEmpty) 'coupon_code': cleanCoupon,
        if (!fromCart)
          'products': items
              .map(
                (i) => {
                  'product_id': int.tryParse(i.product.id) ?? i.product.id,
                  'quantity': i.quantity,
                },
              )
              .toList(),
      };

      try {
        final res = await _client.post(
          ApiEndpoints.orders,
          headers: {
            if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
              'Authorization': 'Bearer ${AuthSession.token}',
          },
          body: body,
        );
        if (res['success'] == false) {
          throw BookingValidationException(
            res['message']?.toString() ?? 'Could not place order.',
          );
        }
        final orderMap = res['order'] is Map<String, dynamic>
            ? res['order'] as Map<String, dynamic>
            : res;
        final orderId =
            (orderMap['order_id'] ?? res['order_id'] ?? orderMap['id'] ?? '')
                .toString();
        if (orderId.isNotEmpty) {
          return OrderConfirmation(
            orderId: orderId,
            items: List.of(items),
            address: address,
            total: total,
            estimatedDelivery: DateTime.now().add(const Duration(days: 5)),
            otp: (orderMap['otp'] ?? res['otp'])?.toString(),
            message: res['message']?.toString(),
          );
        }
      } catch (e) {
        if (e is BookingValidationException) rethrow;
      }
    }

    throw const BookingValidationException(
      'Could not place order. Please check your login and network.',
    );
  }

  /// Extra fields describing where the customer is right now (live GPS),
  /// sent alongside the saved `address_id`. Empty when location is unavailable.
  Future<Map<String, dynamic>> _currentLocationFields() async {
    try {
      final info = await CurrentLocationService.fetchCurrentLocation();
      if (info == null) return const {};
      return {
        'currentAddress': info.fullAddress,
        'currentLocation': {
          'latitude': info.latitude,
          'longitude': info.longitude,
        },
      };
    } catch (_) {
      return const {};
    }
  }
}
