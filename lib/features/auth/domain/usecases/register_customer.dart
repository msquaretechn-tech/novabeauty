import '../repositories/auth_repository.dart';

class RegisterCustomer {
  final AuthRepository _repository;

  const RegisterCustomer(this._repository);

  Future<Map<String, dynamic>> call({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String city,
    String? referralCode,
  }) => _repository.register(
    name: name,
    email: email,
    phone: phone,
    password: password,
    city: city,
    referralCode: referralCode,
  );
}
