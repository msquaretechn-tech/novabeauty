import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../cart/presentation/bloc/cart_cubit.dart';
import '../../../cart/presentation/widgets/cart_icon_button.dart';
import '../../../home/data/repositories/home_repository_impl.dart';
import '../../../home/presentation/widgets/home_promo_banners.dart';
import '../../data/repositories/products_repository_impl.dart';
import '../../domain/usecases/get_product_categories.dart';
import '../../domain/usecases/get_products.dart';
import '../bloc/products_cubit.dart';
import '../widgets/product_card.dart';

class ProductsPage extends StatelessWidget {
  const ProductsPage({super.key});

  @override
  Widget build(BuildContext context) {
    const repository = ProductsRepositoryImpl();
    const homeRepository = HomeRepositoryImpl();
    return BlocProvider(
      create: (_) => ProductsCubit(
        const GetProductCategories(repository),
        const GetProducts(repository),
        homeRepository: homeRepository,
      )..load(),
      child: const _ProductsView(),
    );
  }
}

class _ProductsView extends StatelessWidget {
  const _ProductsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<ProductsCubit, ProductsState>(
          builder: (context, state) {
            if (state.loading) return const AppLoader();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
                  child: Row(
                    children: const [
                      Expanded(
                        child: Text('Beauty Products', style: AppTextStyles.h1),
                      ),
                      CartIconButton(initialTab: productsTab),
                    ],
                  ),
                ),
                if (state.banners.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: HomeBannerCarousel(
                      banners: state.banners,
                      height: 156,
                      imageAlignment: const Alignment(0, -0.35),
                      overlayDots: true,
                    ),
                  ),
                const Divider(height: 1, thickness: 1, color: AppColors.border),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 80,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted.withValues(alpha: 0.45),
                          border: const Border(
                            right: BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: RefreshIndicator(
                          color: AppColors.navy,
                          onRefresh: () =>
                              context.read<ProductsCubit>().refresh(),
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              for (final c in state.categories)
                                _CategoryTile(
                                  name: c.name,
                                  image: c.image,
                                  selected: c.id == state.selectedCategoryId,
                                  onTap: () => context
                                      .read<ProductsCubit>()
                                      .selectCategory(c.id),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: RefreshIndicator(
                          color: AppColors.navy,
                          onRefresh: () =>
                              context.read<ProductsCubit>().refresh(),
                          child: state.products.isEmpty
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: const [
                                    SizedBox(
                                      height: 220,
                                      child: Center(
                                        child: Text(
                                          'No products here yet',
                                          style: AppTextStyles.caption,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : BlocBuilder<CartCubit, CartState>(
                                  builder: (context, cart) => GridView.builder(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      12,
                                      16,
                                      16,
                                    ),
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 2,
                                          mainAxisSpacing: 10,
                                          crossAxisSpacing: 10,
                                          childAspectRatio: 0.64,
                                        ),
                                    itemCount: state.products.length,
                                    itemBuilder: (_, i) {
                                      final product = state.products[i];
                                      final line = cart.itemFor(product.id);
                                      final cartCubit =
                                          context.read<CartCubit>();
                                      return ProductCard(
                                        product: product,
                                        quantity: line?.quantity ?? 0,
                                        onTap: () => Navigator.pushNamed(
                                          context,
                                          AppRoutes.productDetails,
                                          arguments: product,
                                        ),
                                        onAdd: () => cartCubit.add(product),
                                        onQuantityChanged: (q) {
                                          if (line != null) {
                                            cartCubit.setQuantity(line, q);
                                          }
                                        },
                                      );
                                    },
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final String name;
  final String? image;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.name,
    required this.image,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.surface : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected ? AppColors.gold : AppColors.border,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: AppImage(
                        image,
                        width: 42,
                        height: 42,
                        fit: BoxFit.contain,
                        borderRadius: BorderRadius.circular(10),
                        placeholderIcon: Icons.auto_awesome_outlined,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10,
                        color: selected ? AppColors.navy : AppColors.textMuted,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: 3,
              height: 60,
              decoration: BoxDecoration(
                color: selected ? AppColors.navy : Colors.transparent,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
