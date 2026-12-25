class AppConstants {
  AppConstants._();

  static const appName = 'Nova Beauty';
  static const tagline = 'Refined Contemporary Beauty Concierge';

  static const countryCode = '+91';
  static const phoneLength = 10;
  static const otpLength = 6;
  static const otpResendSeconds = 30;

  static const convenienceFee = 0.0;
  static const splashDuration = Duration(seconds: 2);

  /// Pass via `--dart-define=RAZORPAY_KEY=...`
  /// or replace defaultValue with your Razorpay Key ID from Razorpay Dashboard.
  static const razorpayKey = String.fromEnvironment(
    'RAZORPAY_KEY',
    defaultValue: 'rzp_live_T2Ef7HCcTgXWrV',
    // defaultValue: 'rzp_test_UBuLRQSgidHVKN',
  );

  static const aboutUrl =
      'https://novabeauty.org.in/NOVA_BEAUTY/Source/HTML/about.html';
  static const privacyPolicyUrl =
      'https://novabeauty.org.in/NOVA_BEAUTY/Source/HTML/privacy.html';
  static const termsUrl =
      'https://novabeauty.org.in/NOVA_BEAUTY/Source/HTML/terms.html';
  static const contactUrl =
      'https://novabeauty.org.in/NOVA_BEAUTY/Source/HTML/contact.html';
}
