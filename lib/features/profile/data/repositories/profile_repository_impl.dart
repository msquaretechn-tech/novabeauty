import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../shared/models/app_user.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';

/// Profile repository that fetches live data from GET /api/v1/auth/me
/// and falls back gracefully to cached/in-memory data if offline.
class ProfileRepositoryImpl implements ProfileRepository {
  final ApiClient? _apiClient;

  ProfileRepositoryImpl({ApiClient? apiClient}) : _apiClient = apiClient;

  static ProfileRepositoryImpl shared = ProfileRepositoryImpl();

  ApiClient get _client => _apiClient ?? HttpApiClient.shared;

  double _walletBalance = 0;

  List<Address> _addresses = const [];

  AppUser _user = const AppUser(
    name: '',
    phone: '',
    email: '',
    city: '',
  );

  AppUser get _resolvedUser {
    if (AuthSession.currentUser != null) {
      try {
        return AppUser.fromJson(AuthSession.currentUser!);
      } catch (_) {}
    }
    return _user;
  }

  void setUser(AppUser user) => _user = user;

  @override
  Future<UserProfile> getProfile() async {
    try {
      final res = await _client.get(
        ApiEndpoints.me,
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );
      if (res['success'] == true && res['user'] is Map<String, dynamic>) {
        final userData = res['user'] as Map<String, dynamic>;
        _user = AppUser.fromJson(userData);
        AuthSession.updateUser(userData);
        final parsedWallet = double.tryParse('${userData['wallet_balance']}');
        if (parsedWallet != null) {
          _walletBalance = parsedWallet;
        }
      }
    } catch (_) {
      // Fallback gracefully to current _user
    }

    return UserProfile(
      user: _resolvedUser,
      cardLabel: '',
      walletBalance: _walletBalance,
      language: 'English',
      notificationsOn: true,
    );
  }

  @override
  Future<AppUser> updateProfile(AppUser user, {String? photoPath}) async {
    try {
      final fields = <String, String>{
        if (user.name.isNotEmpty) 'name': user.name,
        if (user.email.isNotEmpty) 'email': user.email,
        if (user.city != null && user.city!.isNotEmpty) 'city': user.city!,
        if (user.address != null && user.address!.isNotEmpty)
          'address': user.address!,
        if (user.gender != null && user.gender!.isNotEmpty)
          'gender': user.gender!,
        if (user.dateOfBirth != null)
          'dob':
              '${user.dateOfBirth!.year.toString().padLeft(4, '0')}-'
              '${user.dateOfBirth!.month.toString().padLeft(2, '0')}-'
              '${user.dateOfBirth!.day.toString().padLeft(2, '0')}',
      };
      final headers = {
        if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
          'Authorization': 'Bearer ${AuthSession.token}',
      };
      final res = _client is MultipartApiClient
          ? await (_client as MultipartApiClient).putMultipart(
              ApiEndpoints.userProfile,
              fields: fields,
              filePaths: photoPath != null && photoPath.isNotEmpty
                  ? {'profile_pic': photoPath}
                  : null,
              headers: headers,
            )
          : await _client.put(
              ApiEndpoints.userProfile,
              headers: headers,
              body: fields,
            );
      if (res['success'] == true) {
        final rawUser = res['user'] ?? res['profile'] ?? res['data'];
        if (rawUser is Map<String, dynamic>) {
          _user = AppUser.fromJson(rawUser);
          await AuthSession.updateUser(rawUser);
          return _user;
        }
      }
    } catch (_) {}

    _user = user;
    if (AuthSession.currentUser != null) {
      await AuthSession.updateUser({
        ...AuthSession.currentUser!,
        ...user.toJson(),
      });
    }
    return _user;
  }

  static String? _selectedDefaultId;

  @override
  Future<List<Address>> getAddresses() async {
    try {
      final res = await _client.get(
        ApiEndpoints.addresses,
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );
      if (res['success'] == true && res['addresses'] is List) {
        final list = (res['addresses'] as List)
            .whereType<Map<String, dynamic>>()
            .map((json) => Address.fromJson(
                  json,
                  defaultName: _resolvedUser.name,
                  defaultPhone: _resolvedUser.phone,
                ))
            .toList();
        if (list.isNotEmpty) {
          final hasSelected = _selectedDefaultId != null &&
              list.any((a) => a.id == _selectedDefaultId);
          final hasDefault = list.any((a) => a.isDefault);
          _addresses = [
            for (int i = 0; i < list.length; i++)
              list[i].copyWith(
                isDefault: hasSelected
                    ? list[i].id == _selectedDefaultId
                    : (hasDefault ? list[i].isDefault : i == 0),
              ),
          ];
          return _addresses;
        }
      }
    } catch (_) {
      // Fallback to cached/seeded addresses
    }
    return _addresses;
  }

  @override
  Future<List<Address>> addAddress({
    required String fullAddress,
    required String city,
    required String landmark,
    required String label,
    double? lat,
    double? lng,
  }) async {
    try {
      final res = await _client.post(
        ApiEndpoints.addresses,
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
        body: {
          'full_address': fullAddress,
          'city': city,
          'landmark': landmark,
          'lat': lat ?? 26.8467,
          'lng': lng ?? 80.9462,
          'label': label,
        },
      );

      if (res['success'] == false) {
        throw ApiException(
          res['message']?.toString() ?? 'Could not add address.',
        );
      }

      if (res['success'] == true && res['address'] is Map<String, dynamic>) {
        final newAddr = Address.fromJson(
          res['address'] as Map<String, dynamic>,
          defaultName: _user.name,
          defaultPhone: _user.phone,
        );
        _addresses = [newAddr, ..._addresses];
        return _addresses;
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException('Could not add address. Please check your network.');
    }
    return _addresses;
  }

  @override
  Future<List<Address>> updateAddress({
    required String id,
    required String fullAddress,
    required String city,
    required String landmark,
    required String label,
    double? lat,
    double? lng,
  }) async {
    try {
      final res = await _client.put(
        ApiEndpoints.addressById(id),
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
        body: {
          'full_address': fullAddress,
          'city': city,
          'landmark': landmark,
          'lat': lat ?? 26.8467,
          'lng': lng ?? 80.9462,
          'label': label,
        },
      );

      if (res['success'] == false) {
        throw ApiException(
          res['message']?.toString() ?? 'Could not update address.',
        );
      }

      if (res['success'] == true && res['address'] is Map<String, dynamic>) {
        final updatedAddr = Address.fromJson(
          res['address'] as Map<String, dynamic>,
          defaultName: _user.name,
          defaultPhone: _user.phone,
        );
        _addresses = [
          for (final a in _addresses)
            if (a.id == id || a.id == updatedAddr.id)
              updatedAddr.copyWith(isDefault: a.isDefault)
            else
              a,
        ];
        return _addresses;
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException('Could not update address. Please check your network.');
    }

    return _addresses;
  }

  @override
  Future<List<Address>> setDefaultAddress(String id) async {
    _selectedDefaultId = id;
    _addresses = [
      for (final a in _addresses) a.copyWith(isDefault: a.id == id),
    ];
    return _addresses;
  }

  @override
  Future<List<Address>> deleteAddress(String id) async {
    try {
      final res = await _client.delete(
        ApiEndpoints.addressById(id),
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );
      if (res['success'] == false) {
        throw ApiException(
          res['message']?.toString() ?? 'Could not delete address.',
        );
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException('Could not delete address. Please check your network.');
    }
    _addresses = _addresses.where((a) => a.id != id).toList();
    return _addresses;
  }

  /// Deletes the currently authenticated user's account via
  /// `DELETE /api/v1/user/account` and clears local profile/session state.
  Future<Map<String, dynamic>> deleteAccount() async {
    try {
      final res = await _client.delete(
        ApiEndpoints.deleteAccount,
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
      );
      if (res['success'] == false) {
        throw ApiException(
          res['message']?.toString() ?? 'Could not delete account.',
        );
      }

      _user = const AppUser(name: '', phone: '', email: '', city: '');
      _walletBalance = 0;
      _addresses = const [];
      _selectedDefaultId = null;
      await AuthSession.clear();
      return res;
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        'Could not delete account. Please check your network.',
      );
    }
  }
}
