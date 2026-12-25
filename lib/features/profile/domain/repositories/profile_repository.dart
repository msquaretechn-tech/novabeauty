import '../../../../shared/models/app_user.dart';
import '../entities/address.dart';
import '../entities/user_profile.dart';

abstract class ProfileRepository {
  Future<UserProfile> getProfile();

  Future<AppUser> updateProfile(AppUser user, {String? photoPath});

  Future<List<Address>> getAddresses();

  Future<List<Address>> addAddress({
    required String fullAddress,
    required String city,
    required String landmark,
    required String label,
    double? lat,
    double? lng,
  });

  Future<List<Address>> updateAddress({
    required String id,
    required String fullAddress,
    required String city,
    required String landmark,
    required String label,
    double? lat,
    double? lng,
  });

  Future<List<Address>> setDefaultAddress(String id);

  Future<List<Address>> deleteAddress(String id);
}
