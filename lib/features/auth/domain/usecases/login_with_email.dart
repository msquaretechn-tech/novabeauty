import '../repositories/auth_repository.dart';

class LoginWithEmail {
  final AuthRepository _repository;

  const LoginWithEmail(this._repository);

  Future<Map<String, dynamic>> call(String email, String password) =>
      _repository.loginWithEmail(email, password);
}
