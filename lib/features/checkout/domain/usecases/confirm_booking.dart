import '../entities/booking_confirmation.dart';
import '../entities/booking_quote.dart';
import '../entities/payment_method.dart';
import '../repositories/checkout_repository.dart';

class ConfirmBooking {
  final CheckoutRepository _repository;

  const ConfirmBooking(this._repository);

  Future<BookingConfirmation> call(BookingQuote quote, PaymentMethod method) =>
      _repository.confirmBooking(quote, method);
}
