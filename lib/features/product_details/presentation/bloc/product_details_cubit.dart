import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../products/domain/entities/product.dart';
import '../../domain/usecases/get_similar_products.dart';

class ProductDetailsState {
  final Product product;
  final int sizeIndex;
  final List<Product> similar;

  const ProductDetailsState({
    required this.product,
    required this.sizeIndex,
    this.similar = const [],
  });

  String get size => product.sizes.isEmpty
      ? product.sizeLabel
      : product.sizes[sizeIndex.clamp(0, product.sizes.length - 1)];

  ProductDetailsState copyWith({int? sizeIndex, List<Product>? similar}) =>
      ProductDetailsState(
        product: product,
        sizeIndex: sizeIndex ?? this.sizeIndex,
        similar: similar ?? this.similar,
      );
}

class ProductDetailsCubit extends Cubit<ProductDetailsState> {
  final GetSimilarProducts _getSimilar;

  ProductDetailsCubit(Product product, this._getSimilar)
    : super(
        ProductDetailsState(
          product: product,
          // Figma pre-selects the middle size.
          sizeIndex: product.sizes.length > 1 ? 1 : 0,
        ),
      );

  Future<void> load() async =>
      emit(state.copyWith(similar: await _getSimilar(state.product)));

  void selectSize(int index) => emit(state.copyWith(sizeIndex: index));
}
