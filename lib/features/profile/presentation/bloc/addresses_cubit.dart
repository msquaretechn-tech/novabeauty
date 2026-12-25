import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/address.dart';
import '../../domain/usecases/profile_usecases.dart';

class AddressesCubit extends Cubit<List<Address>?> {
  final GetAddresses _get;
  final SetDefaultAddress _setDefault;
  final DeleteAddress _delete;
  final AddAddress? _add;
  final UpdateAddress? _update;

  AddressesCubit(
    this._get,
    this._setDefault,
    this._delete, [
    this._add,
    this._update,
  ]) : super(null);

  Future<void> load() async => emit(await _get());

  Future<void> makeDefault(String id) async => emit(await _setDefault(id));

  Future<void> delete(String id) async => emit(await _delete(id));

  Future<void> addAddress({
    required String fullAddress,
    required String city,
    required String landmark,
    required String label,
    double? lat,
    double? lng,
  }) async {
    if (_add != null) {
      final updated = await _add(
        fullAddress: fullAddress,
        city: city,
        landmark: landmark,
        label: label,
        lat: lat,
        lng: lng,
      );
      emit(updated);
    }
  }

  Future<void> updateAddress({
    required String id,
    required String fullAddress,
    required String city,
    required String landmark,
    required String label,
    double? lat,
    double? lng,
  }) async {
    if (_update != null) {
      final updated = await _update(
        id: id,
        fullAddress: fullAddress,
        city: city,
        landmark: landmark,
        label: label,
        lat: lat,
        lng: lng,
      );
      emit(updated);
    }
  }
}
