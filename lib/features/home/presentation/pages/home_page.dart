import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/location/current_location_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/location_map_preview.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../cart/presentation/bloc/cart_cubit.dart';
import '../../../notifications/presentation/bloc/notifications_cubit.dart';
import '../../../search/domain/entities/search_result.dart';
import '../../../services/data/repositories/services_repository_impl.dart';
import '../../../services/domain/entities/service_item.dart';
import '../../../services/domain/usecases/services_usecases.dart';
import '../../data/repositories/home_repository_impl.dart';
import '../../domain/entities/city_item.dart';
import '../../domain/entities/home_content.dart';
import '../../domain/repositories/home_repository.dart';
import '../../domain/usecases/get_home_content.dart';
import '../bloc/home_cubit.dart';
import '../widgets/featured_service_section.dart';
import '../widgets/home_promo_banners.dart';
import '../widgets/home_shimmer.dart';
import '../widgets/nearby_service_card.dart';

class HomePage extends StatefulWidget {
  final HomeRepository? homeRepository;

  const HomePage({super.key, this.homeRepository});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _openSearch(BuildContext context, SearchFilter? filter) {
    Navigator.pushNamed(context, AppRoutes.search, arguments: filter);
  }

  ServiceItem _serviceFromFeaturedItem(
    FeaturedServiceItem item, {
    String categoryName = '',
  }) {
    return ServiceItem(
      id: item.id,
      categoryId: categoryName,
      filter: '',
      name: item.title,
      image: item.image,
      heroImage: item.image,
      rating: 4.8,
      reviewCount: 42,
      durationMinutes: item.durationMinutes,
      kit: 'Standard Studio Kit',
      description: item.title,
      details: item.title,
      included: const [],
      ingredients: const [],
      price: item.price,
      beauticianName: 'Certified Specialist',
      beauticianRole: 'Beauty Expert',
    );
  }

  Future<void> _addFeaturedItemToCart(
    BuildContext context,
    FeaturedServiceItem item, {
    String categoryName = '',
  }) async {
    final cart = CartCubit.maybeOf(context);
    if (cart == null) {
      _openFeaturedItem(context, item);
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);
    await cart.addService(
      _serviceFromFeaturedItem(item, categoryName: categoryName),
    );
    if (!mounted) return;
    final error = cart.state.errorMessage;
    final hasError = error != null && error.isNotEmpty;
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: hasError ? const Color(0xFFB3261E) : AppColors.navy,
        elevation: 6,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 2),
        content: Row(
          children: [
            Icon(
              hasError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_rounded,
              color: hasError ? Colors.white : AppColors.gold,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                hasError ? error : 'Added to cart',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (!hasError) ...[
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () {
                  messenger.hideCurrentSnackBar();
                  navigator.pushNamed(AppRoutes.cart);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'VIEW CART',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openFeaturedItem(
    BuildContext context,
    FeaturedServiceItem item,
  ) async {
    final navigator = Navigator.of(context);
    ServiceItem? detail;
    try {
      detail = await const GetServiceById(ServicesRepositoryImpl())(item.id);
    } catch (_) {}

    final resolved = detail ?? _serviceFromFeaturedItem(item);
    navigator.pushNamed(AppRoutes.serviceDetail, arguments: resolved);
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.homeRepository ?? const HomeRepositoryImpl();
    final topPadding = MediaQuery.paddingOf(context).top;

    return BlocProvider(
      create: (_) => HomeCubit(GetHomeContent(repo))..load(),
      child: Scaffold(
        body: BlocBuilder<HomeCubit, HomeContent?>(
          builder: (context, content) {
            if (content == null) {
              return const HomeShimmer();
            }
            final categories = content.categories;
            return RefreshIndicator(
              color: AppColors.gold,
              onRefresh: () => context.read<HomeCubit>().load(
                city: content.location.isNotEmpty ? content.location : null,
              ),
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _StickyHomeHeaderDelegate(
                      topPadding: topPadding,
                      content: content,
                      scrollController: _scrollController,
                      onSearchTap: () => _openSearch(context, null),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.navy,
                            AppColors.navyGlow,
                          ],
                        ),
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(24),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: _PromotionalBannerSection(content: content),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 84),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        SectionHeader(
                          title: 'Category',
                          actionLabel: 'See All',
                          onAction: () => Navigator.pushNamed(
                            context,
                            AppRoutes.allServices,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (categories.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Center(
                              child: Text(
                                'Data not found',
                                style: AppTextStyles.caption,
                              ),
                            ),
                          )
                        else
                          SizedBox(
                            height: 108,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              clipBehavior: Clip.none,
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              itemCount: categories.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 14),
                              itemBuilder: (_, i) {
                                final category = categories[i];
                                return _CategoryItem(
                                  category: category,
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.services,
                                    arguments: ServicesArgs(
                                      categoryId: category.name.isNotEmpty
                                          ? category.name
                                          : category.id,
                                      title: category.id == 'facial' ||
                                              category.displayName == 'Facial'
                                          ? 'Facial Treatment'
                                          : category.displayName,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        for (final section in content.featuredSections) ...[
                          const SizedBox(height: 20),
                          FeaturedServiceSectionWidget(
                            section: section,
                            onSeeAll: () {
                              if (section.title.isNotEmpty) {
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.services,
                                  arguments: ServicesArgs(
                                    categoryId: section.title,
                                    title: section.displayTitle,
                                  ),
                                );
                              } else {
                                _openSearch(context, SearchFilter.services);
                              }
                            },
                            onTapItem: (item) => _openFeaturedItem(
                              context,
                              item,
                            ),
                            onAddItem: (item) => _addFeaturedItemToCart(
                              context,
                              item,
                              categoryName: section.title,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        SectionHeader(
                          title: 'Nearby Services',
                          actionLabel: 'See All',
                          onAction: () =>
                              _openSearch(context, SearchFilter.services),
                        ),
                        const SizedBox(height: 12),
                        if (content.nearby.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Center(
                              child: Text(
                                'No services available in this city right now.',
                                style: AppTextStyles.caption,
                              ),
                            ),
                          )
                        else
                          for (var i = 0; i < content.nearby.length; i++) ...[
                            if (i > 0) const SizedBox(height: 12),
                            NearbyServiceCard(
                              service: content.nearby[i],
                              onTap: () async {
                                final navigator = Navigator.of(context);
                                final detail = await const GetServiceById(
                                  ServicesRepositoryImpl(),
                                )(content.nearby[i].id);
                                if (detail != null) {
                                  navigator.pushNamed(
                                    AppRoutes.serviceDetail,
                                    arguments: detail,
                                  );
                                }
                              },
                            ),
                          ],
                        const SizedBox(height: 20),
                        HomeMiddlePromoBanner(banners: content.middleBanners),
                        const SizedBox(height: 20),
                        HomeBottomPromoBanner(
                          banners: content.bottomBanners,
                          onBookNow: () => Navigator.pushNamed(
                            context,
                            AppRoutes.allServices,
                          ),
                        ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StickyHomeHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double topPadding;
  final HomeContent content;
  final ScrollController scrollController;
  final VoidCallback onSearchTap;

  const _StickyHomeHeaderDelegate({
    required this.topPadding,
    required this.content,
    required this.scrollController,
    required this.onSearchTap,
  });

  double get _height => topPadding + 132;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return AnimatedBuilder(
      animation: scrollController,
      builder: (context, _) {
        final offset =
            scrollController.hasClients ? scrollController.offset : 0.0;
        final t = (offset / 120).clamp(0.0, 1.0);
        final topBg = Color.lerp(AppColors.navyDeep, AppColors.surface, t)!;
        final bottomBg = Color.lerp(AppColors.navy, AppColors.surface, t)!;
        final useLightStatusBarIcons = t < 0.5;
        final overlayStyle = SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness:
              useLightStatusBarIcons ? Brightness.light : Brightness.dark,
          statusBarBrightness:
              useLightStatusBarIcons ? Brightness.dark : Brightness.light,
        );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [topBg, bottomBg],
            ),
            border: Border(
              bottom: BorderSide(
                color: AppColors.border.withValues(alpha: t),
              ),
            ),
            boxShadow: [
              if (t > 0.05)
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.06 * t),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
            ],
          ),
          padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 12),
          child: Column(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _Header(content: content, scrollProgress: t),
                ),
              ),
              const SizedBox(height: 10),
              _SearchBar(onTap: onSearchTap, scrollProgress: t),
            ],
          ),
          ),
        );
      },
    );
  }

  @override
  bool shouldRebuild(covariant _StickyHomeHeaderDelegate oldDelegate) =>
      oldDelegate.topPadding != topPadding ||
      oldDelegate.content != content ||
      oldDelegate.scrollController != scrollController;
}

class _Header extends StatelessWidget {
  final HomeContent content;
  final double scrollProgress;

  const _Header({required this.content, required this.scrollProgress});

  Future<void> _pickAddress(BuildContext context) async {
    final homeCubit = context.read<HomeCubit>();

    var searchQuery = '';
    var loadingCities = true;
    var detectingGps = false;
    var cities = <CityItem>[];
    var startedLoad = false;
    var cachedLocation = CurrentLocationService.cached;

    Future<void> fetchCities(StateSetter setSheetState) async {
      setSheetState(() => loadingCities = true);
      final fetched = List<CityItem>.from(
        await const HomeRepositoryImpl().getCities(),
      )..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      setSheetState(() {
        cities = fetched;
        loadingCities = false;
      });
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          if (!startedLoad) {
            startedLoad = true;
            Future.microtask(() => fetchCities(setSheetState));
          }

          final query = searchQuery.trim().toLowerCase();
          final filteredCities = query.isEmpty
              ? cities
              : cities
                    .where((c) => c.name.toLowerCase().contains(query))
                    .toList();

          return SafeArea(
            child: DraggableScrollableSheet(
              initialChildSize: 0.78,
              minChildSize: 0.5,
              maxChildSize: 0.92,
              expand: false,
              builder: (_, scrollController) => Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(top: 10, bottom: 8),
                        width: 36,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 16, 12),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Choose your city',
                              style: AppTextStyles.h2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => Navigator.pop(sheetCtx),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 18,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.border),
                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                        children: [
                          TextField(
                            onChanged: (value) =>
                                setSheetState(() => searchQuery = value),
                            decoration: InputDecoration(
                              hintText: 'Search city...',
                              hintStyle: AppTextStyles.body.copyWith(
                                color: AppColors.textMuted,
                              ),
                              prefixIcon: const Icon(
                                Icons.search,
                                color: AppColors.gold,
                                size: 20,
                              ),
                              filled: true,
                              fillColor: AppColors.surface,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: AppColors.gold.withValues(alpha: 0.5),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.gold,
                                  width: 1.4,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: detectingGps
                                ? null
                                : () async {
                                    setSheetState(() => detectingGps = true);
                                    await CurrentLocationService
                                        .clearManualOverride();
                                    final gps =
                                        await CurrentLocationService.fetchCurrentLocation(
                                          forceRefresh: true,
                                        );
                                    if (!sheetCtx.mounted) return;
                                    setSheetState(() {
                                      detectingGps = false;
                                      if (gps != null) cachedLocation = gps;
                                    });
                                    if (gps == null) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Could not detect current location. Please allow GPS access.',
                                            ),
                                          ),
                                        );
                                      }
                                      return;
                                    }
                                    if (gps.city.isNotEmpty) {
                                      final current =
                                          AuthSession.currentUser ?? {};
                                      final updated =
                                          Map<String, dynamic>.from(current)
                                            ..['city'] = gps.city;
                                      await AuthSession.updateUser(updated);
                                    }
                                    if (context.mounted) {
                                      await homeCubit.load(
                                        city: gps.city.isNotEmpty
                                            ? gps.city
                                            : null,
                                      );
                                    }
                                  },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.gold.withValues(alpha: 0.5),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.my_location_rounded,
                                    size: 20,
                                    color: AppColors.gold,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Use current location',
                                          style: AppTextStyles.bodyStrong
                                              .copyWith(fontSize: 13.5),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          detectingGps
                                              ? 'Detecting via GPS...'
                                              : (cachedLocation?.fullAddress ??
                                                    'Detecting via GPS'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyles.caption.copyWith(
                                            fontSize: 11.5,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (detectingGps)
                                    const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.gold,
                                      ),
                                    )
                                  else
                                    const Icon(
                                      Icons.chevron_right,
                                      size: 18,
                                      color: AppColors.navy,
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (cachedLocation != null &&
                              (cachedLocation!.latitude != 0 ||
                                  cachedLocation!.longitude != 0)) ...[
                            const SizedBox(height: 12),
                            LocationMapPreview(
                              latitude: cachedLocation!.latitude,
                              longitude: cachedLocation!.longitude,
                              onPositionChanged: (lat, lng) async {
                                setSheetState(() {
                                  detectingGps = true;
                                  cachedLocation = CurrentLocationInfo(
                                    shortTitle: 'Updating location...',
                                    fullAddress: 'Updating address...',
                                    city: cachedLocation?.city ?? '',
                                    latitude: lat,
                                    longitude: lng,
                                  );
                                });
                                final resolved =
                                    await CurrentLocationService.resolveCoordinates(
                                      lat,
                                      lng,
                                    );
                                await CurrentLocationService.setManualSelection(
                                  city: resolved.city,
                                  shortTitle: resolved.shortTitle,
                                  fullAddress: resolved.fullAddress,
                                  latitude: resolved.latitude,
                                  longitude: resolved.longitude,
                                );
                                if (!sheetCtx.mounted) return;
                                setSheetState(() {
                                  detectingGps = false;
                                  cachedLocation = resolved;
                                });
                                if (resolved.city.isNotEmpty) {
                                  final current =
                                      AuthSession.currentUser ?? {};
                                  final updated =
                                      Map<String, dynamic>.from(current)
                                        ..['city'] = resolved.city;
                                  await AuthSession.updateUser(updated);
                                }
                                if (context.mounted) {
                                  await homeCubit.load(
                                    city: resolved.city.isNotEmpty
                                        ? resolved.city
                                        : null,
                                  );
                                }
                              },
                            ),
                          ],
                          const SizedBox(height: 18),
                          Text(
                            'AVAILABLE CITIES',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.gold,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (loadingCities)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 28),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.gold,
                                ),
                              ),
                            )
                          else if (filteredCities.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Column(
                                children: [
                                  Text(
                                    cities.isEmpty
                                        ? 'No operational cities available right now.'
                                        : 'No matching city found.',
                                    style: AppTextStyles.body.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  if (cities.isEmpty) ...[
                                    const SizedBox(height: 10),
                                    TextButton.icon(
                                      onPressed: () =>
                                          fetchCities(setSheetState),
                                      icon: const Icon(
                                        Icons.refresh,
                                        color: AppColors.gold,
                                      ),
                                      label: Text(
                                        'Retry',
                                        style: AppTextStyles.bodyStrong.copyWith(
                                          color: AppColors.gold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            )
                          else
                            ...filteredCities.map(
                              (city) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () async {
                                    Navigator.pop(sheetCtx);
                                    final cityName = city.name.trim();
                                    if (cityName.isNotEmpty) {
                                      final current =
                                          AuthSession.currentUser ?? {};
                                      final updated =
                                          Map<String, dynamic>.from(current)
                                            ..['city'] = cityName;
                                      await AuthSession.updateUser(updated);
                                      final selected =
                                          await CurrentLocationService.selectCity(
                                            cityName,
                                          );
                                      await CurrentLocationService
                                          .setManualSelection(
                                            city: cityName,
                                            shortTitle: cityName,
                                            fullAddress: cityName,
                                            latitude: selected?.latitude,
                                            longitude: selected?.longitude,
                                          );
                                    } else {
                                      CurrentLocationService
                                              .useSavedAddressOverride =
                                          true;
                                    }
                                    await homeCubit.load(
                                      city: cityName.isNotEmpty
                                          ? cityName
                                          : null,
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: AppColors.goldTint,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.location_on,
                                            color: AppColors.gold,
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      city.name,
                                                      style: AppTextStyles
                                                          .bodyStrong
                                                          .copyWith(
                                                            fontSize: 14,
                                                          ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          AppColors.successTint,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            20,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      'Live',
                                                      style: AppTextStyles
                                                          .caption
                                                          .copyWith(
                                                            color: AppColors
                                                                .success,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            fontSize: 10.5,
                                                          ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Services available — tap to continue',
                                                style: AppTextStyles.caption
                                                    .copyWith(
                                                      color:
                                                          AppColors.textMuted,
                                                      fontSize: 11.5,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullAddress = content.fullAddress?.trim() ?? '';
    final locationTitle = content.locationTitle?.trim() ?? '';
    final primaryLocation = locationTitle.isNotEmpty
        ? locationTitle
        : (fullAddress.isNotEmpty
              ? fullAddress
              : (content.location.isNotEmpty
                    ? content.location
                    : 'Select Address'));
    final sessionName =
        (AuthSession.currentUser?['name'] as String?)?.trim() ?? '';
    final contentName = content.userName.trim();
    final rawName = (contentName.isNotEmpty && contentName != 'Guest')
        ? contentName
        : (sessionName.isNotEmpty ? sessionName : contentName);
    final firstName = rawName.isEmpty
        ? 'Guest'
        : rawName.split(RegExp(r'\s+')).first;
    final greeting = 'Hello, $firstName';

    final t = scrollProgress;
    final primaryColor = Color.lerp(Colors.white, AppColors.navy, t)!;
    final secondaryColor = Color.lerp(
      Colors.white.withValues(alpha: 0.72),
      AppColors.textMuted,
      t,
    )!;
    final pinColor = Color.lerp(AppColors.gold, AppColors.navy, t)!;
    final bellBg = Color.lerp(
      Colors.white.withValues(alpha: 0.1),
      AppColors.surfaceMuted,
      t,
    )!;
    final bellBorder = Color.lerp(
      Colors.white.withValues(alpha: 0.18),
      AppColors.border,
      t,
    )!;
    final bellIcon = Color.lerp(Colors.white, AppColors.navy, t)!;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: InkWell(
            onTap: () => _pickAddress(context),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        content.isCurrentLocation
                            ? Icons.my_location_rounded
                            : Icons.location_on_outlined,
                        size: 14,
                        color: pinColor,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          primaryLocation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            color: secondaryColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.keyboard_arrow_down,
                        size: 16,
                        color: secondaryColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    greeting,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyStrong.copyWith(
                      color: primaryColor,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        BlocBuilder<NotificationsCubit, NotificationsState>(
          buildWhen: (a, b) => a.unreadCount != b.unreadCount,
          builder: (context, notifState) {
            final unread = notifState.unreadCount;
            return InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.pushNamed(context, AppRoutes.notifications),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: bellBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: bellBorder),
                    ),
                    child: Icon(
                      Icons.notifications_outlined,
                      size: 18,
                      color: bellIcon,
                    ),
                  ),
                  if (unread > 0)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.gold,
                          borderRadius: BorderRadius.all(Radius.circular(9)),
                        ),
                        child: Text(
                          unread > 99 ? '99+' : '$unread',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.navyDeep,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(width: 8),
        BlocBuilder<CartCubit, CartState>(
          buildWhen: (a, b) => a.totalQuantity != b.totalQuantity,
          builder: (context, cartState) {
            final count = cartState.totalQuantity;
            return InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.pushNamed(context, AppRoutes.cart),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: bellBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: bellBorder),
                    ),
                    child: Icon(
                      Icons.shopping_bag_outlined,
                      size: 18,
                      color: bellIcon,
                    ),
                  ),
                  if (count > 0)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.gold,
                          borderRadius: BorderRadius.all(Radius.circular(9)),
                        ),
                        child: Text(
                          count > 99 ? '99+' : '$count',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.navy,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  final VoidCallback onTap;
  final double scrollProgress;

  const _SearchBar({required this.onTap, required this.scrollProgress});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Color.lerp(Colors.transparent, AppColors.border, scrollProgress)!,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: 0.12 - (0.09 * scrollProgress),
              ),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.search, size: 19, color: AppColors.navy),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Search for facial, waxing, mehendi...',
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryItem extends StatelessWidget {
  final ServiceCategory category;
  final VoidCallback onTap;

  const _CategoryItem({required this.category, required this.onTap});

  IconData _fallbackIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('facial') || lower.contains('clean')) {
      return Icons.face_retouching_natural_outlined;
    }
    if (lower.contains('wax')) return Icons.spa_outlined;
    if (lower.contains('mani') || lower.contains('pedi')) {
      return Icons.clean_hands_outlined;
    }
    if (lower.contains('hair')) return Icons.content_cut_outlined;
    if (lower.contains('makeup') || lower.contains('bridal')) {
      return Icons.auto_awesome_outlined;
    }
    return Icons.spa_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = category.image != null && category.image!.trim().isNotEmpty;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 78,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surface,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.12),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ClipOval(
                child: hasImage
                    ? ColoredBox(
                        color: AppColors.surface,
                        child: AppImage(
                          category.image,
                          width: 76,
                          height: 76,
                          fit: BoxFit.contain,
                        ),
                      )
                    : Container(
                        color: AppColors.goldTint,
                        alignment: Alignment.center,
                        child: Icon(
                          _fallbackIcon(category.displayName),
                          color: AppColors.navy,
                          size: 26,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              category.displayName,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.navy,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromotionalBannerSection extends StatelessWidget {
  final HomeContent content;

  const _PromotionalBannerSection({required this.content});

  @override
  Widget build(BuildContext context) {
    return HomeBannerCarousel(
      banners: content.banners,
      fallbackImage: content.bannerImage,
    );
  }
}
