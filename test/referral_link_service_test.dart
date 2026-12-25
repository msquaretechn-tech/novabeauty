import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/referral/referral_link_service.dart';
import 'package:novabeauty/features/referral/domain/entities/referral_info.dart';

void main() {
  group('ReferralLinkService URI extraction', () {
    test('extracts code from /ref/<CODE> HTTPS path', () {
      final code = ReferralLinkService.extractCodeFromUri(
        Uri.parse('https://novabeauty.org.in/ref/nova8492'),
      );
      expect(code, 'NOVA8492');
    });

    test('extracts code from query parameter', () {
      final code = ReferralLinkService.extractCodeFromUri(
        Uri.parse('https://novabeauty.org.in/?ref=PRIYA100'),
      );
      expect(code, 'PRIYA100');
    });

    test('extracts code from custom scheme novabeauty://ref/<CODE>', () {
      final code = ReferralLinkService.extractCodeFromUri(
        Uri.parse('novabeauty://ref/salon50'),
      );
      expect(code, 'SALON50');
    });

    test('returns null when no referral code is present', () {
      final code = ReferralLinkService.extractCodeFromUri(
        Uri.parse('https://novabeauty.org.in/home'),
      );
      expect(code, isNull);
    });
  });

  group('ReferralLinkService Play Install Referrer extraction', () {
    test('extracts code from key-value referrer string', () {
      final code = ReferralLinkService.extractCodeFromInstallReferrer(
        'utm_source=whatsapp&ref=NOVA8492',
      );
      expect(code, 'NOVA8492');
    });

    test('ignores default organic Play Store referrer', () {
      final code = ReferralLinkService.extractCodeFromInstallReferrer(
        'utm_source=google-play&utm_medium=organic',
      );
      expect(code, isNull);
    });
  });

  group('ReferralInfo.fromJson', () {
    test('parses referral details and history items', () {
      final info = ReferralInfo.fromJson({
        'referral_code': 'NOVA8492',
        'reward_amount': 100,
        'signup_bonus': 100,
        'total_earned': 200,
        'referrals': [
          {'name': 'Priya S.', 'status': 'completed', 'reward': 100},
          {'name': 'Asha K.', 'status': 'pending', 'reward': 100},
        ],
      });

      expect(info.referralCode, 'NOVA8492');
      expect(info.shareLink, 'https://novabeauty.org.in/ref/NOVA8492');
      expect(info.totalEarned, 200);
      expect(info.referrals.length, 2);
      expect(info.referrals.first.isCompleted, isTrue);
      expect(info.referrals.last.isCompleted, isFalse);
    });
  });
}
