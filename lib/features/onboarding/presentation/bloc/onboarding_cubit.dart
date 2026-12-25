import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/onboarding_item.dart';
import '../../domain/usecases/get_onboarding_items.dart';

class OnboardingState {
  final List<OnboardingItem> items;
  final int index;

  const OnboardingState({this.items = const [], this.index = 0});

  bool get isLast => items.isNotEmpty && index == items.length - 1;

  OnboardingState copyWith({List<OnboardingItem>? items, int? index}) =>
      OnboardingState(items: items ?? this.items, index: index ?? this.index);
}

class OnboardingCubit extends Cubit<OnboardingState> {
  final GetOnboardingItems _getItems;

  OnboardingCubit(this._getItems) : super(const OnboardingState());

  Future<void> load() async => emit(state.copyWith(items: await _getItems()));

  void pageChanged(int index) => emit(state.copyWith(index: index));
}
