import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/referral_repository.dart';
import '../../domain/entities/referral_info.dart';

enum ReferralStatus { initial, loading, loaded, failure }

class ReferralState {
  final ReferralStatus status;
  final ReferralInfo? info;
  final String? message;

  const ReferralState({
    this.status = ReferralStatus.initial,
    this.info,
    this.message,
  });
}

class ReferralCubit extends Cubit<ReferralState> {
  final ReferralRepository _repository;

  ReferralCubit(this._repository) : super(const ReferralState());

  Future<void> load() async {
    emit(const ReferralState(status: ReferralStatus.loading));
    try {
      final info = await _repository.getReferralInfo();
      emit(ReferralState(status: ReferralStatus.loaded, info: info));
    } catch (e) {
      emit(
        ReferralState(
          status: ReferralStatus.failure,
          message: e.toString(),
        ),
      );
    }
  }
}
