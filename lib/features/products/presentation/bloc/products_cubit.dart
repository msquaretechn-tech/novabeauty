import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../home/domain/entities/promotional_banner.dart';
import '../../../home/domain/repositories/home_repository.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_category.dart';
import '../../domain/usecases/get_product_categories.dart';
import '../../domain/usecases/get_products.dart';

class ProductsState {
  final bool loading;
  final List<ProductCategory> categories;
  final String? selectedCategoryId;
  final List<Product> products;
  final List<PromotionalBanner> banners;

  const ProductsState({
    this.loading = true,
    this.categories = const [],
    this.selectedCategoryId,
    this.products = const [],
    this.banners = const [],
  });
}

class ProductsCubit extends Cubit<ProductsState> {
  final GetProductCategories _getCategories;
  final GetProducts _getProducts;
  final HomeRepository? _homeRepository;

  ProductsCubit(
    this._getCategories,
    this._getProducts, {
    HomeRepository? homeRepository,
  }) : _homeRepository = homeRepository,
       super(const ProductsState());

  Future<void> load() => _fetchAndEmit();

  /// Refreshes categories, products, and top banners while preserving the
  /// active category if it still exists in the refreshed list.
  Future<void> refresh() =>
      _fetchAndEmit(preferredCategoryId: state.selectedCategoryId);

  Future<void> _fetchAndEmit({String? preferredCategoryId}) async {
    final categoriesFuture = _getCategories();
    final bannersFuture =
        _homeRepository?.getBanners() ?? Future.value(const <PromotionalBanner>[]);
    final categories = await categoriesFuture;
    final banners = await bannersFuture;
    final hasPreferred =
        preferredCategoryId != null &&
        categories.any((c) => c.id == preferredCategoryId);
    final activeCategoryId = hasPreferred
        ? preferredCategoryId
        : (categories.isEmpty ? null : categories.first.id);
    final products = await _getProducts(categoryId: activeCategoryId);

    final fallbackImage = products
        .map((p) => p.image?.trim() ?? '')
        .firstWhere((img) => img.isNotEmpty, orElse: () => '');

    final enrichedCategories = categories.map((c) {
      if ((c.image?.trim().isNotEmpty ?? false) ||
          c.id != activeCategoryId ||
          fallbackImage.isEmpty) {
        return c;
      }
      return ProductCategory(
        id: c.id,
        name: c.name,
        slug: c.slug,
        productCount: c.productCount,
        image: fallbackImage,
      );
    }).toList();

    emit(
      ProductsState(
        loading: false,
        categories: enrichedCategories,
        selectedCategoryId: activeCategoryId,
        products: products,
        banners: banners,
      ),
    );
  }

  Future<void> selectCategory(String id) async {
    emit(
      ProductsState(
        loading: false,
        categories: state.categories,
        selectedCategoryId: id,
        products: await _getProducts(categoryId: id),
        banners: state.banners,
      ),
    );
  }
}
