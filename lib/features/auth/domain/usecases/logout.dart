import '../repositories/auth_repository.dart';

class Logout {
  final AuthRepository _repository;

  const Logout(this._repository);

  Future<Map<String, dynamic>> call() => _repository.logout();
}
