import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/product_order.dart';
import '../../domain/entities/service_booking.dart';
import '../../domain/usecases/bookings_usecases.dart';

class BookingsState {
  final bool loading;
  final int tab;
  final List<ServiceBooking> services;
  final List<ProductOrder> products;

  const BookingsState({
    this.loading = true,
    this.tab = 0,
    this.services = const [],
    this.products = const [],
  });

  BookingsState copyWith({
    bool? loading,
    int? tab,
    List<ServiceBooking>? services,
    List<ProductOrder>? products,
  }) => BookingsState(
    loading: loading ?? this.loading,
    tab: tab ?? this.tab,
    services: services ?? this.services,
    products: products ?? this.products,
  );
}

class BookingsCubit extends Cubit<BookingsState> {
  final GetServiceBookings _getServices;
  final GetProductOrders _getProducts;
  final CancelBooking _cancel;

  BookingsCubit(this._getServices, this._getProducts, this._cancel)
    : super(const BookingsState());

  Future<void> load({String? status}) async => emit(
    state.copyWith(
      loading: false,
      services: await _getServices(status: status),
      products: await _getProducts(),
    ),
  );

  void selectTab(int tab) => emit(state.copyWith(tab: tab));

  Future<void> cancel(ServiceBooking booking, {String? reason}) async {
    emit(state.copyWith(loading: true));
    try {
      final id = (booking.bookingId != null && booking.bookingId!.isNotEmpty)
          ? booking.bookingId!
          : booking.id;
      await _cancel(id, reason: reason);
      final services = await _getServices(status: null);
      emit(state.copyWith(loading: false, services: services));
    } catch (_) {
      emit(state.copyWith(loading: false));
      rethrow;
    }
  }
}
