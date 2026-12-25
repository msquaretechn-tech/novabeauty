import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/app_user.dart';
import '../../domain/usecases/profile_usecases.dart';

class EditProfileState {
  final String gender;
  final DateTime? dateOfBirth;
  final bool saving;
  final bool saved;

  /// Local path of the photo picked from the gallery or camera.
  final String? photoPath;

  const EditProfileState({
    required this.gender,
    required this.dateOfBirth,
    this.saving = false,
    this.saved = false,
    this.photoPath,
  });

  EditProfileState copyWith({
    String? gender,
    DateTime? dateOfBirth,
    bool? saving,
    bool? saved,
    String? photoPath,
  }) => EditProfileState(
    gender: gender ?? this.gender,
    dateOfBirth: dateOfBirth ?? this.dateOfBirth,
    saving: saving ?? this.saving,
    saved: saved ?? this.saved,
    photoPath: photoPath ?? this.photoPath,
  );
}

class EditProfileCubit extends Cubit<EditProfileState> {
  final UpdateProfile _update;
  final AppUser original;

  EditProfileCubit(this._update, this.original)
    : super(
        EditProfileState(
          gender: original.gender ?? 'Female',
          dateOfBirth: original.dateOfBirth,
        ),
      );

  void setGender(String gender) => emit(state.copyWith(gender: gender));

  void setPhoto(String path) => emit(state.copyWith(photoPath: path));

  void setDateOfBirth(DateTime date) => emit(state.copyWith(dateOfBirth: date));

  Future<void> save({
    required String name,
    required String email,
    String? city,
    String? address,
  }) async {
    emit(state.copyWith(saving: true));
    await _update(
      original.copyWith(
        name: name.trim(),
        email: email.trim(),
        city: city?.trim(),
        address: address?.trim(),
        gender: state.gender,
        dateOfBirth: state.dateOfBirth,
      ),
      photoPath: state.photoPath,
    );
    emit(state.copyWith(saving: false, saved: true));
  }
}
