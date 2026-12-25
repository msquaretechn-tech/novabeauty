import '../entities/search_result.dart';

abstract class SearchRepository {
  /// Searches the backend catalog API for [query] using [filter] and pagination.
  Future<List<SearchResult>> search(
    String query, {
    SearchFilter filter = SearchFilter.all,
    int page = 1,
    int limit = 20,
  });
}
