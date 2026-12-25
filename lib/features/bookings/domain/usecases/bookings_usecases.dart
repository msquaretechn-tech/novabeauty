import '../entities/product_order.dart';
import '../entities/service_booking.dart';
import '../entities/time_slot.dart';
import '../repositories/bookings_repository.dart';

class GetServiceBookings {
  final BookingsRepository _repository;
  const GetServiceBookings(this._repository);
  Future<List<ServiceBooking>> call({String? status = 'upcoming'}) =>
      _repository.getServiceBookings(status: status);
}

class GetAppointmentDetails {
  final BookingsRepository _repository;
  const GetAppointmentDetails(this._repository);
  Future<ServiceBooking?> call(String bookingId) =>
      _repository.getAppointmentDetails(bookingId);
}

class GetProductOrders {
  final BookingsRepository _repository;
  const GetProductOrders(this._repository);
  Future<List<ProductOrder>> call() => _repository.getProductOrders();
}

class GetTimeSlots {
  final BookingsRepository _repository;
  const GetTimeSlots(this._repository);
  Future<List<TimeSlot>> call(DateTime date, {String? city}) =>
      _repository.getTimeSlots(date, city: city);
}

class RescheduleBooking {
  final BookingsRepository _repository;
  const RescheduleBooking(this._repository);
  Future<void> call(String bookingId, DateTime dateTime) =>
      _repository.rescheduleBooking(bookingId, dateTime);
}

class CancelBooking {
  final BookingsRepository _repository;
  const CancelBooking(this._repository);
  Future<void> call(String id, {String? reason}) =>
      _repository.cancelBooking(id, reason: reason);
}
