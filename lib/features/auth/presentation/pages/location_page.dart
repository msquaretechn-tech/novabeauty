import 'package:flutter/material.dart';

import '../../../../core/location/current_location_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../home/data/repositories/home_repository_impl.dart';
import '../../../home/domain/repositories/home_repository.dart';

class LocationPage extends StatefulWidget {
  final HomeRepository? homeRepository;

  const LocationPage({super.key, this.homeRepository});

  @override
  State<LocationPage> createState() => _LocationPageState();
}

class _LocationPageState extends State<LocationPage> {
  bool _requesting = false;

  void _continue(BuildContext context) {
    final target = AuthSession.isAuthenticated
        ? AppRoutes.shell
        : AppRoutes.login;
    Navigator.pushNamedAndRemoveUntil(context, target, (_) => false);
  }

  Future<void> _allowLocationAccess() async {
    if (_requesting) return;
    setState(() => _requesting = true);
    CurrentLocationService.useSavedAddressOverride = false;
    final gps = await CurrentLocationService.fetchCurrentLocation(
      forceRefresh: true,
    );
    if (gps != null && gps.city.isNotEmpty) {
      await CurrentLocationService.setManualSelection(
        city: gps.city,
        shortTitle: gps.shortTitle,
        fullAddress: gps.fullAddress,
        latitude: gps.latitude,
        longitude: gps.longitude,
      );
      final current = AuthSession.currentUser ?? {};
      final updated = Map<String, dynamic>.from(current)..['city'] = gps.city;
      await AuthSession.updateUser(updated);
    }
    if (!mounted) return;
    setState(() => _requesting = false);
    _continue(context);
  }

  void _showCityPicker(BuildContext context) async {
    final repo = widget.homeRepository ?? const HomeRepositoryImpl();
    final cities = await repo.getCities();
    if (!context.mounted) return;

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
              const Text('Select Operational City', style: AppTextStyles.h2),
              const SizedBox(height: 6),
              const Text(
                'Nova Beauty is currently live in the following cities:',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: cities.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final city = cities[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.location_city, color: AppColors.gold),
                      title: Text(city.name, style: AppTextStyles.bodyStrong),
                      subtitle: Text(city.state, style: AppTextStyles.caption),
                      trailing: const Icon(Icons.chevron_right, size: 18),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        await CurrentLocationService.setManualSelection(
                          city: city.name,
                        );
                        final current = AuthSession.currentUser ?? {};
                        final updated = Map<String, dynamic>.from(current);
                        updated['city'] = city.name;
                        await AuthSession.updateUser(updated);
                        if (context.mounted) {
                          _continue(context);
                        }
                      },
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
    Widget ring(double size, double alpha) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.gold.withValues(alpha: alpha),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Stack(
                alignment: Alignment.center,
                children: [
                  ring(150, 0.08),
                  ring(100, 0.12),
                  const Icon(
                    Icons.location_on_outlined,
                    size: 30,
                    color: AppColors.gold,
                  ),
                ],
              ),
              const SizedBox(height: 28),
              const Text('Enable Location', style: AppTextStyles.h1),
              const SizedBox(height: 10),
              const Text(
                'Nova Beauty brings luxury salon treatments to your doorstep. We require location access to find certified beauticians near you and route them accurately to your address.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body,
              ),
              const Spacer(flex: 3),
              CustomButton(
                label: 'Allow Location Access',
                isLoading: _requesting,
                onPressed: _allowLocationAccess,
              ),
              const SizedBox(height: 12),
              CustomButton(
                label: 'Select Operational City',
                variant: CustomButtonVariant.outline,
                onPressed: () => _showCityPicker(context),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
