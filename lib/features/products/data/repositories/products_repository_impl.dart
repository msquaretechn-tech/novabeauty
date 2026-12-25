import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_category.dart';
import '../../domain/repositories/products_repository.dart';
import '../models/product_category_model.dart';
import '../models/product_model.dart';

class ProductsRepositoryImpl implements ProductsRepository {
  final ApiClient? _apiClient;

  const ProductsRepositoryImpl({ApiClient? apiClient}) : _apiClient = apiClient;

  ApiClient get _client => _apiClient ?? HttpApiClient.shared;

  static const faceCare = 'face-care';
  static const makeUp = 'make-up';

  @override
  Future<List<ProductCategory>> getCategories() async {
    try {
      final res = await _client.get(ApiEndpoints.productCategories);
      final raw = res['categories'] ?? res['data'];
      if (res['success'] == true && raw is List) {
        final list = raw
            .whereType<Map<String, dynamic>>()
            .map(ProductCategoryModel.fromJson)
            .toList();
        if (list.isNotEmpty) return list;
      }
    } catch (_) {}
    return const [];
  }

  @override
  Future<List<Product>> getProducts({
    String? categoryId,
    String? search,
    int? page,
    int? limit,
  }) async {
    try {
      final res = await _client.get(
        ApiEndpoints.products,
        query: {
          if (search != null && search.isNotEmpty) 'search': search,
          if (categoryId != null && categoryId.isNotEmpty && categoryId != 'all')
            'category': categoryId,
          'page': '${page ?? 1}',
          'limit': '${limit ?? 20}',
        },
      );
      final rawList = res['products'] ?? res['data'];
      if (res['success'] == true && rawList is List) {
        final list = rawList
            .whereType<Map<String, dynamic>>()
            .map(ProductModel.fromJson)
            .toList();
        if (list.isNotEmpty) {
          return list;
        }
      }

      // If category-filtered query returned empty, fetch unfiltered products
      if (categoryId != null && categoryId.isNotEmpty && categoryId != 'all') {
        final allRes = await _client.get(
          ApiEndpoints.products,
          query: {
            if (search != null && search.isNotEmpty) 'search': search,
            'page': '${page ?? 1}',
            'limit': '${limit ?? 20}',
          },
        );
        final allRaw = allRes['products'] ?? allRes['data'];
        if (allRes['success'] == true && allRaw is List) {
          final allList = allRaw
              .whereType<Map<String, dynamic>>()
              .map(ProductModel.fromJson)
              .toList();
          if (allList.isNotEmpty) {
            final normalizedCat =
                categoryId.toLowerCase().replaceAll(' ', '-');
            final matched = allList
                .where((p) => p.categoryId == normalizedCat)
                .toList();
            return matched.isNotEmpty ? matched : allList;
          }
        }
      }
    } catch (_) {}

    return const [];
  }

  @override
  Future<Product?> getProductById(String id) async {
    try {
      final res = await _client.get(ApiEndpoints.productById(id));
      final raw = res['product'] ?? res['data'];
      if (res['success'] == true && raw is Map<String, dynamic>) {
        return ProductModel.fromJson(raw);
      }
    } catch (_) {}

    return null;
  }
}
