import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/wallet_repository.dart';
import '../../domain/entities/wallet_info.dart';

class WalletState {
  final bool loading;
  final bool loadingMore;
  final WalletInfo? info;
  final String? selectedType; // null = All, 'credit', 'debit'
  final String? error;

  const WalletState({
    this.loading = false,
    this.loadingMore = false,
    this.info,
    this.selectedType,
    this.error,
  });

  WalletState copyWith({
    bool? loading,
    bool? loadingMore,
    WalletInfo? info,
    Object? selectedType = _sentinel,
    String? error,
  }) {
    return WalletState(
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      info: info ?? this.info,
      selectedType: identical(selectedType, _sentinel)
          ? this.selectedType
          : selectedType as String?,
      error: error,
    );
  }
}

const _sentinel = Object();

class WalletCubit extends Cubit<WalletState> {
  final WalletRepository _repository;

  WalletCubit({WalletRepository? repository})
    : _repository = repository ?? const WalletRepository(),
      super(const WalletState());

  Future<void> load({String? type}) async {
    emit(state.copyWith(loading: true, selectedType: type, error: null));
    try {
      final info = await _repository.getWallet(type: type, page: 1);
      emit(state.copyWith(loading: false, info: info));
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> loadMore() async {
    final current = state.info;
    if (current == null || !current.hasMore || state.loadingMore) return;

    emit(state.copyWith(loadingMore: true, error: null));
    try {
      final nextPage = current.currentPage + 1;
      final next = await _repository.getWallet(
        type: state.selectedType,
        page: nextPage,
      );
      final merged = next.copyWith(
        transactions: [...current.transactions, ...next.transactions],
      );
      emit(state.copyWith(loadingMore: false, info: merged));
    } catch (e) {
      emit(state.copyWith(loadingMore: false, error: e.toString()));
    }
  }
}
