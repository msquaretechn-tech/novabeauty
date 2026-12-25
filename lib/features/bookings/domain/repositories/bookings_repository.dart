import '../../../../shared/models/invoice_data.dart';
import '../entities/product_order.dart';
import '../entities/service_booking.dart';
import '../entities/time_slot.dart';

abstract class BookingsRepository {
  Future<List<ServiceBooking>> getServiceBookings({String? status});

  Future<ServiceBooking?> getAppointmentDetails(String bookingId);

  Future<List<ProductOrder>> getProductOrders();

  Future<List<TimeSlot>> getTimeSlots(DateTime date, {String? city});

  Future<void> rescheduleBooking(String bookingId, DateTime dateTime);

  Future<void> cancelBooking(String id, {String? reason});

  /// Rates a completed appointment (1-5 stars) with an optional review.
  Future<void> submitReview(
    String bookingId, {
    required int rating,
    String? reviewText,
    String type = 'appointment',
  });

  /// Adds or removes a service on an already booked appointment.
  /// [action] is `add` or `remove`.
  Future<List<BookedService>> updateAppointmentServices(
    String bookingId, {
    required String action,
    required int serviceId,
    int quantity = 1,
  });

  Future<InvoiceData?> getAppointmentInvoice(String bookingId);
}
