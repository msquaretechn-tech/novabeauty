import 'booking_quote.dart';
import 'payment_method.dart';

class BookingConfirmation {
  final String bookingId;
  final BookingQuote quote;
  final PaymentMethod method;
  final String? otp;
  final String? message;
  final Map<String, dynamic>? rawResponse;

  const BookingConfirmation({
    required this.bookingId,
    required this.quote,
    required this.method,
    this.otp,
    this.message,
    this.rawResponse,
  });
}
