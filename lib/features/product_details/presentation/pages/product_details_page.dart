import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../cart/presentation/bloc/cart_cubit.dart';
import '../../../cart/presentation/widgets/cart_icon_button.dart';
import '../../../products/data/repositories/products_repository_impl.dart';
import '../../../products/domain/entities/product.dart';
import '../../domain/usecases/get_similar_products.dart';
import '../bloc/product_details_cubit.dart';

/// Replaces "Add to Cart" with "− 1 +" once the item is in the cart.
class _CartStepper extends StatelessWidget {
  final int quantity;
  final ValueChanged<int> onChanged;

  const _CartStepper({required this.quantity, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, int delta) => InkWell(
      customBorder: const CircleBorder(),
      onTap: () => onChanged(quantity + delta),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Icon(icon, size: 20, color: AppColors.navy),
      ),
    );

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.goldTint,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.gold),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          button(Icons.remove, -1),
          Text('$quantity', style: AppTextStyles.h2),
          button(Icons.add, 1),
        ],
      ),
    );
  }
}

class ProductDetailsPage extends StatelessWidget {
  final Product product;

  const ProductDetailsPage({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProductDetailsCubit(
        product,
        const GetSimilarProducts(ProductsRepositoryImpl()),
      )..load(),
      child: const _ProductDetailsView(),
    );
  }
}

class _ProductDetailsView extends StatelessWidget {
  const _ProductDetailsView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProductDetailsCubit, ProductDetailsState>(
      builder: (context, state) {
        final product = state.product;
        final cubit = context.read<ProductDetailsCubit>();

        return Scaffold(
          appBar: const AppTopBar(
            title: 'Product Details',
            actions: [CartIconButton(initialTab: productsTab)],
          ),
          body: ListView(
            children: [
              Container(
                height: 220,
                color: AppColors.surfaceMuted,
                padding: const EdgeInsets.all(16),
                child: AppImage(
                  product.image,
                  fit: BoxFit.contain,
                  placeholderIcon: Icons.shopping_bag_outlined,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.brand, style: AppTextStyles.label),
                    const SizedBox(height: 6),
                    Text(
                      product.name,
                      style: AppTextStyles.h1.copyWith(fontSize: 20),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.star, size: 14, color: AppColors.star),
                        const SizedBox(width: 4),
                        Text(
                          '${product.rating}',
                          style: AppTextStyles.bodyStrong,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '(${product.reviewCount} reviews)',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          product.price.rupees,
                          style: AppTextStyles.price.copyWith(fontSize: 22),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          product.mrp.rupees,
                          style: AppTextStyles.caption.copyWith(
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.successTint,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${product.discountPercent}% OFF',
                            style: AppTextStyles.label.copyWith(
                              color: AppColors.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 28, color: AppColors.border),
                    const Text('Select Size', style: AppTextStyles.h3),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (var i = 0; i < product.sizes.length; i++)
                          ChoiceChip(
                            label: Text(product.sizes[i]),
                            selected: i == state.sizeIndex,
                            showCheckmark: false,
                            onSelected: (_) => cubit.selectSize(i),
                            selectedColor: AppColors.goldTint,
                            backgroundColor: AppColors.surface,
                            side: BorderSide(
                              color: i == state.sizeIndex
                                  ? AppColors.navy
                                  : AppColors.border,
                            ),
                            labelStyle: AppTextStyles.caption.copyWith(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    if (state.similar.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      const Text('Similar Products', style: AppTextStyles.h2),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 78,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: state.similar.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (_, i) {
                            final p = state.similar[i];
                            return GestureDetector(
                              onTap: () => Navigator.pushReplacementNamed(
                                context,
                                AppRoutes.productDetails,
                                arguments: p,
                              ),
                              child: Container(
                                width: 170,
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    AppImage(
                                      p.image,
                                      width: 44,
                                      height: 44,
                                      borderRadius: BorderRadius.circular(8),
                                      placeholderIcon:
                                          Icons.shopping_bag_outlined,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTextStyles.caption
                                                .copyWith(
                                                  color: AppColors.navy,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          Text(
                                            p.price.rupees,
                                            style: AppTextStyles.price.copyWith(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: BlocBuilder<CartCubit, CartState>(
                builder: (context, cart) {
                  final cartCubit = context.read<CartCubit>();
                  final line = cart.items
                      .where(
                        (i) =>
                            i.product.id == product.id && i.size == state.size,
                      )
                      .firstOrNull;
                  return Row(
                    children: [
                      Expanded(
                        child: line == null
                            ? CustomButton(
                                label: 'Add to Cart',
                                variant: CustomButtonVariant.soft,
                                onPressed: () =>
                                    cartCubit.add(product, size: state.size),
                              )
                            : _CartStepper(
                                quantity: line.quantity,
                                onChanged: (q) =>
                                    cartCubit.setQuantity(line, q),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CustomButton(
                          label: 'Buy at ${product.price.rupees} ',
                          onPressed: () async {
                            final navigator = Navigator.of(context);
                            if (line == null) {
                              await cartCubit.add(product, size: state.size);
                            }
                            navigator.pushNamed(AppRoutes.cart, arguments: productsTab);
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
