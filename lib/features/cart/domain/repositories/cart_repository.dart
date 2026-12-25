import '../entities/cart_item.dart';

abstract class CartRepository {
  Future<List<CartItem>> getItems();

  Future<List<CartItem>> add(CartItem item);

  Future<List<CartItem>> setQuantity(String itemId, int quantity);

  Future<List<CartItem>> remove(String itemId);

  Future<List<CartItem>> clear();
}
