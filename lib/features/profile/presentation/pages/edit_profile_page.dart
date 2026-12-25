import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/location/current_location_service.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
// import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/app_user.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/usecases/profile_usecases.dart';
import '../bloc/edit_profile_cubit.dart';

class EditProfilePage extends StatelessWidget {
  final AppUser user;

  const EditProfilePage({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          EditProfileCubit(UpdateProfile(ProfileRepositoryImpl.shared), user),
      child: _EditProfileView(user: user),
    );
  }
}

class _EditProfileView extends StatefulWidget {
  final AppUser user;

  const _EditProfileView({required this.user});

  @override
  State<_EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<_EditProfileView> {
  late final _name = TextEditingController(text: widget.user.name);
  late final _phone = TextEditingController(text: widget.user.phone);
  late final _email = TextEditingController(text: widget.user.email);
  late final _city = TextEditingController(text: widget.user.city ?? '');
  late final _address = TextEditingController(text: widget.user.address ?? '');
  bool _fetchingLocation = false;

  static const _fieldFill = Color(0xFFFFF4E6);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _city.dispose();
    _address.dispose();
    super.dispose();
  }

  void _save(BuildContext context) {
    if (_name.text.trim().isEmpty) {
      context.showMessage('Please enter your name');
    } else {
      context.read<EditProfileCubit>().save(
        name: _name.text,
        email: _email.text,
        city: _city.text,
        address: _address.text,
      );
    }
  }

  Future<void> _choosePhoto(BuildContext context) async {
    final cubit = context.read<EditProfileCubit>();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.photo_camera_outlined,
                color: AppColors.gold,
              ),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.gold,
              ),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (picked != null) cubit.setPhoto(picked.path);
    } catch (_) {
      if (context.mounted) {
        context.showMessage('Could not open the camera or gallery');
      }
    }
  }

  // Future<void> _pickDate(BuildContext context, DateTime? current) async {
  //   final cubit = context.read<EditProfileCubit>();
  //   final now = DateTime.now();
  //   final picked = await showDatePicker(
  //     context: context,
  //     initialDate: current ?? DateTime(now.year - 25),
  //     firstDate: DateTime(1900),
  //     lastDate: now,
  //   );
  //   if (picked != null) cubit.setDateOfBirth(picked);
  // }

  Future<void> _useCurrentLocation() async {
    setState(() => _fetchingLocation = true);
    try {
      final info = await CurrentLocationService.fetchCurrentLocation(
        forceRefresh: true,
      );
      if (!mounted) return;
      if (info == null) {
        context.showMessage(
          'Could not get current location. Please allow location access or enter it manually.',
        );
        return;
      }
      setState(() {
        if (info.city.trim().isNotEmpty) {
          _city.text = info.city.trim();
        }
        if (info.fullAddress.trim().isNotEmpty) {
          _address.text = info.fullAddress.trim();
        }
      });
    } catch (_) {
      if (!mounted) return;
      context.showMessage('Could not fetch current location.');
    } finally {
      if (mounted) {
        setState(() => _fetchingLocation = false);
      }
    }
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 6),
    child: Text(
      text,
      style: AppTextStyles.label.copyWith(letterSpacing: 0.6),
    ),
  );

  // Widget _box({required Widget child, VoidCallback? onTap}) => InkWell(
  //   borderRadius: BorderRadius.circular(10),
  //   onTap: onTap,
  //   child: Container(
  //     height: 42,
  //     alignment: Alignment.centerLeft,
  //     padding: const EdgeInsets.symmetric(horizontal: 12),
  //     decoration: BoxDecoration(
  //       color: _fieldFill,
  //       borderRadius: BorderRadius.circular(10),
  //     ),
  //     child: child,
  //   ),
  // );

  Widget _input(
    TextEditingController controller, {
    bool readOnly = false,
    String? hintText,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    int maxLines = 1,
    int? minLines,
  }) =>
      Container(
        constraints: BoxConstraints(minHeight: maxLines > 1 ? 72 : 42),
        alignment: maxLines > 1 ? Alignment.topLeft : Alignment.centerLeft,
        padding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: maxLines > 1 ? 10 : 0,
        ),
        decoration: BoxDecoration(
          color: readOnly ? const Color(0xFFF3F0EA) : _fieldFill,
          borderRadius: BorderRadius.circular(10),
        ),
        child: TextField(
          controller: controller,
          readOnly: readOnly,
          maxLines: maxLines,
          minLines: minLines,
          textCapitalization: textCapitalization,
          keyboardType: readOnly ? null : keyboardType,
          style: AppTextStyles.bodyStrong.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: readOnly ? AppColors.textMuted : AppColors.navy,
          ),
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            hintText: hintText,
            hintStyle: AppTextStyles.bodyStrong.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<EditProfileCubit, EditProfileState>(
      listener: (context, state) {
        if (state.saved) {
          context.showMessage('Profile updated');
          Navigator.pop(context, true);
        }
      },
      builder: (context, state) {
        // final cubit = context.read<EditProfileCubit>();
        return Scaffold(
          appBar: const AppTopBar(title: 'Edit Profile'),
          body: SafeArea(
            top: false,
            child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Center(
                child: GestureDetector(
                  onTap: () => _choosePhoto(context),
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: AppColors.goldTint,
                        backgroundImage: state.photoPath == null
                            ? null
                            : FileImage(File(state.photoPath!)),
                        child: state.photoPath != null
                            ? null
                            : (widget.user.profilePic != null &&
                                  widget.user.profilePic!.isNotEmpty)
                            ? ClipOval(
                                child: AppImage(
                                  widget.user.profilePic!.startsWith('/')
                                      ? '${ApiEndpoints.baseUrl}${widget.user.profilePic}'
                                      : widget.user.profilePic,
                                  width: 68,
                                  height: 68,
                                  placeholderIcon: Icons.person,
                                ),
                              )
                            : const Icon(
                                Icons.person,
                                size: 34,
                                color: AppColors.gold,
                              ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: const Icon(
                            Icons.photo_camera_outlined,
                            size: 11,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _label('FULL NAME'),
              _input(_name),
              _label('PHONE NUMBER'),
              // Changing the number would need OTP verification, so it is read-only.
              _input(_phone, readOnly: true),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _label('CITY'),
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: TextButton.icon(
                      onPressed: _fetchingLocation ? null : _useCurrentLocation,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.gold,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        minimumSize: const Size(0, 28),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: _fetchingLocation
                          ? const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.6,
                                color: AppColors.gold,
                              ),
                            )
                          : const Icon(Icons.my_location_rounded, size: 14),
                      label: Text(
                        _fetchingLocation ? 'Fetching...' : 'Use Current',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.gold,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              _input(
                _city,
                hintText: 'Enter your city',
                keyboardType: TextInputType.text,
                textCapitalization: TextCapitalization.words,
              ),
              _label('COMPLETE ADDRESS'),
              _input(
                _address,
                hintText: 'House/flat no., street, landmark, pincode',
                keyboardType: TextInputType.streetAddress,
                textCapitalization: TextCapitalization.sentences,
                minLines: 3,
                maxLines: 4,
              ),
              _label('EMAIL ADDRESS'),
              _input(
                _email,
                readOnly: true,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 6),
              Text(
                'Email cannot be changed here.',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 11,
                ),
              ),
              // _label('GENDER'),
              // Row(
              //   children: [
              //     for (final g in const ['Female', 'Male', 'Other']) ...[
              //       Expanded(
              //         child: _GenderChip(
              //           label: g,
              //           selected: state.gender == g,
              //           onTap: () => cubit.setGender(g),
              //         ),
              //       ),
              //       if (g != 'Other') const SizedBox(width: 8),
              //     ],
              //   ],
              // ),
              // _label('DATE OF BIRTH'),
              // _box(
              //   onTap: () => _pickDate(context, state.dateOfBirth),
              //   child: Text(
              //     state.dateOfBirth?.dayFullMonthYear ?? 'Select date',
              //     style: AppTextStyles.bodyStrong.copyWith(
              //       fontSize: 12,
              //       fontWeight: FontWeight.w500,
              //       color: state.dateOfBirth == null
              //           ? AppColors.textMuted
              //           : AppColors.navy,
              //     ),
              //   ),
              // ),
              const SizedBox(height: 22),
              CustomButton(
                label: 'Save Changes',
                variant: CustomButtonVariant.gold,
                isLoading: state.saving,
                onPressed: () => _save(context),
              ),
            ],
          ),
          ),
        );
      },
    );
  }
}

// class _GenderChip extends StatelessWidget {
//   final String label;
//   final bool selected;
//   final VoidCallback onTap;
//
//   const _GenderChip({
//     required this.label,
//     required this.selected,
//     required this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         height: 36,
//         alignment: Alignment.center,
//         decoration: BoxDecoration(
//           color: selected ? const Color(0xFFFFF4E6) : AppColors.surface,
//           borderRadius: BorderRadius.circular(8),
//           border: Border.all(
//             color: selected ? AppColors.gold : AppColors.border,
//           ),
//         ),
//         child: Text(
//           label,
//           style: AppTextStyles.caption.copyWith(
//             fontWeight: FontWeight.w600,
//             color: selected ? AppColors.navy : AppColors.textBody,
//           ),
//         ),
//       ),
//     );
//   }
// }
