import '../repositories/auth_repository.dart';

class SendOtp {
  final AuthRepository _repository;

  const SendOtp(this._repository);

  Future<void> call(String phone) => _repository.sendOtp(phone);
}
