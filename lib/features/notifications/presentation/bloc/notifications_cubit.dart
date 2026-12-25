import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/notifications/notification_service.dart';
import '../../data/repositories/notifications_repository.dart';
import '../../domain/entities/app_notification.dart';

class NotificationsState {
  final List<AppNotification> items;
  final bool enabled;
  final bool loading;

  const NotificationsState({
    this.items = const [],
    this.enabled = true,
    this.loading = false,
  });

  int get unreadCount => items.where((item) => !item.isRead).length;

  NotificationsState copyWith({
    List<AppNotification>? items,
    bool? enabled,
    bool? loading,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      enabled: enabled ?? this.enabled,
      loading: loading ?? this.loading,
    );
  }
}

class NotificationsCubit extends Cubit<NotificationsState> {
  final NotificationsRepository _repository;
  StreamSubscription<RemoteMessage>? _fcmSub;

  NotificationsCubit(this._repository) : super(const NotificationsState()) {
    _fcmSub = NotificationService.instance.onForegroundMessage.listen(
      _handleForegroundMessage,
    );
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final title =
        message.notification?.title ??
        message.data['title']?.toString() ??
        'Nova Beauty';
    final body =
        message.notification?.body ?? message.data['body']?.toString() ?? '';
    final category = NotificationCategory.fromString(
      message.data['category']?.toString(),
    );
    final route = message.data['route']?.toString();
    final imageUrl = NotificationService.extractImageUrl(message);
    pushNotification(
      title: title,
      body: body,
      category: category,
      route: route,
      imageUrl: imageUrl,
    );
  }

  @override
  Future<void> close() {
    _fcmSub?.cancel();
    return super.close();
  }

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    final items = await _repository.loadNotifications();
    final enabled = await _repository.isEnabled();
    emit(NotificationsState(items: items, enabled: enabled, loading: false));
  }

  /// Adds a notification to the in-app inbox and shows a local device alert
  /// when notifications are enabled.
  Future<void> pushNotification({
    required String title,
    required String body,
    NotificationCategory category = NotificationCategory.general,
    String? route,
    String? imageUrl,
    bool showSystemNotification = true,
  }) async {
    final item = AppNotification(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      body: body,
      category: category,
      createdAt: DateTime.now(),
      isRead: false,
      route: route,
      imageUrl: imageUrl,
    );
    final updated = [item, ...state.items];
    emit(state.copyWith(items: updated));
    await _repository.saveNotifications(updated);

    if (state.enabled && showSystemNotification) {
      await NotificationService.instance.showLocalNotification(
        title: title,
        body: body,
        payload: route,
        imageUrl: imageUrl,
      );
    }
  }

  Future<void> markAsRead(String id) async {
    final updated = state.items
        .map((item) => item.id == id ? item.copyWith(isRead: true) : item)
        .toList();
    emit(state.copyWith(items: updated));
    await _repository.saveNotifications(updated);
  }

  Future<void> markAllAsRead() async {
    if (state.unreadCount == 0) return;
    final updated = state.items
        .map((item) => item.copyWith(isRead: true))
        .toList();
    emit(state.copyWith(items: updated));
    await _repository.saveNotifications(updated);
  }

  Future<void> removeNotification(String id) async {
    final updated = state.items.where((item) => item.id != id).toList();
    emit(state.copyWith(items: updated));
    await _repository.saveNotifications(updated);
  }

  Future<void> clearAll() async {
    if (state.items.isEmpty) return;
    emit(state.copyWith(items: const []));
    await _repository.saveNotifications(const []);
  }

  Future<void> setEnabled(bool enabled) async {
    if (enabled) {
      await NotificationService.instance.requestPermissions();
    }
    emit(state.copyWith(enabled: enabled));
    await _repository.setEnabled(enabled);
  }
}
