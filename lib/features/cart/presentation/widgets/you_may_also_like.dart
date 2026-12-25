import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../products/data/repositories/products_repository_impl.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/presentation/widgets/product_card.dart';
import '../../../services/data/repositories/services_repository_impl.dart';
import '../../../services/domain/entities/service_item.dart';
import '../bloc/cart_cubit.dart';
import 'quantity_stepper.dart';

/// Horizontal list of suggestions shown below the cart items.
///
/// On the Products tab it suggests products, on the Services tab it suggests
/// services ([services] = true). Items in the same category as something
/// already in the cart come first.
class YouMayAlsoLike extends StatefulWidget {
  final bool services;

  const YouMayAlsoLike({super.key, this.services = false});

  @override
  State<YouMayAlsoLike> createState() => _YouMayAlsoLikeState();
}

class _YouMayAlsoLikeState extends State<YouMayAlsoLike> {
  late final Future<List<Object>> _suggestions = _load();

  /// Related items (same category as the cart) first, keeping the original
  /// order inside each group.
  static List<T> _relatedFirst<T>(List<T> items, bool Function(T) isRelated) =>
      [...items.where(isRelated), ...items.where((i) => !isRelated(i))];

  Future<List<Object>> _load() async {
    final cartItems = context.read<CartCubit>().state.items;
    return widget.services
        ? _loadServices(cartItems.where((i) => i.isService))
        : _loadProducts(cartItems.where((i) => i.isProduct));
  }

  Future<List<Object>> _loadProducts(Iterable<dynamic> inCartLines) async {
    final inCart = inCartLines.map((i) => i.product.id as String).toSet();
    final all = await const ProductsRepositoryImpl().getProducts();
    final categories = {
      for (final p in all)
        if (inCart.contains(p.id)) p.categoryId,
      for (final i in inCartLines) i.product.categoryId as String,
    }..remove('');
    final candidates = all.where((p) => !inCart.contains(p.id)).toList();
    return _relatedFirst<Product>(
      candidates,
      (p) => categories.contains(p.categoryId),
    ).take(10).toList();
  }

  Future<List<Object>> _loadServices(Iterable<dynamic> inCartLines) async {
    final inCart = inCartLines.map((i) => i.product.id as String).toSet();
    final all = await ServicesRepositoryImpl.shared.getAllServices();
    final categories = {
      for (final s in all)
        if (inCart.contains(s.id)) s.categoryId,
    }..removeWhere((c) => c.isEmpty || c == 'all');
    final candidates = all.where((s) => !inCart.contains(s.id)).toList();
    return _relatedFirst<ServiceItem>(
      candidates,
      (s) => categories.contains(s.categoryId),
    ).take(10).toList();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Object>>(
      future: _suggestions,
      builder: (context, snapshot) {
        final items = snapshot.data;
        if (items == null || items.isEmpty) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: 'You may also book'),
            const SizedBox(height: 10),
            SizedBox(
              height: widget.services ? 236 : 230,
              child: BlocBuilder<CartCubit, CartState>(
                builder: (context, cart) {
                  final cubit = context.read<CartCubit>();
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final item = items[i];
                      if (item is ServiceItem) {
                        final line = cart.serviceItemFor(item.id);
                        return _ServiceSuggestionCard(
                          service: item,
                          quantity: line?.quantity ?? 0,
                          onTap: () => Navigator.pushNamed(
                            context,
                            AppRoutes.serviceDetail,
                            arguments: item,
                          ),
                          onAdd: () => cubit.addService(item),
                          onQuantityChanged: (q) {
                            if (line != null) cubit.setQuantity(line, q);
                          },
                        );
                      }
                      final p = item as Product;
                      final line = cart.items
                          .where((c) => c.isProduct && c.product.id == p.id)
                          .firstOrNull;
                      return SizedBox(
                        width: 150,
                        child: ProductCard(
                          product: p,
                          quantity: line?.quantity ?? 0,
                          onTap: () => Navigator.pushNamed(
                            context,
                            AppRoutes.productDetails,
                            arguments: p,
                          ),
                          onAdd: () => cubit.add(p),
                          onQuantityChanged: (q) {
                            if (line != null) cubit.setQuantity(line, q);
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ServiceSuggestionCard extends StatelessWidget {
  final ServiceItem service;
  final int quantity;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final ValueChanged<int> onQuantityChanged;

  const _ServiceSuggestionCard({
    required this.service,
    required this.quantity,
    required this.onTap,
    required this.onAdd,
    required this.onQuantityChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 170,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppImage(
              service.image,
              width: double.infinity,
              height: 84,
              borderRadius: BorderRadius.circular(12),
            ),
            const SizedBox(height: 8),
            Text(
              service.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.h3.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 3),
            Text(
              '${service.durationMinutes} mins',
              style: AppTextStyles.caption.copyWith(fontSize: 11),
            ),
            const Spacer(),
            Row(
              children: [
                Text(
                  service.price.rupees,
                  style: AppTextStyles.price.copyWith(fontSize: 14),
                ),
                const Spacer(),
                if (quantity > 0)
                  QuantityStepper(
                    quantity: quantity,
                    onChanged: onQuantityChanged,
                  )
                else
                  SizedBox(
                    width: 64,
                    child: CustomButton(
                      label: 'Add',
                      size: CustomButtonSize.small,
                      onPressed: onAdd,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
