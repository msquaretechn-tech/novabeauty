import 'bill.dart';
import 'booking_draft.dart';

class BookingQuote {
  final BookingDraft draft;
  final Bill bill;

  const BookingQuote({required this.draft, required this.bill});
}
