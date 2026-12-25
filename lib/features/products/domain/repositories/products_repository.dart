import '../entities/product.dart';
import '../entities/product_category.dart';

abstract class ProductsRepository {
  Future<List<ProductCategory>> getCategories();

  Future<List<Product>> getProducts({
    String? categoryId,
    String? search,
    int? page,
    int? limit,
  });

  Future<Product?> getProductById(String id);
}
