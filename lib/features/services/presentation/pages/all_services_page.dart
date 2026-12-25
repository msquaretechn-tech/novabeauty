import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../data/repositories/services_repository_impl.dart';
import '../../domain/entities/service_category_info.dart';
import '../../domain/entities/service_item.dart';
import 'services_page.dart';
import '../../domain/repositories/services_repository.dart';
import '../../domain/usecases/services_usecases.dart';

class _CategoriesCubit extends Cubit<List<ServiceCategoryInfo>?> {
  final GetServiceCategories _get;

  _CategoriesCubit(this._get) : super(null);

  Future<void> load() async {
    emit(null);
    emit(await _get());
  }
}

class AllServicesPage extends StatelessWidget {
  final ServicesRepository? repository;

  /// When true, tapping a service pops this page with the chosen ServiceItem
  /// (used to add a service to an existing appointment).
  final bool pickMode;
  final Set<int> excludedIds;
  final Set<String> excludedNames;

  const AllServicesPage({
    super.key,
    this.repository,
    this.pickMode = false,
    this.excludedIds = const {},
    this.excludedNames = const {},
  });

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? ServicesRepositoryImpl.shared;
    return BlocProvider(
      create: (_) => _CategoriesCubit(GetServiceCategories(repo))..load(),
      child: Scaffold(
        appBar: const AppTopBar(title: 'All Services'),
        body: SafeArea(
          top: false,
          child: BlocBuilder<_CategoriesCubit, List<ServiceCategoryInfo>?>(
          builder: (context, categories) {
            if (categories == null) return const AppLoader();
            if (categories.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.spa_outlined,
                        size: 40,
                        color: AppColors.gold,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Data not found',
                        style: AppTextStyles.bodyStrong,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => context.read<_CategoriesCubit>().load(),
                        icon: const Icon(Icons.refresh, color: AppColors.gold),
                        label: Text(
                          'Retry',
                          style: AppTextStyles.bodyStrong.copyWith(
                            color: AppColors.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                const Text(
                  'Crafted with Pure Ingredients',
                  style: AppTextStyles.h2,
                ),
                const SizedBox(height: 4),
                Text(
                  'Transform your personal space into a premium sanctuary with verified luxury beauticians.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textBody,
                  ),
                ),
                const SizedBox(height: 16),
                for (final c in categories) ...[
                  _CategoryTile(
                    category: c,
                    onTap: pickMode
                        ? () async {
                            final nav = Navigator.of(context);
                            final picked = await nav.push<ServiceItem>(
                              MaterialPageRoute(
                                builder: (_) => ServicesPage(
                                  categoryId: c.id,
                                  title: c.listTitle,
                                  pickMode: true,
                                  excludedIds: excludedIds,
                                  excludedNames: excludedNames,
                                ),
                              ),
                            );
                            if (picked != null) nav.pop(picked);
                          }
                        : () => Navigator.pushNamed(
                            context,
                            AppRoutes.services,
                            arguments: ServicesArgs(
                              categoryId: c.id,
                              title: c.listTitle,
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final ServiceCategoryInfo category;
  final VoidCallback onTap;

  const _CategoryTile({required this.category, required this.onTap});

  IconData _fallbackIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('facial') || lower.contains('clean')) {
      return Icons.face_retouching_natural_outlined;
    }
    if (lower.contains('wax')) return Icons.spa_outlined;
    if (lower.contains('thread')) return Icons.auto_fix_high_outlined;
    if (lower.contains('mani') ||
        lower.contains('pedi') ||
        lower.contains('nail')) {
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
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surface,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ClipOval(
                child: hasImage
                    ? ColoredBox(
                        color: AppColors.surface,
                        child: AppImage(
                          category.image,
                          width: 56,
                          height: 56,
                          fit: BoxFit.contain,
                        ),
                      )
                    : Container(
                        color: AppColors.goldTint,
                        alignment: Alignment.center,
                        child: Icon(
                          _fallbackIcon(category.name),
                          color: AppColors.navy,
                          size: 24,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(category.name, style: AppTextStyles.h2),
                  const SizedBox(height: 2),
                  Text(
                    category.subtitle,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textBody,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.chevron_right,
                size: 18,
                color: AppColors.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
