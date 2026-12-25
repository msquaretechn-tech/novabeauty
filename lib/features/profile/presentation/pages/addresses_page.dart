import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/location/current_location_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/full_address_summary.dart';
import '../../../../shared/widgets/keyboard_inset_padding.dart';
import '../../../../shared/widgets/location_map_preview.dart';
import '../../../home/data/repositories/home_repository_impl.dart';
import '../../../home/domain/entities/city_item.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/entities/address.dart';
import '../../domain/usecases/profile_usecases.dart';
import '../bloc/addresses_cubit.dart';

class AddressesPage extends StatelessWidget {
  const AddressesPage({super.key});

  Future<void> _showAddressFormSheet(
    BuildContext context, {
    Address? existing,
  }) async {
    final cubit = context.read<AddressesCubit>();
    final result = await showModalBottomSheet<_AddressFormResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => KeyboardInsetPadding(
        // Same widget instance on every keyboard frame, so the form is only
        // re-laid out, never rebuilt, while the keyboard animates.
        child: _AddressFormSheet(existing: existing),
      ),
    );
    if (result == null) return;

    try {
      if (existing != null) {
        await cubit.updateAddress(
          id: existing.id,
          fullAddress: result.fullAddress,
          city: result.city,
          landmark: result.landmark,
          label: result.label,
          lat: result.lat ?? existing.lat,
          lng: result.lng ?? existing.lng,
        );
        if (context.mounted) {
          context.showMessage('Address updated successfully');
        }
      } else {
        await cubit.addAddress(
          fullAddress: result.fullAddress,
          city: result.city,
          landmark: result.landmark,
          label: result.label,
          lat: result.lat,
          lng: result.lng,
        );
        if (context.mounted) {
          context.showMessage('Address added successfully');
        }
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        context.showMessage(e.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = ProfileRepositoryImpl.shared;
    return BlocProvider(
      create: (_) => AddressesCubit(
        GetAddresses(repository),
        SetDefaultAddress(repository),
        DeleteAddress(repository),
        AddAddress(repository),
        UpdateAddress(repository),
      )..load(),
      child: Scaffold(
        // The form lives in a bottom sheet; don't re-lay out this list on
        // every keyboard animation frame.
        resizeToAvoidBottomInset: false,
        appBar: const AppTopBar(title: 'Saved Addresses'),
        body: SafeArea(
          top: false,
          child: BlocBuilder<AddressesCubit, List<Address>?>(
            builder: (context, addresses) {
              if (addresses == null) return const AppLoader();
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _showAddressFormSheet(context),
                    child: Container(
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.goldTint,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        '+ Add New Address',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.gold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final a in addresses) ...[
                    _AddressCard(
                      address: a,
                      onEdit: () => _showAddressFormSheet(context, existing: a),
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

class _AddressFormResult {
  final String fullAddress;
  final String city;
  final String landmark;
  final String label;
  final double? lat;
  final double? lng;

  const _AddressFormResult({
    required this.fullAddress,
    required this.city,
    required this.landmark,
    required this.label,
    this.lat,
    this.lng,
  });
}

class _AddressFormSheet extends StatefulWidget {
  final Address? existing;

  const _AddressFormSheet({this.existing});

  @override
  State<_AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends State<_AddressFormSheet> {
  late final TextEditingController _addressCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _landmarkCtrl;
  late final Listenable _fields;
  late String _selectedLabel;
  List<CityItem> _cities = const [];
  bool _loadingCities = true;
  double? _lat;
  double? _lng;
  bool _resolvingMap = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final initialCity = (existing?.city?.trim().isNotEmpty == true)
        ? existing!.city!.trim()
        : ((CurrentLocationService.cached?.city.trim().isNotEmpty == true)
              ? CurrentLocationService.cached!.city.trim()
              : (AuthSession.currentUser?['city']?.toString().trim() ?? ''));
    _addressCtrl = TextEditingController(text: existing?.line ?? '');
    _cityCtrl = TextEditingController(text: initialCity);
    _landmarkCtrl = TextEditingController(text: existing?.landmark ?? '');
    _fields = Listenable.merge([_addressCtrl, _cityCtrl, _landmarkCtrl]);
    _lat = existing?.lat;
    _lng = existing?.lng;

    final lbl = existing?.label.toLowerCase() ?? '';
    _selectedLabel = lbl.contains('office')
        ? 'Office'
        : lbl.contains('other')
        ? 'Other'
        : 'Home';

    _initCitiesAndMap(initialCity);
  }

  Future<void> _initCitiesAndMap(String initialCity) async {
    final fetched = List<CityItem>.from(
      await const HomeRepositoryImpl().getCities(),
    )..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    if (!mounted) return;

    var resolvedCity = initialCity;
    if (fetched.isNotEmpty) {
      final matched = fetched
          .where((c) => c.name.toLowerCase() == resolvedCity.toLowerCase())
          .firstOrNull;
      resolvedCity = matched?.name ?? fetched.first.name;
      if (_cityCtrl.text.trim().toLowerCase() != resolvedCity.toLowerCase() ||
          _cityCtrl.text.trim().isEmpty) {
        _cityCtrl.text = resolvedCity;
      }
    }

    setState(() {
      _cities = fetched;
      _loadingCities = false;
    });

    if (_lat == null || _lng == null) {
      await _centerMapOnCity(resolvedCity);
    }
  }

  Future<void> _centerMapOnCity(String cityName) async {
    if (cityName.trim().isEmpty) {
      final gps = await CurrentLocationService.fetchCurrentLocation();
      if (!mounted || gps == null) return;
      setState(() {
        _lat = gps.latitude;
        _lng = gps.longitude;
      });
      return;
    }
    final previous = CurrentLocationService.cached;
    final info = await CurrentLocationService.selectCity(cityName);
    if (previous != null) {
      CurrentLocationService.cached = previous;
    }
    if (!mounted || info == null) return;
    setState(() {
      _lat = info.latitude;
      _lng = info.longitude;
    });
  }

  Future<void> _onMapTap(double lat, double lng) async {
    setState(() {
      _lat = lat;
      _lng = lng;
      _resolvingMap = true;
    });
    final previous = CurrentLocationService.cached;
    final resolved = await CurrentLocationService.resolveCoordinates(lat, lng);
    if (previous != null) {
      CurrentLocationService.cached = previous;
    }
    if (!mounted) return;
    setState(() {
      _resolvingMap = false;
      if (resolved.fullAddress.isNotEmpty) {
        _addressCtrl.text = resolved.fullAddress;
      }
      if (resolved.city.isNotEmpty && _cities.isNotEmpty) {
        final match = _cities
            .where((c) => c.name.toLowerCase() == resolved.city.toLowerCase())
            .firstOrNull;
        if (match != null) {
          _cityCtrl.text = match.name;
        }
      }
    });
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _landmarkCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final addr = _addressCtrl.text.trim();
    final city = _cityCtrl.text.trim();
    if (addr.isEmpty) {
      context.showMessage('Please enter address');
      return;
    }
    if (city.isEmpty) {
      context.showMessage('Please enter city');
      return;
    }
    Navigator.pop(
      context,
      _AddressFormResult(
        fullAddress: addr,
        city: city,
        landmark: _landmarkCtrl.text.trim(),
        label: _selectedLabel,
        lat: _lat,
        lng: _lng,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _isEditing ? 'Edit Address' : 'Add New Address',
              style: AppTextStyles.h2,
            ),
            const SizedBox(height: 4),
            Text(
              _isEditing
                  ? 'Update your delivery and salon visit location details.'
                  : 'Save an address for quick bookings and doorstep salon visits.',
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: 18),
            Text(
              'ADDRESS LABEL',
              style: AppTextStyles.label.copyWith(
                letterSpacing: 0.8,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: ['Home', 'Office', 'Other'].map((label) {
                final isSelected = _selectedLabel == label;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: isSelected,
                    selectedColor: AppColors.gold,
                    backgroundColor: AppColors.surface,
                    labelStyle: AppTextStyles.bodySmall.copyWith(
                      color: isSelected ? Colors.white : AppColors.navy,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                    side: BorderSide(
                      color: isSelected ? AppColors.gold : AppColors.border,
                    ),
                    onSelected: (val) {
                      if (val) setState(() => _selectedLabel = label);
                    },
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            if (_lat != null && _lng != null) ...[
              LocationMapPreview(
                latitude: _lat!,
                longitude: _lng!,
                height: 150,
                onPositionChanged: _onMapTap,
              ),
              if (_resolvingMap)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Updating address from map pin...',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.gold,
                    ),
                  ),
                ),
              const SizedBox(height: 14),
            ],
            _AddressInputField(
              controller: _addressCtrl,
              label: 'FULL ADDRESS',
              hint:
                  'Enter flat/house no., street, area or tap map above',
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _cities.isNotEmpty
                      ? _CityDropdownField(
                          label: 'CITY',
                          cities: _cities,
                          selectedCity: _cityCtrl.text.trim(),
                          onChanged: (value) {
                            setState(() => _cityCtrl.text = value);
                            _centerMapOnCity(value);
                          },
                        )
                      : _AddressInputField(
                          controller: _cityCtrl,
                          label: _loadingCities ? 'CITY (LOADING...)' : 'CITY',
                          hint: 'Select operational city',
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _AddressInputField(
                    controller: _landmarkCtrl,
                    label: 'LANDMARK',
                    hint: 'e.g. Near City Mall',
                  ),
                ),
              ],
            ),
            // Only the preview rebuilds while typing, not the whole sheet.
            ListenableBuilder(
              listenable: _fields,
              builder: (context, _) {
                final preview = Address(
                  id: existing?.id ?? '',
                  label: _selectedLabel.toUpperCase(),
                  name: existing?.name ?? '',
                  line: _addressCtrl.text,
                  phone: existing?.phone ?? '',
                  city: _cityCtrl.text,
                  landmark: _landmarkCtrl.text,
                ).formattedFullAddress;
                if (preview.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: fullAddressCardDecoration(isSelected: true),
                    child: FullAddressSummary(
                      fullAddress: preview,
                      isSelected: true,
                      fallbackTitle: _selectedLabel.toUpperCase(),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 22),
            CustomButton(
              label: _isEditing ? 'Update Address' : 'Save Address',
              variant: CustomButtonVariant.gold,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final int maxLines;

  const _AddressInputField({
    required this.controller,
    required this.label,
    required this.hint,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.label.copyWith(
            letterSpacing: 0.6,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            style: AppTextStyles.bodyStrong,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppTextStyles.caption.copyWith(
                color: AppColors.textMuted,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddressCard extends StatelessWidget {
  final Address address;
  final VoidCallback onEdit;

  const _AddressCard({required this.address, required this.onEdit});

  Future<void> _confirmDelete(
    BuildContext context,
    AddressesCubit cubit,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Address', style: AppTextStyles.h2),
        content: Text(
          'Are you sure you want to delete this address (${address.label})?',
          style: AppTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: AppTextStyles.button.copyWith(color: AppColors.navy),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: Text(
              'Delete',
              style: AppTextStyles.button.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await cubit.delete(address.id);
        if (context.mounted) {
          context.showMessage('Address deleted successfully');
        }
      } on ApiException catch (e) {
        if (context.mounted) {
          context.showMessage(e.message);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AddressesCubit>();
    final fullAddress = address.formattedFullAddress;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: fullAddressCardDecoration(isSelected: address.isDefault),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () async {
              await cubit.makeDefault(address.id);
              if (context.mounted) {
                context.showMessage('${address.label} selected as default');
                Navigator.maybePop(context);
              }
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FullAddressSummary(
                  fullAddress: fullAddress,
                  isSelected: address.isDefault,
                  fallbackTitle: address.label,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.navy,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        address.label,
                        style: AppTextStyles.label.copyWith(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${address.name} · ${address.phone}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textBody,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (address.isDefault)
                      Text(
                        'Default',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.success,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    else
                      Text(
                        'Tap to select',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 18, color: AppColors.border),
          Row(
            children: [
              GestureDetector(
                onTap: onEdit,
                child: const Row(
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 13,
                      color: AppColors.textBody,
                    ),
                    SizedBox(width: 4),
                    Text('Edit', style: AppTextStyles.caption),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              GestureDetector(
                onTap: () => _confirmDelete(context, cubit),
                child: Row(
                  children: [
                    const Icon(
                      Icons.delete_outline,
                      size: 13,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Delete',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CityDropdownField extends StatelessWidget {
  final String label;
  final List<CityItem> cities;
  final String selectedCity;
  final ValueChanged<String> onChanged;

  const _CityDropdownField({
    required this.label,
    required this.cities,
    required this.selectedCity,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final matched = cities
        .where((c) => c.name.toLowerCase() == selectedCity.toLowerCase())
        .firstOrNull;
    final currentValue = matched?.name ?? cities.first.name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.label.copyWith(
            letterSpacing: 0.6,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: currentValue,
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.navy,
                size: 20,
              ),
              style: AppTextStyles.bodyStrong.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
              items: cities
                  .map(
                    (c) => DropdownMenuItem<String>(
                      value: c.name,
                      child: Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null && value.isNotEmpty) {
                  onChanged(value);
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}
