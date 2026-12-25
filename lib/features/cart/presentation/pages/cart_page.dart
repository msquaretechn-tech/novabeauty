import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/num_extensions.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../checkout/data/repositories/checkout_repository_impl.dart';
import '../../../checkout/domain/entities/booking_draft.dart';
import '../../../checkout/domain/usecases/place_order.dart';
import '../../../offers/data/repositories/offers_repository_impl.dart';
import '../../domain/entities/cart_item.dart';
import '../bloc/cart_cubit.dart';
import '../widgets/cart_icon_button.dart' show productsTab, servicesTab;
import '../widgets/quantity_stepper.dart';
import '../widgets/you_may_also_like.dart';

class CartPage extends StatefulWidget {
  final int? initialTab;

  const CartPage({super.key, this.initialTab});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    final state = context.read<CartCubit>().state;
    final defaultTab =
        widget.initialTab ??
        (state.hasProducts && !state.hasServices ? productsTab : servicesTab);
    _tabController =
        TabController(
          length: 2,
          vsync: this,
          initialIndex: defaultTab.clamp(0, 1),
        )..addListener(() {
          if (mounted) setState(() {});
        });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder(BuildContext context, CartState state) async {
    final cart = context.read<CartCubit>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final productItems = state.productItems;
    final hasMixed = state.hasServices;
    final productsTotal = (state.productsTotal - state.discount).clamp(
      0.0,
      double.infinity,
    );
    try {
      final confirmation = await const PlaceOrder(CheckoutRepositoryImpl())(
        items: productItems,
        address: state.deliveryAddress,
        addressId: state.deliveryAddressId,
        total: productsTotal,
        fromCart: !hasMixed,
        couponCode: state.couponCode,
      );
      if (hasMixed) {
        for (final item in productItems) {
          await cart.remove(item);
        }
      } else {
        await cart.clear();
      }
      navigator.pushReplacementNamed(
        AppRoutes.orderPlaced,
        arguments: confirmation,
      );
    } on BookingValidationException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not place the order. Try again.')),
      );
    }
  }

  void _bookServices(BuildContext context, CartState state) {
    final services = state.serviceItems;
    if (services.isEmpty) return;
    final first = services.first;
    final totalDuration = services.fold<int>(
      0,
      (sum, item) =>
          sum +
          (item.durationMinutes > 0 ? item.durationMinutes : 45) *
              item.quantity,
    );
    final summaryName = services.length == 1
        ? first.product.name
        : '${first.product.name} + ${services.length - 1} more';
    final draft = BookingDraft(
      serviceId: int.tryParse(first.product.id) ?? first.product.id,
      serviceName: summaryName,
      image: first.product.image,
      durationMinutes: totalDuration,
      price: state.servicesTotal,
      beauticianName: first.product.brand.isNotEmpty
          ? first.product.brand
          : 'Nova Professional',
      beauticianRole: 'Beauty Expert',
      beauticianRating: first.product.rating,
      address: state.deliveryAddress,
      addressId: state.deliveryAddressId,
      fromCart: true,
      services: services
          .map(
            (item) => <String, dynamic>{
              'service_id': int.tryParse(item.product.id) ?? item.product.id,
              'quantity': item.quantity,
              'name': item.product.name,
              'price': item.product.price,
              'duration_minutes': item.durationMinutes > 0
                  ? item.durationMinutes
                  : 45,
              'image': item.product.image,
            },
          )
          .toList(),
    );
    Navigator.pushNamed(
      context,
      AppRoutes.reschedule,
      arguments: RescheduleArgs(title: 'Select Date & Time', draft: draft),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CartCubit, CartState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      },
      builder: (context, state) {
        final productItems = state.productItems;
        final serviceItems = state.serviceItems;
        final productsNetTotal = (state.productsTotal - state.discount).clamp(
          0.0,
          double.infinity,
        );
        final activeTab = _tabController.index;
        final showProductBar =
            activeTab == productsTab && productItems.isNotEmpty;
        final showServiceBar =
            activeTab == servicesTab && serviceItems.isNotEmpty;

        return Scaffold(
          appBar: AppTopBar(title: 'My Cart (${state.items.length})'),
          body: Column(
            children: [
              Container(
                color: AppColors.surface,
                child: TabBar(
                  controller: _tabController,
                  labelColor: AppColors.navy,
                  unselectedLabelColor: AppColors.textMuted,
                  indicatorColor: AppColors.gold,
                  dividerColor: AppColors.border,
                  labelStyle: AppTextStyles.bodyStrong,
                  tabs: [
                    Tab(text: 'Services (${serviceItems.length})'),
                    Tab(text: 'Products (${productItems.length})'),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildServicesTab(context, state, serviceItems),
                    _buildProductsTab(
                      context,
                      state,
                      productItems,
                      productsNetTotal,
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: showProductBar
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: CustomButton(
                      label: 'Place Order — ${productsNetTotal.rupees}',
                      onPressed: () => _placeOrder(context, state),
                    ),
                  ),
                )
              : showServiceBar
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: CustomButton(
                      label: 'Book Appointment — ${state.servicesTotal.rupees}',
                      variant: CustomButtonVariant.gold,
                      onPressed: () => _bookServices(context, state),
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }

  Widget _buildProductsTab(
    BuildContext context,
    CartState state,
    List<CartItem> productItems,
    double productsNetTotal,
  ) {
    if (productItems.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.shopping_bag_outlined,
                size: 44,
                color: AppColors.textMuted,
              ),
              SizedBox(height: 10),
              Text('Your product cart is empty', style: AppTextStyles.body),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        for (final item in productItems) ...[
          _CartItemCard(item: item),
          const SizedBox(height: 10),
        ],
        _CartCouponSection(state: state),
        const SizedBox(height: 10),
        _AddressTile(
          title: 'Delivery Address',
          address: state.deliveryAddress,
          emptyText: 'No delivery address selected',
        ),
        const SizedBox(height: 10),
        _Tile(
          child: Column(
            children: [
              _Row('Items Total', state.productsTotal.rupees),
              const SizedBox(height: 8),
              _Row('Delivery Fee', 'FREE', valueColor: AppColors.success),
              if (state.discount > 0) ...[
                const SizedBox(height: 8),
                _Row(
                  'Coupon Discount',
                  '-${state.discount.rupees}',
                  valueColor: AppColors.success,
                ),
              ],
              const Divider(height: 24, color: AppColors.border),
              Row(
                children: [
                  const Text('Total Amount', style: AppTextStyles.h2),
                  const Spacer(),
                  Text(
                    productsNetTotal.rupees,
                    style: AppTextStyles.price.copyWith(fontSize: 16),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const YouMayAlsoLike(),
      ],
    );
  }

  Widget _buildServicesTab(
    BuildContext context,
    CartState state,
    List<CartItem> serviceItems,
  ) {
    if (serviceItems.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.spa_outlined,
                size: 44,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 10),
              const Text(
                'No services added for appointment',
                style: AppTextStyles.body,
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: 180,
                child: CustomButton(
                  label: 'Browse Services',
                  variant: CustomButtonVariant.soft,
                  size: CustomButtonSize.small,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.allServices),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final totalDuration = serviceItems.fold<int>(
      0,
      (sum, item) =>
          sum +
          (item.durationMinutes > 0 ? item.durationMinutes : 45) *
              item.quantity,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        for (final item in serviceItems) ...[
          _CartItemCard(item: item),
          const SizedBox(height: 10),
        ],
        Center(
          child: GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.allServices),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                '+ Add More Services',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        _AddressTile(
          title: 'Service Address',
          address: state.deliveryAddress,
          emptyText: 'No service address selected',
        ),
        const SizedBox(height: 10),
        _Tile(
          child: Column(
            children: [
              _Row('Selected Services', '${serviceItems.length}'),
              const SizedBox(height: 8),
              _Row('Estimated Duration', '$totalDuration mins'),
              const Divider(height: 24, color: AppColors.border),
              Row(
                children: [
                  const Text('Appointment Total', style: AppTextStyles.h2),
                  const Spacer(),
                  Text(
                    state.servicesTotal.rupees,
                    style: AppTextStyles.price.copyWith(fontSize: 16),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const YouMayAlsoLike(services: true),
      ],
    );
  }
}

class _AddressTile extends StatelessWidget {
  final String title;
  final String address;
  final String emptyText;

  const _AddressTile({
    required this.title,
    required this.address,
    required this.emptyText,
  });

  @override
  Widget build(BuildContext context) {
    return _Tile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title, style: AppTextStyles.h3),
              const Spacer(),
              GestureDetector(
                onTap: () async {
                  await Navigator.pushNamed(context, AppRoutes.addresses);
                  if (context.mounted) {
                    context.read<CartCubit>().loadAddress();
                  }
                },
                child: Text(
                  'Change',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            address.isNotEmpty ? address : emptyText,
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final Widget child;

  const _Tile({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _Row(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(label, style: AppTextStyles.caption),
      const Spacer(),
      Text(
        value,
        style: AppTextStyles.bodyStrong.copyWith(
          color: valueColor,
          fontSize: 12,
        ),
      ),
    ],
  );
}

class _CartItemCard extends StatelessWidget {
  final CartItem item;

  const _CartItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartCubit>();
    return _Tile(
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.all(4),
            child: AppImage(
              item.product.image,
              fit: BoxFit.contain,
              placeholderIcon: item.isService
                  ? Icons.spa_outlined
                  : Icons.shopping_bag_outlined,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.h3.copyWith(fontSize: 12),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => cart.remove(item),
                      child: const Icon(
                        Icons.delete_outline,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                Text(
                  item.isService
                      ? 'Service · ${item.size}'
                      : 'Size: ${item.size}',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    QuantityStepper(
                      quantity: item.quantity,
                      onChanged: (q) => cart.setQuantity(item, q),
                    ),
                    const Spacer(),
                    Text(item.lineTotal.rupees, style: AppTextStyles.price),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartCouponSection extends StatefulWidget {
  final CartState state;

  const _CartCouponSection({required this.state});

  @override
  State<_CartCouponSection> createState() => _CartCouponSectionState();
}

class _CartCouponSectionState extends State<_CartCouponSection> {
  late final TextEditingController _coupon = TextEditingController(
    text: widget.state.couponCode ?? '',
  );

  @override
  void dispose() {
    _coupon.dispose();
    super.dispose();
  }

  Future<void> _showAvailableCoupons(BuildContext context) async {
    final cart = context.read<CartCubit>();
    final offers = await const OffersRepositoryImpl().getOffers();
    if (!context.mounted) return;
    if (offers.coupons.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active coupons available right now.')),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Available Coupons', style: AppTextStyles.h2),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: offers.coupons.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final c = offers.coupons[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(c.code, style: AppTextStyles.bodyStrong),
                      subtitle: Text(
                        '${c.title}\n${c.condition}',
                        style: AppTextStyles.caption,
                      ),
                      isThreeLine: true,
                      trailing: TextButton(
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _coupon.text = c.code;
                          cart.applyCoupon(c.code);
                        },
                        child: const Text('Apply'),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    if (state.discount > 0 && (state.couponCode?.isNotEmpty ?? false)) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.success, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${state.couponCode} Applied',
                    style: AppTextStyles.bodyStrong.copyWith(
                      color: AppColors.success,
                      fontSize: 13,
                    ),
                  ),
                  if (state.couponResult?.title != null &&
                      state.couponResult!.title!.isNotEmpty)
                    Text(
                      state.couponResult!.title!,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () {
                _coupon.clear();
                context.read<CartCubit>().removeCoupon();
              },
              child: Text(
                'Remove',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return _Tile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _coupon,
                  textCapitalization: TextCapitalization.characters,
                  style: AppTextStyles.bodyStrong,
                  decoration: InputDecoration(
                    hintText: 'Enter coupon code (e.g. FIRST ORDER)...',
                    hintStyle: AppTextStyles.caption,
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.surfaceMuted,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 76,
                child: CustomButton(
                  label: 'Apply',
                  size: CustomButtonSize.medium,
                  isLoading: state.applyingCoupon,
                  onPressed: () =>
                      context.read<CartCubit>().applyCoupon(_coupon.text),
                ),
              ),
            ],
          ),
          if (state.couponMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                state.couponMessage!,
                style: AppTextStyles.caption.copyWith(
                  color: state.couponError
                      ? AppColors.danger
                      : AppColors.success,
                ),
              ),
            ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _showAvailableCoupons(context),
            child: Text(
              'View Available Coupons',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.gold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
