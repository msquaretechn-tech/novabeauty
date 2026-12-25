import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/user_profile.dart';
import '../../domain/usecases/profile_usecases.dart';

class ProfileCubit extends Cubit<UserProfile?> {
  final GetProfile _getProfile;

  ProfileCubit(this._getProfile) : super(null);

  /// Reloads the profile but keeps the on-screen notification toggle.
  Future<void> load() async {
    final profile = await _getProfile();
    emit(
      state == null
          ? profile
          : profile.copyWith(notificationsOn: state!.notificationsOn),
    );
  }

  void setNotifications(bool on) => emit(state?.copyWith(notificationsOn: on));
}
