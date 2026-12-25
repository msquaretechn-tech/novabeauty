import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/bookings/data/repositories/bookings_repository_impl.dart';
import 'package:novabeauty/features/bookings/domain/entities/service_booking.dart';
import 'package:novabeauty/features/bookings/presentation/pages/appointment_detail_page.dart';

class MockDetailApiClient implements ApiClient {
  final Future<Map<String, dynamic>> Function(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  })? onGet;

  MockDetailApiClient({this.onGet});

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async => onGet != null ? onGet!(path, query: query, headers: headers) : {};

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
  setUp(() {
    AuthSession.token = 'active_token_123';
  });

  tearDown(() {
    AuthSession.clear();
  });

  const sampleSingleAppointment = {
    "success": true,
    "appointment": {
      "id": 243,
      "booking_id": "ORD-0171E4",
      "user_id": 713,
      "beautician_id": null,
      "service_id": 1,
      "service_name": "THREADING – FOREHEAD",
      "customer_name": "Priya Sharma",
      "customer_phone": "9876543210",
      "booking_date": "2026-11-25T00:00:00.000Z",
      "booking_time": "11:00:00",
      "amount": "30.00",
      "address": "House 45, Gomti Nagar, Lucknow",
      "city": "Lucknow",
      "payment_method": "Cash on Delivery",
      "status": "pending",
      "otp": "535533",
      "distance": null,
      "created_at": "2026-11-20T07:11:51.000Z",
      "subtotal": "30.00",
      "gst_percentage": "0.00",
      "gst_amount": "0.00",
      "rating": 0,
      "lat": null,
      "lng": null,
      "extra_price": null,
      "extra_reason": null,
      "service_extra_price": "0.00"
    }
  };

  test('getAppointmentDetails calls /api/v1/appointments/{{bookingId}} and parses response', () async {
    bool apiCalled = false;
    final mockClient = MockDetailApiClient(
      onGet: (path, {query, headers}) async {
        if (path == ApiEndpoints.appointmentDetails('ORD-0171E4')) {
          apiCalled = true;
          expect(headers?['Authorization'], 'Bearer active_token_123');
          return sampleSingleAppointment;
        }
        return {};
      },
    );

    final repo = BookingsRepositoryImpl(apiClient: mockClient);
    final booking = await repo.getAppointmentDetails('ORD-0171E4');

    expect(apiCalled, isTrue);
    expect(booking, isNotNull);
    expect(booking!.id, '243');
    expect(booking.bookingId, 'ORD-0171E4');
    expect(booking.serviceName, 'THREADING – FOREHEAD');
    expect(booking.customerName, 'Priya Sharma');
    expect(booking.customerPhone, '9876543210');
    expect(booking.price, 30.0);
    expect(booking.subtotal, 30.0);
    expect(booking.gstAmount, 0.0);
    expect(booking.address, 'House 45, Gomti Nagar, Lucknow');
    expect(booking.city, 'Lucknow');
    expect(booking.paymentMethod, 'Cash on Delivery');
    expect(booking.status, BookingStatus.pending);
    expect(booking.otp, '535533');
    expect(booking.serviceId, 1);
  });

  testWidgets('AppointmentDetailPage renders live appointment details and OTP', (tester) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final mockClient = MockDetailApiClient(
      onGet: (path, {query, headers}) async {
        if (path == ApiEndpoints.appointmentDetails('ORD-0171E4')) {
          return sampleSingleAppointment;
        }
        return {};
      },
    );

    final repo = BookingsRepositoryImpl(apiClient: mockClient);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AppointmentDetailPage(
          bookingId: 'ORD-0171E4',
          repository: repo,
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Appointment Details'), findsOneWidget);
    expect(find.text('THREADING – FOREHEAD'), findsWidgets);
    expect(find.textContaining('ORD-0171E4'), findsOneWidget);
    expect(find.text('PENDING'), findsOneWidget);
    expect(find.text('Service Verification OTP'), findsOneWidget);
    expect(find.text('535533'), findsOneWidget);
    expect(find.text('House 45, Gomti Nagar, Lucknow'), findsOneWidget);
    expect(find.text('Cash on Delivery'), findsOneWidget);
    expect(find.text('₹30'), findsWidgets);
    expect(find.text('Reschedule'), findsOneWidget);
  });
}
