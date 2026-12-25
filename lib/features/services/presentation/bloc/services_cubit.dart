import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/service_item.dart';
import '../../domain/usecases/services_usecases.dart';

class ServicesState {
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final List<String> filters;
  final int filterIndex;
  final List<ServiceItem> all;

  const ServicesState({
    this.loading = true,
    this.loadingMore = false,
    this.hasMore = false,
    this.filters = const [],
    this.filterIndex = 0,
    this.all = const [],
  });

  /// The first chip is "All", which shows everything.
  List<ServiceItem> get visible => filterIndex == 0
      ? all
      : all.where((s) => s.filter == filters[filterIndex]).toList();

  ServicesState copyWith({
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    List<String>? filters,
    int? filterIndex,
    List<ServiceItem>? all,
  }) => ServicesState(
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    hasMore: hasMore ?? this.hasMore,
    filters: filters ?? this.filters,
    filterIndex: filterIndex ?? this.filterIndex,
    all: all ?? this.all,
  );
}

class ServicesCubit extends Cubit<ServicesState> {
  static const int pageSize = 20;

  final GetServiceFilters _getFilters;
  final GetServices _getServices;
  final String categoryId;

  int _page = 1;
  String? _city;

  ServicesCubit(this._getFilters, this._getServices, this.categoryId)
    : super(const ServicesState());

  List<String> _buildFilters(List<ServiceItem> items) {
    final dynamicFilters = <String>{
      for (final s in items)
        if (s.filter.trim().isNotEmpty &&
            s.filter.trim().toLowerCase() != s.categoryId.trim().toLowerCase() &&
            s.filter.trim().toLowerCase() != 'all')
          s.filter.trim(),
    };
    return dynamicFilters.isNotEmpty
        ? ['All', ...dynamicFilters]
        : const ['All'];
  }

  Future<void> load({String? city}) async {
    _city = city;
    _page = 1;
    final items = await _getServices(
      categoryId,
      city: city,
      page: 1,
      limit: pageSize,
    );
    emit(
      ServicesState(
        loading: false,
        loadingMore: false,
        hasMore: items.length >= pageSize,
        filters: _buildFilters(items),
        all: items,
      ),
    );
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    emit(state.copyWith(loadingMore: true));
    final nextPage = _page + 1;
    final items = await _getServices(
      categoryId,
      city: _city,
      page: nextPage,
      limit: pageSize,
    );
    if (items.isEmpty) {
      emit(state.copyWith(loadingMore: false, hasMore: false));
      return;
    }
    _page = nextPage;
    final existingIds = state.all.map((s) => s.id).toSet();
    final merged = [
      ...state.all,
      for (final item in items)
        if (existingIds.add(item.id)) item,
    ];
    final filters = _buildFilters(merged);
    final safeIndex = state.filterIndex < filters.length ? state.filterIndex : 0;
    emit(
      state.copyWith(
        loading: false,
        loadingMore: false,
        hasMore: items.length >= pageSize,
        filters: filters,
        filterIndex: safeIndex,
        all: merged,
      ),
    );
  }

  void selectFilter(int index) => emit(state.copyWith(filterIndex: index));
}
