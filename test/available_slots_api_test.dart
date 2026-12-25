import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/core/network/api_endpoints.dart';
import 'package:novabeauty/core/theme/app_theme.dart';
import 'package:novabeauty/features/bookings/data/repositories/bookings_repository_impl.dart';
import 'package:novabeauty/features/bookings/presentation/pages/reschedule_page.dart';
import 'package:novabeauty/features/checkout/domain/entities/booking_draft.dart';

class MockSlotsApiClient implements ApiClient {
  final Future<Map<String, dynamic>> Function(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  })? onGet;

  MockSlotsApiClient({this.onGet});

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
  const sampleSlotsResponse = {
    "success": true,
    "date": "2026-11-25",
    "city": "Lucknow",
    "total_slots": 20,
    "available_slots_count": 20,
    "slots": [
      {
        "time": "09:00:00",
        "display_time": "09:00 AM",
        "is_available": true,
        "reason": "Available"
      },
      {
        "time": "09:30:00",
        "display_time": "09:30 AM",
        "is_available": true,
        "reason": "Available"
      },
      {
        "time": "10:00:00",
        "display_time": "10:00 AM",
        "is_available": false,
        "reason": "Booked"
      },
      {
        "time": "11:00:00",
        "display_time": "11:00 AM",
        "is_available": true,
        "reason": "Available"
      }
    ]
  };

  test('BookingsRepository fetches available slots from /api/v1/bookings/available-slots', () async {
    bool apiCalled = false;
    final mockClient = MockSlotsApiClient(
      onGet: (path, {query, headers}) async {
        if (path == ApiEndpoints.availableSlots) {
          apiCalled = true;
          expect(query?['date'], '2026-11-25');
          expect(query?['city'], 'Lucknow');
          return sampleSlotsResponse;
        }
        return {};
      },
    );

    final repo = BookingsRepositoryImpl(apiClient: mockClient);
    final slots = await repo.getTimeSlots(
      DateTime(2026, 11, 25),
      city: 'Lucknow',
    );

    expect(apiCalled, isTrue);
    expect(slots.length, 4);

    expect(slots[0].hour, 9);
    expect(slots[0].minute, 0);
    expect(slots[0].label, '09:00 AM');
    expect(slots[0].isAvailable, isTrue);

    expect(slots[1].hour, 9);
    expect(slots[1].minute, 30);
    expect(slots[1].label, '09:30 AM');
    expect(slots[1].isAvailable, isTrue);

    expect(slots[2].hour, 10);
    expect(slots[2].minute, 0);
    expect(slots[2].label, '10:00 AM');
    expect(slots[2].isAvailable, isFalse);
    expect(slots[2].reason, 'Booked');

    expect(slots[3].hour, 11);
    expect(slots[3].minute, 0);
    expect(slots[3].label, '11:00 AM');
    expect(slots[3].isAvailable, isTrue);
  });

  test('getTimeSlots returns empty list on network error (no dummy fallback)', () async {
    final mockClient = MockSlotsApiClient(
      onGet: (path, {query, headers}) async {
        throw Exception('Server unreachable');
      },
    );

    final repo = BookingsRepositoryImpl(apiClient: mockClient);
    final slots = await repo.getTimeSlots(DateTime(2026, 11, 25));

    expect(slots, isEmpty);
  });

  testWidgets('ReschedulePage renders live available time slots', (tester) async {
    final mockClient = MockSlotsApiClient(
      onGet: (path, {query, headers}) async {
        if (path == ApiEndpoints.availableSlots) {
          return sampleSlotsResponse;
        }
        return {};
      },
    );

    final repo = BookingsRepositoryImpl(apiClient: mockClient);

    const draft = BookingDraft(
      serviceId: 1,
      serviceName: 'THREADING – FOREHEAD',
      image: null,
      durationMinutes: 15,
      price: 30,
      beauticianName: 'Nova Professional',
      beauticianRole: 'Beauty Expert',
      beauticianRating: 4.8,
      address: 'House 45, Gomti Nagar, Lucknow',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ReschedulePage(
          draft: draft,
          title: 'Select Date & Time',
          repository: repo,
          nowProvider: () => DateTime(2026, 11, 25, 8, 0),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Select Date & Time'), findsOneWidget);
    expect(find.text('Available Time Slots'), findsOneWidget);
    expect(find.text('09:00 AM'), findsOneWidget);
    expect(find.text('09:30 AM'), findsOneWidget);
    expect(find.text('10:00 AM'), findsOneWidget);
    expect(find.text('11:00 AM'), findsOneWidget);

    // Tap on available slot 09:30 AM
    await tester.tap(find.text('09:30 AM'));
    await tester.pumpAndSettle();

    // Verify Continue button is active
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('ReschedulePage hides past time slots and shows only future slots', (
    tester,
  ) async {
    final mockClient = MockSlotsApiClient(
      onGet: (path, {query, headers}) async {
        if (path == ApiEndpoints.availableSlots) {
          return {
            'success': true,
            'slots': [
              {'time': '09:00:00', 'display_time': '09:00 AM', 'is_available': false},
              {'time': '14:00:00', 'display_time': '02:00 PM', 'is_available': true},
              {'time': '18:30:00', 'display_time': '06:30 PM', 'is_available': true},
              {'time': '19:30:00', 'display_time': '07:30 PM', 'is_available': true},
              {'time': '20:00:00', 'display_time': '08:00 PM', 'is_available': true},
            ],
          };
        }
        return {};
      },
    );

    final repo = BookingsRepositoryImpl(apiClient: mockClient);
    const draft = BookingDraft(
      serviceId: 1,
      serviceName: 'THREADING – FOREHEAD',
      image: null,
      durationMinutes: 15,
      price: 30,
      beauticianName: 'Nova Professional',
      beauticianRole: 'Beauty Expert',
      beauticianRating: 4.8,
      address: 'House 45, Gomti Nagar, Lucknow',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ReschedulePage(
          draft: draft,
          title: 'Select Date & Time',
          repository: repo,
          nowProvider: () => DateTime(2026, 12, 7, 19, 9),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('09:00 AM'), findsNothing);
    expect(find.text('02:00 PM'), findsNothing);
    expect(find.text('06:30 PM'), findsNothing);
    expect(find.text('07:30 PM'), findsOneWidget);
    expect(find.text('08:00 PM'), findsOneWidget);
  });
}
