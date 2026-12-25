import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../cart/presentation/bloc/cart_cubit.dart';
import '../../../cart/presentation/widgets/cart_icon_button.dart';
import '../../data/repositories/services_repository_impl.dart';
import '../../domain/entities/service_item.dart';
import '../../domain/repositories/services_repository.dart';
import '../../domain/usecases/services_usecases.dart';
import '../bloc/services_cubit.dart';
import '../widgets/service_list_card.dart';

class ServicesPage extends StatelessWidget {
  final String categoryId;
  final String title;
  final ServicesRepository? repository;
  final bool pickMode;
  final Set<int> excludedIds;
  final Set<String> excludedNames;

  const ServicesPage({
    super.key,
    required this.categoryId,
    required this.title,
    this.repository,
    this.pickMode = false,
    this.excludedIds = const {},
    this.excludedNames = const {},
  });

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? ServicesRepositoryImpl.shared;
    return BlocProvider(
      create: (_) => ServicesCubit(
        GetServiceFilters(repo),
        GetServices(repo),
        categoryId,
      )..load(),
      child: _ServicesView(
        title: title,
        pickMode: pickMode,
        excludedIds: excludedIds,
        excludedNames: excludedNames,
      ),
    );
  }
}

class _ServicesView extends StatefulWidget {
  final String title;
  final bool pickMode;
  final Set<int> excludedIds;
  final Set<String> excludedNames;

  const _ServicesView({
    required this.title,
    this.pickMode = false,
    this.excludedIds = const {},
    this.excludedNames = const {},
  });

  @override
  State<_ServicesView> createState() => _ServicesViewState();
}

class _ServicesViewState extends State<_ServicesView> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      context.read<ServicesCubit>().loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _open(BuildContext context, ServiceItem s) =>
      widget.pickMode
          ? Navigator.pop(context, s)
          : Navigator.pushNamed(context, AppRoutes.serviceDetail, arguments: s);

  @override
  Widget build(BuildContext context) {
    final cartCubit = widget.pickMode ? null : CartCubit.maybeOf(context);
    return Scaffold(
      appBar: AppTopBar(
        title: widget.title,
        actions: cartCubit != null ? const [CartIconButton(initialTab: servicesTab)] : null,
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<ServicesCubit, ServicesState>(
        builder: (context, state) {
          if (state.loading) return const AppLoader();
          final cubit = context.read<ServicesCubit>();
          final services = widget.pickMode
              ? state.visible
                    .where(
                      (s) =>
                          !widget.excludedIds.contains(int.tryParse(s.id)) &&
                          !widget.excludedNames.contains(s.name.trim().toLowerCase()),
                    )
                    .toList()
              : state.visible;
          return Column(
            children: [
              if (state.filters.length > 1)
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    scrollDirection: Axis.horizontal,
                    itemCount: state.filters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final selected = i == state.filterIndex;
                      return GestureDetector(
                        onTap: () => cubit.selectFilter(i),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.navy : AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? AppColors.navy
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            state.filters[i],
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textBody,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.gold,
                  onRefresh: () => cubit.load(),
                  child: services.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 160),
                            Center(
                              child: Text(
                                'Data not found',
                                style: AppTextStyles.caption,
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount:
                              services.length + (state.loadingMore ? 1 : 0),
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) {
                            if (i >= services.length) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Center(
                                  child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.gold,
                                    ),
                                  ),
                                ),
                              );
                            }
                            final service = services[i];
                            if (cartCubit == null) {
                              return ServiceListCard(
                                service: service,
                                onTap: () => _open(context, service),
                              );
                            }
                            return BlocBuilder<CartCubit, CartState>(
                              bloc: cartCubit,
                              builder: (context, cartState) {
                                final line =
                                    cartState.serviceItemFor(service.id);
                                return ServiceListCard(
                                  service: service,
                                  onTap: () => _open(context, service),
                                  onAdd: () => cartCubit.addService(service),
                                  cartQuantity: line?.quantity ?? 0,
                                  onQuantityChanged: line == null
                                      ? null
                                      : (q) => cartCubit.setQuantity(line, q),
                                );
                              },
                            );
                          },
                        ),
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
