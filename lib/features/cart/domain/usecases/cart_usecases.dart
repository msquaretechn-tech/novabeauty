import '../entities/cart_item.dart';
import '../repositories/cart_repository.dart';

class GetCartItems {
  final CartRepository _repository;
  const GetCartItems(this._repository);
  Future<List<CartItem>> call() => _repository.getItems();
}

class AddToCart {
  final CartRepository _repository;
  const AddToCart(this._repository);
  Future<List<CartItem>> call(CartItem item) => _repository.add(item);
}

class UpdateCartQuantity {
  final CartRepository _repository;
  const UpdateCartQuantity(this._repository);
  Future<List<CartItem>> call(String itemId, int quantity) =>
      _repository.setQuantity(itemId, quantity);
}

class RemoveFromCart {
  final CartRepository _repository;
  const RemoveFromCart(this._repository);
  Future<List<CartItem>> call(String itemId) => _repository.remove(itemId);
}

class ClearCart {
  final CartRepository _repository;
  const ClearCart(this._repository);
  Future<List<CartItem>> call() => _repository.clear();
}
