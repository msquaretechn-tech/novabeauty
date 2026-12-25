import '../entities/product.dart';
import '../repositories/products_repository.dart';

class GetProducts {
  final ProductsRepository _repository;

  const GetProducts(this._repository);

  Future<List<Product>> call({
    String? categoryId,
    String? search,
    int? page,
    int? limit,
  }) => _repository.getProducts(
    categoryId: categoryId,
    search: search,
    page: page,
    limit: limit,
  );
}

class GetProductById {
  final ProductsRepository _repository;

  const GetProductById(this._repository);

  Future<Product?> call(String id) => _repository.getProductById(id);
}
