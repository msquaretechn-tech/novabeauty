import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../checkout/data/repositories/checkout_repository_impl.dart';
import '../../../checkout/domain/entities/coupon_apply_result.dart';
import '../../../checkout/domain/usecases/apply_coupon.dart';
import '../../../products/domain/entities/product.dart';
import '../../../profile/data/repositories/profile_repository_impl.dart';
import '../../../profile/domain/repositories/profile_repository.dart';
import '../../../services/domain/entities/service_item.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/usecases/cart_usecases.dart';

class CartState {
  final List<CartItem> items;
  final String deliveryAddress;
  final dynamic deliveryAddressId;
  final String? errorMessage;
  final String? couponCode;
  final double discount;
  final bool applyingCoupon;
  final String? couponMessage;
  final bool couponError;
  final CouponApplyResult? couponResult;

  const CartState({
    this.items = const [],
    this.deliveryAddress = '',
    this.deliveryAddressId,
    this.errorMessage,
    this.couponCode,
    this.discount = 0,
    this.applyingCoupon = false,
    this.couponMessage,
    this.couponError = false,
    this.couponResult,
  });

  /// Total units across all lines, shown on the cart badge.
  int get totalQuantity => items.fold(0, (sum, i) => sum + i.quantity);

  List<CartItem> get serviceItems => items.where((i) => i.isService).toList();
  List<CartItem> get productItems => items.where((i) => i.isProduct).toList();
  bool get hasServices => items.any((i) => i.isService);
  bool get hasProducts => items.any((i) => i.isProduct);

  double get servicesTotal =>
      serviceItems.fold(0, (sum, i) => sum + i.lineTotal);
  double get productsTotal =>
      productItems.fold(0, (sum, i) => sum + i.lineTotal);

  /// The cart line for [productId] (the first one if several sizes exist).
  CartItem? itemFor(String productId) {
    for (final i in items) {
      if (i.isProduct && i.product.id == productId) return i;
    }
    return null;
  }

  /// The cart line for [serviceId].
  CartItem? serviceItemFor(String serviceId) {
    for (final i in items) {
      if (i.isService && i.product.id == serviceId) return i;
    }
    return null;
  }

  double get itemsTotal => items.fold(0, (sum, i) => sum + i.lineTotal);
  double get deliveryFee => 0;
  double get total {
    final raw = itemsTotal + deliveryFee - discount;
    return raw < 0 ? 0 : raw;
  }

  CartState copyWith({
    List<CartItem>? items,
    String? deliveryAddress,
    dynamic deliveryAddressId,
    String? errorMessage,
    bool clearError = false,
    String? couponCode,
    bool clearCouponCode = false,
    double? discount,
    bool? applyingCoupon,
    String? couponMessage,
    bool clearCouponMessage = false,
    bool? couponError,
    CouponApplyResult? couponResult,
    bool clearCouponResult = false,
  }) => CartState(
    items: items ?? this.items,
    deliveryAddress: deliveryAddress ?? this.deliveryAddress,
    deliveryAddressId: deliveryAddressId ?? this.deliveryAddressId,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    couponCode: clearCouponCode ? null : (couponCode ?? this.couponCode),
    discount: discount ?? this.discount,
    applyingCoupon: applyingCoupon ?? this.applyingCoupon,
    couponMessage: clearCouponMessage
        ? null
        : (couponMessage ?? this.couponMessage),
    couponError: couponError ?? this.couponError,
    couponResult: clearCouponResult
        ? null
        : (couponResult ?? this.couponResult),
  );
}

class CartCubit extends Cubit<CartState> {
  final GetCartItems _getItems;
  final AddToCart _add;
  final UpdateCartQuantity _setQuantity;
  final RemoveFromCart _remove;
  final ClearCart _clear;
  final ProfileRepository _profileRepository;
  final ApplyCoupon? _applyCouponUseCase;

  CartCubit(
    this._getItems,
    this._add,
    this._setQuantity,
    this._remove,
    this._clear, {
    ProfileRepository? profileRepository,
    ApplyCoupon? applyCoupon,
  }) : _profileRepository = profileRepository ?? ProfileRepositoryImpl.shared,
       _applyCouponUseCase = applyCoupon,
       super(const CartState());

  static CartCubit? maybeOf(BuildContext context) {
    try {
      return BlocProvider.of<CartCubit>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  ApplyCoupon get _applyCoupon =>
      _applyCouponUseCase ?? ApplyCoupon(CheckoutRepositoryImpl());

  void _emitItems(List<CartItem> items) {
    final activeCode = state.couponCode;
    final clearCoupon = items.isEmpty;
    emit(
      state.copyWith(
        items: items,
        clearError: true,
        clearCouponCode: clearCoupon,
        discount: clearCoupon ? 0 : state.discount,
        clearCouponMessage: clearCoupon,
        couponError: clearCoupon ? false : state.couponError,
        clearCouponResult: clearCoupon,
      ),
    );
    if (!clearCoupon && activeCode != null && activeCode.isNotEmpty) {
      applyCoupon(activeCode);
    }
  }

  Future<void> loadAddress() async {
    if (!AuthSession.isAuthenticated) return;
    try {
      final addresses = await _profileRepository.getAddresses();
      if (addresses.isNotEmpty) {
        final chosen = addresses.firstWhere(
          (a) => a.isDefault,
          orElse: () => addresses.first,
        );
        emit(
          state.copyWith(
            deliveryAddress: chosen.line,
            deliveryAddressId: chosen.id,
            clearError: true,
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> load() async {
    _emitItems(await _getItems());
    await loadAddress();
  }

  void _emitError(String message) =>
      emit(state.copyWith(errorMessage: message));

  Future<void> applyCoupon(String code, {String? city}) async {
    final clean = code.trim();
    if (clean.isEmpty || state.items.isEmpty) return;
    emit(state.copyWith(applyingCoupon: true, clearError: true));

    final queryCity = city ?? (AuthSession.currentUser?['city'] as String?);
    final result = await _applyCoupon(
      clean,
      state.itemsTotal,
      city: queryCity,
    );

    if (result.success && result.discountAmount > 0) {
      emit(
        state.copyWith(
          couponCode: result.code ?? clean,
          discount: result.discountAmount,
          applyingCoupon: false,
          couponError: false,
          couponMessage: result.message.isNotEmpty
              ? result.message
              : 'Coupon applied successfully',
          couponResult: result,
        ),
      );
    } else {
      emit(
        state.copyWith(
          clearCouponCode: true,
          discount: 0,
          applyingCoupon: false,
          couponError: true,
          couponMessage: result.message.isNotEmpty
              ? result.message
              : 'Coupon not applicable',
          clearCouponResult: true,
        ),
      );
    }
  }

  void removeCoupon() {
    emit(
      state.copyWith(
        clearCouponCode: true,
        discount: 0,
        applyingCoupon: false,
        couponError: false,
        clearCouponMessage: true,
        clearCouponResult: true,
      ),
    );
  }

  Future<void> add(Product product, {String? size, int quantity = 1}) async {
    try {
      _emitItems(
        await _add(
          CartItem(
            itemType: 'product',
            product: product,
            size:
                size ??
                (product.sizes.isEmpty
                    ? product.sizeLabel
                    : product.sizes.first),
            quantity: quantity,
          ),
        ),
      );
    } on ApiException catch (e) {
      _emitError(e.message);
    }
  }

  Future<void> addService(ServiceItem service, {int quantity = 1}) async {
    final durationLabel = '${service.durationMinutes} mins';
    final asProduct = Product(
      id: service.id,
      categoryId: service.categoryId,
      brand: service.beauticianName,
      name: service.name,
      sizeLabel: durationLabel,
      rating: service.rating,
      reviewCount: service.reviewCount,
      price: service.price,
      mrp: service.price,
      image: service.image,
      sizes: [durationLabel],
    );
    try {
      _emitItems(
        await _add(
          CartItem(
            itemType: 'service',
            product: asProduct,
            size: durationLabel,
            quantity: quantity,
            durationMinutes: service.durationMinutes,
          ),
        ),
      );
    } on ApiException catch (e) {
      _emitError(e.message);
    }
  }

  Future<void> removeServices() async {
    final toRemove = state.serviceItems;
    if (toRemove.isEmpty) return;
    if (!state.hasProducts) {
      await clear();
      return;
    }
    try {
      var updated = state.items;
      for (final item in toRemove) {
        updated = await _remove(item.id);
      }
      _emitItems(updated);
    } on ApiException catch (e) {
      _emitError(e.message);
    }
  }

  Future<void> setQuantity(CartItem item, int quantity) async {
    try {
      _emitItems(await _setQuantity(item.id, quantity));
    } on ApiException catch (e) {
      _emitError(e.message);
    }
  }

  Future<void> remove(CartItem item) async {
    try {
      _emitItems(await _remove(item.id));
    } on ApiException catch (e) {
      _emitError(e.message);
    }
  }

  Future<void> clear() async {
    try {
      _emitItems(await _clear());
    } on ApiException catch (e) {
      _emitError(e.message);
    }
  }
}
