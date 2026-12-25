abstract class AuthRepository {
  Future<void> sendOtp(String phone);

  Future<bool> verifyOtp(String phone, String code, {String? referralCode});

  Future<Map<String, dynamic>> loginWithEmail(String email, String password);

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String city,
    String? referralCode,
  });

  Future<Map<String, dynamic>> getCurrentUser();

  Future<Map<String, dynamic>> forgotPassword(String email);

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  });

  Future<Map<String, dynamic>> logout();
}
