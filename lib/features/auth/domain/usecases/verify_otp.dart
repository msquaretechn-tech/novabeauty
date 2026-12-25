import '../../data/repositories/auth_repository_impl.dart';
import '../repositories/auth_repository.dart';

class VerifyOtp {
  final AuthRepository _repository;

  const VerifyOtp(this._repository);

  Future<bool> call(String phone, String code, {String? referralCode}) =>
      _repository.verifyOtp(phone, code, referralCode: referralCode);

  Future<OtpVerifyResult> callWithDetails(
    String phone,
    String code, {
    String? referralCode,
  }) async {
    final repo = _repository;
    if (repo is AuthRepositoryImpl) {
      return repo.verifyOtpDetails(phone, code, referralCode: referralCode);
    }
    final ok = await repo.verifyOtp(phone, code, referralCode: referralCode);
    return OtpVerifyResult(success: ok);
  }
}
