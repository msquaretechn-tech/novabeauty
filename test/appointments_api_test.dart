import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/bookings/data/repositories/bookings_repository_impl.dart';
import 'package:novabeauty/features/bookings/domain/entities/service_booking.dart';
import 'package:novabeauty/features/bookings/presentation/pages/bookings_page.dart';

class MockAppointmentsApiClient implements ApiClient {
  final Future<Map<String, dynamic>> Function(
    String path,
    Map<String, String>? query,
    Map<String, String>? headers,
  )? onGet;

  MockAppointmentsApiClient({this.onGet});

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async => onGet != null ? onGet!(path, query, headers) : {};

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {};

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {};

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {};
}

void main() {
  const sampleApiResponse = {
    "success": true,
    "count": 1,
    "appointments": [
      {
        "id": 243,
        "booking_id": "ORD-0171E4",
        "user_id": 713,
        "beautician_id": null,
        "service_name": "THREADING – FOREHEAD",
        "customer_name": "Priya Sharma",
        "customer_phone": "9876543210",
        "booking_date": "2026-11-25T00:00:00.000Z",
        "booking_time": "11:00:00",
        "amount": "30.00",
        "subtotal": "30.00",
        "gst_amount": "0.00",
        "address": "House 45, Gomti Nagar, Lucknow",
        "city": "Lucknow",
        "payment_method": "Cash on Delivery",
        "status": "pending",
        "otp": "535533",
        "rating": 0,
        "coupon_code": "",
        "coupon_discount": "0.00",
        "created_at": "2026-11-20T07:11:51.000Z",
        "formatted_date": "2026-11-25",
        "formatted_time": "11:00 AM"
      }
    ]
  };

  test('BookingsRepository fetches appointments from /api/v1/appointments with status=upcoming', () async {
    bool apiCalled = false;
    final mockClient = MockAppointmentsApiClient(
      onGet: (path, query, headers) async {
        if (path == ApiEndpoints.appointments) {
          expect(query?['status'], 'upcoming');
          apiCalled = true;
          return sampleApiResponse;
        }
        return {};
      },
    );

    final repo = BookingsRepositoryImpl(apiClient: mockClient);
    final appointments = await repo.getServiceBookings(status: 'upcoming');

    expect(apiCalled, isTrue);
    expect(appointments.length, 1);

    final first = appointments.first;
    expect(first.id, '243');
    expect(first.bookingId, 'ORD-0171E4');
    expect(first.serviceName, 'THREADING – FOREHEAD');
    expect(first.price, 30.0);
    expect(first.status, BookingStatus.pending);
    expect(first.otp, '535533');
    expect(first.address, 'House 45, Gomti Nagar, Lucknow');
    expect(first.city, 'Lucknow');
    expect(first.paymentMethod, 'Cash on Delivery');
    expect(first.dateTime.year, 2026);
    expect(first.dateTime.month, 11);
    expect(first.dateTime.day, 25);
    expect(first.dateTime.hour, 11);
    expect(first.dateTime.minute, 0);
  });

  test('ServiceBooking returns empty list when API fails (no dummy fallback)', () async {
    final mockClient = MockAppointmentsApiClient(
      onGet: (path, query, headers) async {
        throw Exception('Network unreachable');
      },
    );

    final repo = BookingsRepositoryImpl(apiClient: mockClient);
    final bookings = await repo.getServiceBookings();

    expect(bookings, isEmpty);
  });

  testWidgets('BookingsPage renders live appointments correctly', (tester) async {
    final mockClient = MockAppointmentsApiClient(
      onGet: (path, query, headers) async {
        if (path == ApiEndpoints.appointments) {
          return sampleApiResponse;
        }
        return {};
      },
    );

    final repo = BookingsRepositoryImpl(apiClient: mockClient);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BookingsPage(repository: repo),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('My Bookings'), findsOneWidget);
    expect(find.text('THREADING – FOREHEAD'), findsOneWidget);
    expect(find.textContaining('ORD-0171E4'), findsOneWidget);
    expect(find.text('PENDING'), findsOneWidget);
    expect(find.text('₹30'), findsOneWidget);
    expect(find.textContaining('535533'), findsWidgets);
  });
}
