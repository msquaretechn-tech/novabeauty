import '../entities/product_category.dart';
import '../repositories/products_repository.dart';

class GetProductCategories {
  final ProductsRepository _repository;

  const GetProductCategories(this._repository);

  Future<List<ProductCategory>> call() => _repository.getCategories();
}
