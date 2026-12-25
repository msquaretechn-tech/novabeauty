import '../../../../shared/models/app_user.dart';
import '../entities/address.dart';
import '../entities/user_profile.dart';
import '../repositories/profile_repository.dart';

class GetProfile {
  final ProfileRepository _repository;
  const GetProfile(this._repository);
  Future<UserProfile> call() => _repository.getProfile();
}

class UpdateProfile {
  final ProfileRepository _repository;
  const UpdateProfile(this._repository);
  Future<AppUser> call(AppUser user, {String? photoPath}) =>
      _repository.updateProfile(user, photoPath: photoPath);
}

class GetAddresses {
  final ProfileRepository _repository;
  const GetAddresses(this._repository);
  Future<List<Address>> call() => _repository.getAddresses();
}

class AddAddress {
  final ProfileRepository _repository;
  const AddAddress(this._repository);
  Future<List<Address>> call({
    required String fullAddress,
    required String city,
    required String landmark,
    required String label,
    double? lat,
    double? lng,
  }) => _repository.addAddress(
        fullAddress: fullAddress,
        city: city,
        landmark: landmark,
        label: label,
        lat: lat,
        lng: lng,
      );
}

class UpdateAddress {
  final ProfileRepository _repository;
  const UpdateAddress(this._repository);
  Future<List<Address>> call({
    required String id,
    required String fullAddress,
    required String city,
    required String landmark,
    required String label,
    double? lat,
    double? lng,
  }) => _repository.updateAddress(
        id: id,
        fullAddress: fullAddress,
        city: city,
        landmark: landmark,
        label: label,
        lat: lat,
        lng: lng,
      );
}

class SetDefaultAddress {
  final ProfileRepository _repository;
  const SetDefaultAddress(this._repository);
  Future<List<Address>> call(String id) => _repository.setDefaultAddress(id);
}

class DeleteAddress {
  final ProfileRepository _repository;
  const DeleteAddress(this._repository);
  Future<List<Address>> call(String id) => _repository.deleteAddress(id);
}
