import '../../../products/domain/entities/product.dart';
import '../../../products/domain/repositories/products_repository.dart';

class GetSimilarProducts {
  final ProductsRepository _repository;

  const GetSimilarProducts(this._repository);

  Future<List<Product>> call(Product product) async {
    final sameCategory = await _repository.getProducts(
      categoryId: product.categoryId,
    );
    return sameCategory.where((p) => p.id != product.id).toList();
  }
}
