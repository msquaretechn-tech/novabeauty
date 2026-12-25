import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/core/routes/app_router.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:novabeauty/features/checkout/domain/entities/bill.dart';
import 'package:novabeauty/features/checkout/domain/entities/booking_confirmation.dart';
import 'package:novabeauty/features/checkout/domain/entities/booking_draft.dart';
import 'package:novabeauty/features/checkout/domain/entities/booking_quote.dart';
import 'package:novabeauty/features/checkout/domain/entities/payment_method.dart';
import 'package:novabeauty/features/checkout/presentation/pages/booking_confirmed_page.dart';
import 'package:novabeauty/features/checkout/presentation/pages/payment_page.dart';

class MockCheckoutApiClient implements ApiClient {
  final Future<Map<String, dynamic>> Function(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  })? onPost;

  MockCheckoutApiClient({this.onPost});

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async => {};

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => onPost != null ? onPost!(path, body: body, headers: headers) : {};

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
    AuthSession.token = 'test_auth_token_xyz';
  });

  tearDown(() {
    AuthSession.clear();
  });

  test('confirmBooking sends exact Postman payload to POST /api/v1/appointments', () async {
    bool apiCalled = false;
    final mockClient = MockCheckoutApiClient(
      onPost: (path, {body, headers}) async {
        if (path == ApiEndpoints.appointments) {
          apiCalled = true;
          expect(headers?['Authorization'], 'Bearer test_auth_token_xyz');
          expect(body?['address_id'], 1);
          expect(body?['booking_date'], '2026-11-25');
          expect(body?['booking_time'], '11:00:00');
          expect(body?['payment_method'], 'Cash on Delivery');
          expect(body?['coupon_code'], 'FIRST ORDER');

          final services = body?['services'] as List;
          expect(services.length, 1);
          expect(services[0]['service_id'], 1);
          expect(services[0]['quantity'], 1);

          return {
            'success': true,
            'message': 'Appointment booked successfully',
            'booking_id': 'ORD-0171E4',
            'appointment': {
              'id': 243,
              'booking_id': 'ORD-0171E4',
              'otp': '535533',
              'service_name': 'THREADING – FOREHEAD',
              'amount': '30.00',
              'status': 'pending',
            },
          };
        }
        return {};
      },
    );

    final repo = CheckoutRepositoryImpl(apiClient: mockClient);

    final draft = BookingDraft(
      serviceId: 1,
      serviceName: 'THREADING – FOREHEAD',
      image: null,
      durationMinutes: 15,
      price: 30,
      beauticianName: 'Nova Professional',
      beauticianRole: 'Beauty Expert',
      beauticianRating: 4.8,
      address: 'House 45, Gomti Nagar, Lucknow',
      addressId: 1,
      dateTime: DateTime(2026, 11, 25, 11, 0),
      couponCode: 'FIRST ORDER',
    );

    final quote = BookingQuote(
      draft: draft,
      bill: Bill.forSubtotal(30),
    );

    final confirmation = await repo.confirmBooking(quote, PaymentMethod.cash);

    expect(apiCalled, isTrue);
    expect(confirmation.bookingId, 'ORD-0171E4');
    expect(confirmation.otp, '535533');
  });

  testWidgets('PaymentPage confirms booking and displays confirmation with booking ID and OTP', (tester) async {
    final mockClient = MockCheckoutApiClient(
      onPost: (path, {body, headers}) async {
        if (path == ApiEndpoints.appointments) {
          return {
            'success': true,
            'booking_id': 'ORD-0171E4',
            'appointment': {
              'id': 243,
              'booking_id': 'ORD-0171E4',
              'otp': '535533',
            },
          };
        }
        return {};
      },
    );

    final repo = CheckoutRepositoryImpl(apiClient: mockClient);

    final draft = BookingDraft(
      serviceId: 1,
      serviceName: 'THREADING – FOREHEAD',
      image: null,
      durationMinutes: 15,
      price: 30,
      beauticianName: 'Nova Professional',
      beauticianRole: 'Beauty Expert',
      beauticianRating: 4.8,
      address: 'House 45, Gomti Nagar, Lucknow',
      addressId: 1,
      dateTime: DateTime(2026, 11, 25, 11, 0),
    );

    final quote = BookingQuote(
      draft: draft,
      bill: Bill.forSubtotal(30),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        routes: {
          AppRoutes.bookingConfirmed: (context) {
            final conf = ModalRoute.of(context)!.settings.arguments as BookingConfirmation;
            return BookingConfirmedPage(confirmation: conf);
          },
        },
        home: PaymentPage(quote: quote, repository: repo),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Payment'), findsOneWidget);
    expect(find.text('Cash on Service'), findsOneWidget);

    // Select Cash on Service
    await tester.tap(find.text('Cash on Service'));
    await tester.pumpAndSettle();

    // Tap Pay button
    await tester.tap(find.textContaining('Pay ₹'));
    await tester.pumpAndSettle();

    // Verify confirmation page
    expect(find.text('Booking Confirmed!'), findsOneWidget);
    expect(find.textContaining('ORD-0171E4'), findsOneWidget);
    expect(find.text('535533'), findsOneWidget);
  });
}
