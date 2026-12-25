import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:novabeauty/features/notifications/data/repositories/notifications_repository.dart';
import 'package:novabeauty/features/notifications/domain/entities/app_notification.dart';
import 'package:novabeauty/features/notifications/presentation/bloc/notifications_cubit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('NotificationsCubit pushes, marks read, and clears items', () async {
    final cubit = NotificationsCubit(NotificationsRepository());
    await cubit.load();
    expect(cubit.state.items, isEmpty);
    expect(cubit.state.enabled, isTrue);

    await cubit.pushNotification(
      title: 'Booking Confirmed',
      body: 'Your Bridal Glow session is confirmed.',
      category: NotificationCategory.booking,
      showSystemNotification: false,
    );

    expect(cubit.state.items.length, 1);
    expect(cubit.state.unreadCount, 1);

    final id = cubit.state.items.first.id;
    await cubit.markAsRead(id);
    expect(cubit.state.unreadCount, 0);

    await cubit.clearAll();
    expect(cubit.state.items, isEmpty);

    await cubit.close();
  });
}
