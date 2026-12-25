import '../entities/search_result.dart';
import '../repositories/search_repository.dart';

class SearchCatalog {
  final SearchRepository _repository;

  const SearchCatalog(this._repository);

  Future<List<SearchResult>> call(
    String query, {
    SearchFilter filter = SearchFilter.all,
    int page = 1,
    int limit = 20,
  }) => _repository.search(
    query.trim(),
    filter: filter,
    page: page,
    limit: limit,
  );
}
