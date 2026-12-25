import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/offers_content.dart';
import '../../domain/usecases/get_offers.dart';

class OffersCubit extends Cubit<OffersContent?> {
  final GetOffers _getOffers;

  OffersCubit(this._getOffers) : super(null);

  Future<void> load() async => emit(await _getOffers());
}
