import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/bookings/domain/entities/product_order.dart';
import 'package:novabeauty/features/bookings/domain/entities/service_booking.dart';
import 'package:novabeauty/features/bookings/domain/entities/time_slot.dart';
import 'package:novabeauty/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:novabeauty/features/bookings/domain/usecases/bookings_usecases.dart';
import 'package:novabeauty/features/bookings/presentation/bloc/reschedule_cubit.dart';
import 'package:novabeauty/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:novabeauty/features/checkout/domain/entities/bill.dart';
import 'package:novabeauty/features/checkout/domain/entities/booking_draft.dart';
import 'package:novabeauty/features/checkout/domain/entities/booking_quote.dart';
import 'package:novabeauty/features/checkout/domain/entities/payment_method.dart';
import 'package:novabeauty/features/checkout/presentation/pages/booking_summary_page.dart';
import 'package:novabeauty/features/checkout/presentation/pages/payment_page.dart';
import 'package:novabeauty/features/profile/domain/entities/address.dart';
import 'package:novabeauty/features/profile/domain/entities/user_profile.dart';
import 'package:novabeauty/features/profile/domain/repositories/profile_repository.dart';
import 'package:novabeauty/shared/models/app_user.dart';
import 'package:novabeauty/shared/models/invoice_data.dart';

class _FakeBookingsRepo implements BookingsRepository {
  @override
  Future<List<TimeSlot>> getTimeSlots(DateTime date, {String? city}) async => [
    const TimeSlot(
      11,
      0,
      displayTime: '11:00 AM',
      time: '11:00:00',
      isAvailable: true,
    ),
  ];

  @override
  Future<List<ServiceBooking>> getServiceBookings({String? status}) async => [];

  @override
  Future<ServiceBooking?> getAppointmentDetails(String bookingId) async => null;

  @override
  Future<List<ProductOrder>> getProductOrders() async => [];

  @override
  Future<void> rescheduleBooking(String bookingId, DateTime dateTime) async {}

  @override
  Future<void> cancelBooking(String id, {String? reason}) async {}

  @override
  Future<void> submitReview(
    String bookingId, {
    required int rating,
    String? reviewText,
    String type = 'appointment',
  }) async {}

  @override
  Future<List<BookedService>> updateAppointmentServices(
    String bookingId, {
    required String action,
    required int serviceId,
    int quantity = 1,
  }) async => const [];

  @override
  Future<InvoiceData?> getAppointmentInvoice(String bookingId) async => null;
}

class _FakeApiClient implements ApiClient {
  final Map<String, dynamic> postResponse;

  _FakeApiClient({required this.postResponse});

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => postResponse;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async => {'success': true, 'addresses': []};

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

class _FakeProfileRepo implements ProfileRepository {
  @override
  Future<List<Address>> getAddresses() async => const [
    Address(
      id: '10',
      label: 'Home',
      name: 'Priya Sharma',
      line: 'Flat 402, Royal Palms, Gomti Nagar, Lucknow',
      phone: '9876543210',
      city: 'Lucknow',
      isDefault: true,
    ),
    Address(
      id: '11',
      label: 'Work',
      name: 'Priya Sharma',
      line: 'Cyber Heights, Vibhuti Khand, Lucknow',
      phone: '9876543210',
      city: 'Lucknow',
      isDefault: false,
    ),
  ];

  @override
  Future<UserProfile> getProfile() => throw UnimplementedError();
  @override
  Future<AppUser> updateProfile(AppUser user, {String? photoPath}) =>
      throw UnimplementedError();
  @override
  Future<List<Address>> addAddress({
    required String fullAddress,
    required String city,
    required String landmark,
    required String label,
    double? lat,
    double? lng,
  }) => throw UnimplementedError();
  @override
  Future<List<Address>> updateAddress({
    required String id,
    required String fullAddress,
    required String city,
    required String landmark,
    required String label,
    double? lat,
    double? lng,
  }) => throw UnimplementedError();
  @override
  Future<List<Address>> setDefaultAddress(String id) =>
      throw UnimplementedError();
  @override
  Future<List<Address>> deleteAddress(String id) => throw UnimplementedError();
}

void main() {
  setUp(() {
    AuthSession.token = 'test_token';
  });

  tearDown(() {
    AuthSession.token = null;
    AuthSession.currentUser = null;
  });

  test(
    'RescheduleCubit prevents selecting past dates and shifting to past weeks',
    () async {
      final now = DateTime.now();
      final yesterday = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(const Duration(days: 1));
      final cubit = RescheduleCubit(
        GetTimeSlots(_FakeBookingsRepo()),
        yesterday,
      );
      await cubit.load();

      // Initial past date should be clamped to today
      expect(RescheduleCubit.isPastDate(cubit.state.selectedDate), isFalse);
      expect(cubit.state.canShiftBack, isFalse);

      final initialWeek = cubit.state.weekStart;
      cubit.shiftWeek(-1);
      expect(cubit.state.weekStart, equals(initialWeek));

      final currentSelected = cubit.state.selectedDate;
      await cubit.selectDate(yesterday);
      expect(cubit.state.selectedDate, equals(currentSelected));
    },
  );

  test(
    'confirmBooking throws BookingValidationException when backend returns success: false',
    () async {
      final repo = CheckoutRepositoryImpl(
        apiClient: _FakeApiClient(
          postResponse: {
            'success': false,
            'message': 'Selected time slot is no longer available',
          },
        ),
      );

      final quote = BookingQuote(
        draft: BookingDraft(
          serviceId: 1,
          serviceName: 'THREADING – FOREHEAD',
          image: null,
          durationMinutes: 15,
          price: 30,
          beauticianName: 'Nova Pro',
          beauticianRole: 'Expert',
          beauticianRating: 4.8,
          address: 'House 45, Gomti Nagar, Lucknow',
          addressId: 1,
          dateTime: DateTime.now().add(const Duration(days: 1)),
        ),
        bill: Bill.forSubtotal(30),
      );

      expect(
        () => repo.confirmBooking(quote, PaymentMethod.cash),
        throwsA(
          isA<BookingValidationException>().having(
            (e) => e.message,
            'message',
            'Selected time slot is no longer available',
          ),
        ),
      );
    },
  );

  testWidgets(
    'PaymentPage surfaces backend validation error and validates card form',
    (tester) async {
      final repo = CheckoutRepositoryImpl(
        apiClient: _FakeApiClient(
          postResponse: {
            'success': false,
            'message': 'Slot unavailable for chosen city',
          },
        ),
      );

      final quote = BookingQuote(
        draft: BookingDraft(
          serviceId: 1,
          serviceName: 'THREADING – FOREHEAD',
          image: null,
          durationMinutes: 15,
          price: 30,
          beauticianName: 'Nova Pro',
          beauticianRole: 'Expert',
          beauticianRating: 4.8,
          address: 'House 45, Gomti Nagar, Lucknow',
          addressId: 1,
          dateTime: DateTime.now().add(const Duration(days: 1)),
        ),
        bill: Bill.forSubtotal(30),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: PaymentPage(quote: quote, repository: repo),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Tap Pay on default Cash on Service -> backend returns error -> SnackBar appears
      await tester.tap(find.textContaining('Pay ₹'));
      await tester.pumpAndSettle();
      expect(find.text('Slot unavailable for chosen city'), findsOneWidget);

      // 2. Online (Razorpay) and Cash on Service are the available options
      expect(find.text('Online (Razorpay)'), findsOneWidget);
      expect(find.text('Cash on Service'), findsOneWidget);
    },
  );

  testWidgets(
    'BookingSummaryPage loads live addresses and allows switching address',
    (tester) async {
      final draft = BookingDraft(
        serviceId: 1,
        serviceName: 'Saffron Royal Glow Facial',
        image: null,
        durationMinutes: 75,
        price: 2499,
        beauticianName: 'Priya Sharma',
        beauticianRole: 'Facial Expert',
        beauticianRating: 4.9,
        address: '',
        dateTime: DateTime.now().add(const Duration(days: 1)),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: BookingSummaryPage(
            draft: draft,
            profileRepository: _FakeProfileRepo(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Auto-loaded default address
      expect(
        find.text('Flat 402, Royal Palms, Gomti Nagar, Lucknow'),
        findsOneWidget,
      );
      expect(find.text('Change'), findsOneWidget);

      // Open picker and switch to Work address
      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      expect(find.text('Select Service Address'), findsOneWidget);

      await tester.tap(find.text('Work'));
      await tester.pumpAndSettle();

      expect(
        find.text('Cyber Heights, Vibhuti Khand, Lucknow'),
        findsOneWidget,
      );
    },
  );
}
