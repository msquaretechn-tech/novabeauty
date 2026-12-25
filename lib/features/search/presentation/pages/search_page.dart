import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../cart/presentation/bloc/cart_cubit.dart';
import '../../../checkout/domain/entities/booking_draft.dart';
import '../../../offers/domain/entities/offers_content.dart';
import '../../../products/domain/entities/product.dart';
import '../../../services/domain/entities/service_item.dart';
import '../../data/repositories/search_repository_impl.dart';
import '../../domain/entities/search_result.dart';
import '../../domain/usecases/search_catalog.dart';
import '../bloc/search_cubit.dart';
import '../widgets/search_result_card.dart';

class SearchPage extends StatelessWidget {
  final SearchArgs args;

  const SearchPage({super.key, required this.args});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SearchCubit(
        const SearchCatalog(SearchRepositoryImpl()),
        query: args.query,
        filter: args.filter,
      )..load(),
      child: _SearchView(initialQuery: args.query),
    );
  }
}

class _SearchView extends StatefulWidget {
  final String initialQuery;

  const _SearchView({required this.initialQuery});

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  late final _controller = TextEditingController(text: widget.initialQuery);
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      context.read<SearchCubit>().loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _openService(ServiceItem s) =>
      Navigator.pushNamed(context, AppRoutes.serviceDetail, arguments: s);

  void _bookCombo(ComboDeal c) => Navigator.pushNamed(
    context,
    AppRoutes.reschedule,
    arguments: RescheduleArgs(
      title: 'Select Date & Time',
      draft: BookingDraft(
        serviceName: c.title,
        image: c.images.firstWhere((i) => i != null, orElse: () => null),
        durationMinutes: 120,
        price: c.price,
        beauticianName: 'Priya Sharma',
        beauticianRole: 'Royal Facial Expert',
        beauticianRating: 4.9,
        address: '',
      ),
    ),
  );

  void _onTap(SearchResult r) {
    switch (r.payload) {
      case final ServiceItem s:
        _openService(s);
      case final Product p:
        Navigator.pushNamed(context, AppRoutes.productDetails, arguments: p);
      case final ComboDeal c:
        _bookCombo(c);
    }
  }

  void _onAction(SearchResult r) {
    switch (r.payload) {
      case final ServiceItem s:
        _openService(s);
      case final Product p:
        context.read<CartCubit>().add(p);
        context.showMessage('${p.name} added to cart');
      case final ComboDeal c:
        _bookCombo(c);
    }
  }

  static const _chips = [
    (SearchFilter.all, 'All'),
    (SearchFilter.services, 'Services'),
    (SearchFilter.products, 'Products'),
    (SearchFilter.combos, 'Combos'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<SearchCubit, SearchState>(
          builder: (context, state) {
            final cubit = context.read<SearchCubit>();
            final results = state.visible;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 16, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(
                          Icons.chevron_left,
                          color: AppColors.navy,
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          autofocus: widget.initialQuery.isEmpty,
                          textInputAction: TextInputAction.search,
                          onChanged: cubit.setQuery,
                          onSubmitted: cubit.submitQuery,
                          style: AppTextStyles.bodyStrong.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search for facial, waxing, mehendi...',
                            hintStyle: AppTextStyles.caption,
                            prefixIcon: const Icon(
                              Icons.search,
                              size: 18,
                              color: AppColors.navy,
                            ),
                            suffixIcon: state.query.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.close, size: 16),
                                    onPressed: () {
                                      _controller.clear();
                                      cubit.setQuery('');
                                    },
                                  ),
                            isDense: true,
                            filled: true,
                            fillColor: AppColors.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: const BorderSide(
                                color: AppColors.border,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: const BorderSide(
                                color: AppColors.border,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: const BorderSide(
                                color: AppColors.gold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: _chips.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final (filter, label) = _chips[i];
                      final selected = state.filter == filter;
                      return GestureDetector(
                        onTap: () => cubit.setFilter(filter),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.navy
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? AppColors.navy
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            label,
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Text(
                    state.loading
                        ? 'Searching...'
                        : state.query.isEmpty
                        ? '${results.length} results'
                        : "${results.length} results found for '${state.query}'",
                    style: AppTextStyles.caption.copyWith(fontSize: 10),
                  ),
                ),
                Expanded(
                  child: state.loading
                      ? const Center(child: CircularProgressIndicator())
                      : ListView(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          children: [
                            for (final r in results) ...[
                              SearchResultCard(
                                result: r,
                                onTap: () => _onTap(r),
                                onAction: () => _onAction(r),
                              ),
                              const SizedBox(height: 10),
                            ],
                            if (state.loadingMore)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else
                              Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: Center(
                                  child: Text(
                                    results.isEmpty
                                        ? 'Data not found'
                                        : 'No more results',
                                    style: AppTextStyles.caption.copyWith(
                                      fontSize: 10,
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
