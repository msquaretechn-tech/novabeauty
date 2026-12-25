import '../../../offers/data/repositories/offers_repository_impl.dart';
import '../../../products/data/repositories/products_repository_impl.dart';
import '../../../services/data/repositories/services_repository_impl.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../domain/entities/search_result.dart';
import '../../domain/repositories/search_repository.dart';

/// Searches services, products, and combos directly via backend APIs
/// without client-side text filtering.
class SearchRepositoryImpl implements SearchRepository {
  const SearchRepositoryImpl();

  @override
  Future<List<SearchResult>> search(
    String query, {
    SearchFilter filter = SearchFilter.all,
    int page = 1,
    int limit = 20,
  }) async {
    final q = query.trim();
    final results = <SearchResult>[];

    final includeServices =
        filter == SearchFilter.all || filter == SearchFilter.services;
    final includeProducts =
        filter == SearchFilter.all || filter == SearchFilter.products;
    final includeCombos =
        q.isEmpty &&
        page == 1 &&
        (filter == SearchFilter.all || filter == SearchFilter.combos);

    final servicesFuture = includeServices
        ? const ServicesRepositoryImpl().getAllServices(
            search: q.isNotEmpty ? q : null,
            page: page,
            limit: limit,
          )
        : Future.value(const []);

    final productsFuture = includeProducts
        ? const ProductsRepositoryImpl().getProducts(
            search: q.isNotEmpty ? q : null,
            page: page,
            limit: limit,
          )
        : Future.value(const []);

    final services = await servicesFuture;
    final products = await productsFuture;

    for (final s in services) {
      results.add(
        SearchResult(
          type: SearchResultType.service,
          id: s.id,
          title: s.name,
          subtitle: '${s.durationMinutes} mins',
          price: s.price,
          rating: s.rating,
          reviewCount: s.reviewCount,
          image: s.image,
          payload: s,
        ),
      );
    }

    for (final p in products) {
      results.add(
        SearchResult(
          type: SearchResultType.product,
          id: p.id,
          title: p.name,
          subtitle: p.sizeLabel,
          price: p.price,
          image: p.image,
          payload: p,
        ),
      );
    }

    if (includeCombos) {
      final offers = await const OffersRepositoryImpl().getOffers();
      for (final c in offers.combos) {
        results.add(
          SearchResult(
            type: SearchResultType.combo,
            id: c.id,
            title: c.title,
            subtitle: 'Save ${c.savings.rupees}',
            price: c.price,
            image: c.images.firstWhere((i) => i != null, orElse: () => null),
            payload: c,
          ),
        );
      }
    }

    return results;
  }
}
