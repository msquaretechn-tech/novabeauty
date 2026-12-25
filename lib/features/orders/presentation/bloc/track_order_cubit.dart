import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/order_tracking.dart';
import '../../domain/usecases/get_order_tracking.dart';

class TrackOrderCubit extends Cubit<OrderTracking?> {
  final GetOrderTracking _getTracking;

  TrackOrderCubit(this._getTracking) : super(null);

  Future<void> load(String orderCode, String productName) async =>
      emit(await _getTracking(orderCode, productName));
}
