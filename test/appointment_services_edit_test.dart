import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/features/bookings/data/repositories/bookings_repository_impl.dart';
import 'package:novabeauty/features/bookings/domain/entities/product_order.dart';
import 'package:novabeauty/features/bookings/domain/entities/service_booking.dart';
import 'package:novabeauty/features/bookings/domain/entities/time_slot.dart';
import 'package:novabeauty/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:novabeauty/features/bookings/presentation/pages/appointment_detail_page.dart';
import 'package:novabeauty/features/services/data/repositories/services_repository_impl.dart';
import 'package:novabeauty/shared/models/invoice_data.dart';

class _PatchClient implements ApiClient, PatchApiClient {
  String? patchPath;
  Map<String, dynamic>? patchBody;
  Map<String, dynamic> patchResponse = {'success': true};

  @override
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    patchPath = path;
    patchBody = body;
    return patchResponse;
  }

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async => {
    'success': true,
    'services': [
      {'id': 1, 'name': 'Threading', 'price': 30, 'duration': '15 mins'},
      {'id': 2, 'name': 'Facial Glow', 'price': 999, 'duration': '45 mins'},
    ],
  };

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

class _FakeRepo implements BookingsRepository {
  List<BookedService> services = [
    const BookedService(
      serviceId: 1,
      name: 'Threading',
      price: 30,
      durationMinutes: 15,
    ),
    const BookedService(
      serviceId: 2,
      name: 'Facial Glow',
      price: 999,
      durationMinutes: 45,
    ),
  ];
  final calls = <String>[];

  ServiceBooking get booking => ServiceBooking(
    id: '243',
    bookingId: 'ORD-1',
    serviceName: 'Threading',
    image: null,
    beauticianName: 'Nova',
    beauticianRole: 'Expert',
    dateTime: DateTime(2026, 12, 20, 11),
    price: services.fold<double>(0, (s, e) => s + e.lineTotal),
    durationMinutes: 15,
    status: BookingStatus.confirmed,
    serviceId: 1,
    services: services,
  );

  @override
  Future<ServiceBooking?> getAppointmentDetails(String bookingId) async =>
      booking;

  @override
  Future<List<BookedService>> updateAppointmentServices(
    String bookingId, {
    required String action,
    required int serviceId,
    int quantity = 1,
  }) async {
    calls.add('$action:$serviceId:$quantity');
    if (action == 'remove') {
      services = services.where((s) => s.serviceId != serviceId).toList();
    }
    return const [];
  }

  @override
  Future<List<ServiceBooking>> getServiceBookings({String? status}) async => [];

  @override
  Future<List<ProductOrder>> getProductOrders() async => [];

  @override
  Future<List<TimeSlot>> getTimeSlots(DateTime date, {String? city}) async =>
      [];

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
  Future<InvoiceData?> getAppointmentInvoice(String bookingId) async => null;
}

void main() {
  group('repository', () {
    test('sends PATCH /appointments/{id}/services with action body', () async {
      final client = _PatchClient();
      await BookingsRepositoryImpl(apiClient: client).updateAppointmentServices(
        'ORD-1',
        action: 'add',
        serviceId: 2,
        quantity: 1,
      );
      expect(client.patchPath, '/api/v1/appointments/ORD-1/services');
      expect(client.patchBody, {
        'action': 'add',
        'service_id': 2,
        'quantity': 1,
      });
    });

    test('surfaces the server message when success is false', () async {
      final client = _PatchClient()
        ..patchResponse = {'success': false, 'message': 'Cannot edit now'};
      expect(
        BookingsRepositoryImpl(
          apiClient: client,
        ).updateAppointmentServices('ORD-1', action: 'remove', serviceId: 2),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Cannot edit now',
          ),
        ),
      );
    });

    test('parses a services list and falls back to the main service', () {
      final withList = ServiceBooking.fromJson({
        'id': 1,
        'service_id': 1,
        'service_name': 'Threading',
        'amount': '1029',
        'services': [
          {'service_id': 1, 'service_name': 'Threading', 'price': '30'},
          {'service_id': 2, 'name': 'Facial', 'price': 999, 'quantity': 2},
        ],
      });
      expect(withList.displayServices.length, 2);
      expect(withList.displayServices[1].quantity, 2);

      final single = ServiceBooking.fromJson({
        'id': 1,
        'service_id': 1,
        'service_name': 'Threading',
        'amount': '30',
      });
      expect(single.displayServices.single.name, 'Threading');
    });
  });

  group('appointment page', () {
    Future<void> pump(WidgetTester tester, _FakeRepo repo) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(1260, 3200);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: AppointmentDetailPage(
            bookingId: 'ORD-1',
            repository: repo,
            initialBooking: repo.booking,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('removes a service after confirmation', (tester) async {
      final repo = _FakeRepo();
      await pump(tester, repo);

      expect(find.text('Booked Services (2)'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Remove').last);
      await tester.pumpAndSettle();
      expect(find.text('Remove service?'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Remove'),
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.calls, ['remove:2:1']);
      expect(find.text('Booked Services (1)'), findsOneWidget);
      // The last remaining service can't be removed.
      expect(find.widgetWithText(OutlinedButton, 'Remove'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Add Service opens the All Services page', (tester) async {
      ServicesRepositoryImpl.shared = ServicesRepositoryImpl(
        apiClient: _PatchClient(),
      );
      addTearDown(
        () => ServicesRepositoryImpl.shared = const ServicesRepositoryImpl(),
      );
      final repo = _FakeRepo();
      repo.services = [repo.services.first];
      await pump(tester, repo);

      await tester.tap(find.text('Add Service'));
      await tester.pumpAndSettle();
      expect(find.text('All Services'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
