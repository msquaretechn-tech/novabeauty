import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/search_result.dart';
import '../../domain/usecases/search_catalog.dart';

class SearchState {
  final String query;
  final SearchFilter filter;
  final List<SearchResult> matches;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;

  const SearchState({
    this.query = '',
    this.filter = SearchFilter.all,
    this.matches = const [],
    this.loading = false,
    this.loadingMore = false,
    this.hasMore = false,
  });

  List<SearchResult> get visible => matches;
}

class SearchCubit extends Cubit<SearchState> {
  static const int pageSize = 20;

  final SearchCatalog _search;
  Timer? _debounce;
  int _page = 1;
  int _requestId = 0;

  SearchCubit(this._search, {String query = '', SearchFilter? filter})
    : super(SearchState(query: query, filter: filter ?? SearchFilter.all));

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }

  Future<void> load() => _fetch(query: state.query, filter: state.filter);

  void setQuery(String query) {
    final trimmed = query.trim();
    _debounce?.cancel();
    emit(
      SearchState(
        query: trimmed,
        filter: state.filter,
        matches: state.matches,
        loading: true,
      ),
    );
    if (trimmed.isEmpty) {
      _fetch(query: trimmed, filter: state.filter);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _fetch(query: trimmed, filter: state.filter);
    });
  }

  Future<void> submitQuery(String query) {
    _debounce?.cancel();
    return _fetch(query: query.trim(), filter: state.filter);
  }

  Future<void> setFilter(SearchFilter filter) {
    _debounce?.cancel();
    if (filter == state.filter && state.matches.isNotEmpty) {
      return Future.value();
    }
    return _fetch(query: state.query, filter: filter);
  }

  Future<void> _fetch({
    required String query,
    required SearchFilter filter,
  }) async {
    final reqId = ++_requestId;
    _page = 1;
    emit(
      SearchState(
        query: query,
        filter: filter,
        matches: const [],
        loading: true,
      ),
    );
    final results = await _search(
      query,
      filter: filter,
      page: _page,
      limit: pageSize,
    );
    if (isClosed || reqId != _requestId) return;
    emit(
      SearchState(
        query: query,
        filter: filter,
        matches: results,
        loading: false,
        hasMore: _canLoadMore(results, filter),
      ),
    );
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    final reqId = _requestId;
    final nextPage = _page + 1;
    emit(
      SearchState(
        query: state.query,
        filter: state.filter,
        matches: state.matches,
        loadingMore: true,
        hasMore: state.hasMore,
      ),
    );
    final nextResults = await _search(
      state.query,
      filter: state.filter,
      page: nextPage,
      limit: pageSize,
    );
    if (isClosed || reqId != _requestId) return;
    final seen = {for (final r in state.matches) '${r.type.name}:${r.id}'};
    final merged = [
      ...state.matches,
      for (final r in nextResults)
        if (seen.add('${r.type.name}:${r.id}')) r,
    ];
    _page = nextPage;
    emit(
      SearchState(
        query: state.query,
        filter: state.filter,
        matches: merged,
        loadingMore: false,
        hasMore: _canLoadMore(nextResults, state.filter),
      ),
    );
  }

  bool _canLoadMore(List<SearchResult> pageItems, SearchFilter filter) {
    if (filter == SearchFilter.combos) return false;
    final servicesCount =
        pageItems.where((r) => r.type == SearchResultType.service).length;
    final productsCount =
        pageItems.where((r) => r.type == SearchResultType.product).length;
    return servicesCount >= pageSize || productsCount >= pageSize;
  }
}
