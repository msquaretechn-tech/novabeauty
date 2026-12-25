import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/booking_confirmation.dart';
import '../../domain/entities/booking_quote.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/usecases/confirm_booking.dart';

class PaymentState {
  final PaymentMethod method;
  final bool processing;
  final BookingConfirmation? confirmation;
  final String? errorMessage;

  const PaymentState({
    this.method = PaymentMethod.cash,
    this.processing = false,
    this.confirmation,
    this.errorMessage,
  });
}

class PaymentCubit extends Cubit<PaymentState> {
  final ConfirmBooking _confirm;
  final BookingQuote quote;

  PaymentCubit(this._confirm, this.quote) : super(const PaymentState());

  void select(PaymentMethod method) => emit(PaymentState(method: method));

  Future<void> pay() async {
    emit(PaymentState(method: state.method, processing: true));
    try {
      final confirmation = await _confirm(quote, state.method);
      emit(PaymentState(method: state.method, confirmation: confirmation));
    } catch (e) {
      emit(
        PaymentState(
          method: state.method,
          processing: false,
          errorMessage: e.toString(),
        ),
      );
    }
  }
}
