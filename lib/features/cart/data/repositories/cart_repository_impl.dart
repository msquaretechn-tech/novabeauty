import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/repositories/cart_repository.dart';

/// Cart repository synced with live /api/v1/cart endpoints.
class CartRepositoryImpl implements CartRepository {
  final ApiClient? _apiClient;

  CartRepositoryImpl({ApiClient? apiClient}) : _apiClient = apiClient;

  ApiClient get _client => _apiClient ?? HttpApiClient.shared;

  final List<CartItem> _items = [];

  List<CartItem> get _snapshot => List.unmodifiable(_items);

  Map<String, String> get _authHeaders => {
    if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
      'Authorization': 'Bearer ${AuthSession.token}',
  };

  List<CartItem>? _parseCartItems(Map<String, dynamic> res) {
    dynamic raw = res['items'] ?? res['cart_items'] ?? res['cart'] ?? res['data'];
    if (raw is Map<String, dynamic>) {
      raw = raw['items'] ?? raw['cart_items'] ?? raw['data'];
    }
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CartItem.fromJson)
          .toList();
    }
    return null;
  }

  /// Resolves the backend numeric/string cart_item_id if [itemId] is a local composite key like 'service|1|45 mins' or '1|Standard'.
  Future<String> _resolveServerCartItemId(String itemId) async {
    if (!itemId.contains('|')) return itemId;
    final parts = itemId.split('|');
    final itemType = parts.length >= 3 ? parts[0] : null;
    final productId = parts.length >= 3 ? parts[1] : parts.first;
    final current = await getItems();
    for (final item in current) {
      if (item.product.id == productId &&
          (itemType == null || item.itemType == itemType) &&
          item.cartItemId != null) {
        return '${item.cartItemId}';
      }
    }
    return itemId;
  }

  @override
  Future<List<CartItem>> getItems() async {
    if (AuthSession.isAuthenticated) {
      try {
        final res = await _client.get(
          ApiEndpoints.cart,
          headers: _authHeaders,
        );
        final parsed = _parseCartItems(res);
        if (res['success'] == true && parsed != null) {
          _items
            ..clear()
            ..addAll(parsed);
          return _snapshot;
        }
      } catch (_) {}
    }
    return _snapshot;
  }

  @override
  Future<List<CartItem>> add(CartItem item) async {
    if (AuthSession.isAuthenticated) {
      try {
        final res = await _client.post(
          ApiEndpoints.cart,
          headers: _authHeaders,
          body: {
            'item_id': int.tryParse(item.product.id) ?? item.product.id,
            'item_type': item.itemType,
            'quantity': item.quantity,
          },
        );
        final parsed = _parseCartItems(res);
        if (res['success'] == false) {
          throw ApiException(
            res['message']?.toString() ?? 'Could not add item to cart.',
          );
        }
        if (res['success'] == true) {
          if (parsed != null) {
            _items
              ..clear()
              ..addAll(parsed);
            return _snapshot;
          }
          return await getItems();
        }
      } catch (e) {
        if (e is ApiException) rethrow;
      }
    }

    final i = _items.indexWhere((e) => e.id == item.id);
    if (i == -1) {
      _items.add(item);
    } else {
      _items[i] = _items[i].copyWith(
        quantity: _items[i].quantity + item.quantity,
      );
    }
    return _snapshot;
  }

  @override
  Future<List<CartItem>> setQuantity(String itemId, int quantity) async {
    if (AuthSession.isAuthenticated) {
      try {
        final serverId = await _resolveServerCartItemId(itemId);
        final res = await _client.put(
          ApiEndpoints.cartItemById(serverId),
          headers: _authHeaders,
          body: {'quantity': quantity},
        );
        final parsed = _parseCartItems(res);
        if (res['success'] == false) {
          throw ApiException(
            res['message']?.toString() ?? 'Could not add item to cart.',
          );
        }
        if (res['success'] == true) {
          if (parsed != null) {
            _items
              ..clear()
              ..addAll(parsed);
            return _snapshot;
          }
          return await getItems();
        }
      } catch (e) {
        if (e is ApiException) rethrow;
      }
    }

    final i = _items.indexWhere((e) => e.id == itemId);
    if (i != -1) {
      if (quantity <= 0) {
        _items.removeAt(i);
      } else {
        _items[i] = _items[i].copyWith(quantity: quantity);
      }
    }
    return _snapshot;
  }

  @override
  Future<List<CartItem>> remove(String itemId) async {
    if (AuthSession.isAuthenticated) {
      try {
        final serverId = await _resolveServerCartItemId(itemId);
        final res = await _client.delete(
          ApiEndpoints.cartItemById(serverId),
          headers: _authHeaders,
        );
        final parsed = _parseCartItems(res);
        if (res['success'] == false) {
          throw ApiException(
            res['message']?.toString() ?? 'Could not add item to cart.',
          );
        }
        if (res['success'] == true) {
          if (parsed != null) {
            _items
              ..clear()
              ..addAll(parsed);
            return _snapshot;
          }
          return await getItems();
        }
      } catch (e) {
        if (e is ApiException) rethrow;
      }
    }

    _items.removeWhere((e) => e.id == itemId);
    return _snapshot;
  }

  @override
  Future<List<CartItem>> clear() async {
    if (AuthSession.isAuthenticated) {
      try {
        final res = await _client.delete(
          ApiEndpoints.cart,
          headers: _authHeaders,
        );
        if (res['success'] == true) {
          _items.clear();
          return _snapshot;
        }
      } catch (_) {}
    }

    _items.clear();
    return _snapshot;
  }
}
