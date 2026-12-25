import 'dart:async';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:play_install_referrer/play_install_referrer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Handles deep-link and Android Play Install Referrer detection for referral codes.
class ReferralLinkService {
  ReferralLinkService._();

  static final ReferralLinkService instance = ReferralLinkService._();

  static const _pendingCodeKey = 'pending_referral_code';
  static const _installReferrerCheckedKey = 'install_referrer_checked';

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;
  bool _initialized = false;

  /// Initializes deep-link listeners and checks Android install referrer once.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        await _handleUri(initialUri);
      }
    } catch (_) {}

    try {
      _linkSub = _appLinks.uriLinkStream.listen(
        (uri) => _handleUri(uri),
        onError: (_) {},
      );
    } catch (_) {}

    // Deferred install referrer detection (Android Play Store only).
    unawaited(_checkAndroidInstallReferrer());
  }

  Future<void> _handleUri(Uri uri) async {
    final code = extractCodeFromUri(uri);
    if (code != null) {
      await savePendingCode(code);
    }
  }

  Future<void> _checkAndroidInstallReferrer() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_installReferrerCheckedKey) == true) return;
      await prefs.setBool(_installReferrerCheckedKey, true);

      final details = await PlayInstallReferrer.installReferrer;
      final raw = details.installReferrer;
      if (raw == null || raw.trim().isEmpty) return;

      final code = extractCodeFromInstallReferrer(raw);
      if (code != null) {
        await savePendingCode(code);
      }
    } catch (_) {}
  }

  /// Extracts a referral code from a deep-link URI, e.g.:
  /// - `https://novabeauty.org.in/ref/NOVA8492`
  /// - `https://novabeauty.org.in/?ref=NOVA8492`
  /// - `novabeauty://ref/NOVA8492`
  static String? extractCodeFromUri(Uri uri) {
    final queryCode =
        uri.queryParameters['ref'] ??
        uri.queryParameters['code'] ??
        uri.queryParameters['referral_code'];
    if (queryCode != null) {
      return _normalizeCode(queryCode);
    }

    final segments = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
    if (segments.length >= 2 && segments[0].toLowerCase() == 'ref') {
      return _normalizeCode(segments[1]);
    }
    if (uri.scheme == 'novabeauty' &&
        uri.host.toLowerCase() == 'ref' &&
        segments.isNotEmpty) {
      return _normalizeCode(segments.first);
    }
    return null;
  }

  /// Extracts a referral code from Play Store's `installReferrer` string, e.g.:
  /// - `ref=NOVA8492`
  /// - `utm_source=share&referral_code=NOVA8492`
  static String? extractCodeFromInstallReferrer(String raw) {
    final decoded = Uri.decodeComponent(raw.trim());
    if (decoded.isEmpty) return null;

    if (decoded.contains('=')) {
      try {
        final params = Uri.splitQueryString(decoded);
        final candidate =
            params['ref'] ??
            params['code'] ??
            params['referral_code'] ??
            params['utm_content'];
        if (candidate != null) {
          return _normalizeCode(candidate);
        }
      } catch (_) {}
    }

    // Ignore Play Store's default organic string.
    if (decoded.toLowerCase().contains('utm_source=google-play')) {
      return null;
    }
    return _normalizeCode(decoded);
  }

  static String? _normalizeCode(String raw) {
    final cleaned = raw.trim().toUpperCase();
    if (cleaned.length < 3 || cleaned.length > 32) return null;
    if (!RegExp(r'^[A-Z0-9_-]+$').hasMatch(cleaned)) return null;
    return cleaned;
  }

  Future<void> savePendingCode(String code) async {
    final normalized = _normalizeCode(code);
    if (normalized == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingCodeKey, normalized);
  }

  Future<String?> getPendingCode() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_pendingCodeKey);
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  Future<void> clearPendingCode() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingCodeKey);
  }

  void dispose() {
    _linkSub?.cancel();
    _linkSub = null;
  }
}
