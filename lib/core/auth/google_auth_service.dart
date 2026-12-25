import 'package:google_sign_in/google_sign_in.dart';

class GoogleAuthResult {
  final String id;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final String? idToken;

  const GoogleAuthResult({
    required this.id,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.idToken,
  });
}

class GoogleAuthService {
  GoogleAuthService._();

  static final GoogleAuthService instance = GoogleAuthService._();

  bool _initialized = false;

  /// Web OAuth client ID from Firebase Console (`client_type: 3` in
  /// `android/app/google-services.json`). Required by `google_sign_in` v7 on
  /// Android to return an `idToken` for backend verification.
  static const String defaultServerClientId =
      '1016022189604-hnqpu57bei0j20q3mjsv2l7rdnvavetp.apps.googleusercontent.com';

  String? serverClientId;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: serverClientId ?? defaultServerClientId,
    );
    _initialized = true;
  }

  /// Returns [displayName] when non-empty, otherwise derives a readable
  /// capitalized name from the local part of [email] (e.g. `priya.sharma@gmail.com`
  /// -> `Priya Sharma`).
  static String resolveDisplayName(String? displayName, String email) {
    final trimmed = displayName?.trim() ?? '';
    if (trimmed.isNotEmpty) return trimmed;
    final localPart = email.split('@').first;
    final words = localPart
        .split(RegExp(r'[._\-+]+'))
        .map((w) => w.replaceAll(RegExp(r'\d+$'), '').trim())
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}');
    return words.join(' ');
  }

  /// Launches the Google account picker and returns the selected account
  /// details, or `null` if the user cancelled.
  Future<GoogleAuthResult?> signIn() async {
    await _ensureInitialized();
    try {
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email', 'profile'],
      );
      return GoogleAuthResult(
        id: account.id,
        email: account.email,
        displayName: account.displayName,
        photoUrl: account.photoUrl,
        idToken: account.authentication.idToken,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
