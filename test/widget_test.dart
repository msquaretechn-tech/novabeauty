import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/app.dart';
import 'package:novabeauty/core/constants/app_constants.dart';
import 'package:novabeauty/core/utils/formatters.dart';

void main() {
  test('formatRupees groups digits the Indian way', () {
    expect(formatRupees(160), '₹160');
    expect(formatRupees(2499), '₹2,499');
    expect(formatRupees(123456), '₹1,23,456');
  });

  testWidgets('splash leads through onboarding to login', (tester) async {
    await tester.pumpWidget(const NovaBeautyApp());
    expect(find.text(AppConstants.tagline), findsOneWidget);

    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();
    expect(find.text('Trusted Professionals'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your mobile number'), findsOneWidget);
  });
}
