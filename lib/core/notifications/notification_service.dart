import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import '../../features/notifications/data/repositories/notifications_repository.dart';
import '../../features/notifications/domain/entities/app_notification.dart';
import '../../firebase_options.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';

/// Top-level background message handler required by Firebase Messaging.
/// Runs in a separate isolate when the app is in the background or terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on UnsupportedError {
    // Platform not configured in firebase_options.dart.
  }

  final title =
      message.notification?.title ??
      message.data['title']?.toString() ??
      'Nova Beauty';
  final body =
      message.notification?.body ?? message.data['body']?.toString() ?? '';
  if (title.isEmpty && body.isEmpty) return;

  final imageUrl = NotificationService.extractImageUrl(message);
  final repo = NotificationsRepository();
  final existing = await repo.loadNotifications();
  final item = AppNotification(
    id:
        message.messageId ??
        DateTime.now().microsecondsSinceEpoch.toString(),
    title: title,
    body: body,
    category: NotificationCategory.fromString(
      message.data['category']?.toString(),
    ),
    createdAt: message.sentTime ?? DateTime.now(),
    isRead: false,
    route: message.data['route']?.toString(),
    imageUrl: imageUrl,
  );

  // Avoid duplicate inserts if the OS/FCM delivers the same messageId twice.
  final deduped = [
    item,
    ...existing.where((e) => e.id != item.id),
  ];
  await repo.saveNotifications(deduped);

  // For data-only background messages (no `notification` payload), display a
  // local notification manually if alerts are enabled.
  if (message.notification == null && await repo.isEnabled()) {
    await NotificationService.instance.init();
    await NotificationService.instance.showLocalNotification(
      title: title,
      body: body,
      payload: item.route,
      imageUrl: imageUrl,
    );
  }
}

/// Local + Firebase Cloud Messaging (FCM) notification service.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'novabeauty_general';
  static const String _channelName = 'Nova Beauty Notifications';
  static const String _channelDescription =
      'Booking updates, order alerts, and exclusive offers.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<String?> _tapController =
      StreamController<String?>.broadcast();
  final StreamController<RemoteMessage> _foregroundMessageController =
      StreamController<RemoteMessage>.broadcast();

  bool _initialized = false;
  bool _fcmInitialized = false;
  String? _fcmToken;
  String? _pendingInitialRoute;
  bool _hasPendingInitialTap = false;

  /// Broadcasts notification payloads when a user taps a system notification.
  Stream<String?> get onNotificationTap => _tapController.stream;

  /// Broadcasts FCM messages received while the app is in the foreground.
  Stream<RemoteMessage> get onForegroundMessage =>
      _foregroundMessageController.stream;

  /// Current device FCM registration token, if available.
  String? get fcmToken => _fcmToken;

  /// Returns and clears any route captured when launching from a terminated
  /// notification tap before the UI listener was attached.
  (bool hasTap, String? route) consumePendingInitialTap() {
    final hasTap = _hasPendingInitialTap;
    final route = _pendingInitialRoute;
    _hasPendingInitialTap = false;
    _pendingInitialRoute = null;
    return (hasTap, route);
  }

  /// Initializes the local notification plugin and Android channel.
  Future<void> init() async {
    if (_initialized || kIsWeb) return;

    const androidSettings = AndroidInitializationSettings(
      'ic_stat_novabeauty',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        _tapController.add(response.payload);
      },
    );

    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidImpl?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.high,
      ),
    );

    _initialized = true;
  }

  /// Initializes Firebase Cloud Messaging listeners and fetches the FCM token.
  Future<void> initFirebaseMessaging() async {
    if (_fcmInitialized || Firebase.apps.isEmpty) return;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    final messaging = FirebaseMessaging.instance;
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    await requestPermissions();

    try {
      _fcmToken = await messaging.getToken();
      if (kDebugMode) {
        debugPrint('================ FCM TOKEN ================');
        debugPrint(_fcmToken ?? 'FCM Token is null');
        debugPrint('===========================================');
      }
      if (_fcmToken != null && _fcmToken!.isNotEmpty) {
        unawaited(syncTokenWithBackend());
      }
      messaging.onTokenRefresh.listen((token) {
        _fcmToken = token;
        if (kDebugMode) {
          debugPrint('=========== FCM TOKEN REFRESHED ===========');
          debugPrint(token);
          debugPrint('===========================================');
        }
        unawaited(syncTokenWithBackend());
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('FCM getToken error: $e');
      }
    }

    FirebaseMessaging.onMessage.listen((message) {
      _foregroundMessageController.add(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final route = message.data['route']?.toString();
      _tapController.add(route);
    });

    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      _hasPendingInitialTap = true;
      _pendingInitialRoute = initialMessage.data['route']?.toString();
    }

    _fcmInitialized = true;
  }

  /// Sends the current device FCM token to `/api/v1/notifications/fcm-token`
  /// when a customer session is active.
  Future<bool> syncTokenWithBackend({ApiClient? apiClient}) async {
    if (!AuthSession.isAuthenticated) return false;
    var token = _fcmToken;
    if ((token == null || token.isEmpty) && Firebase.apps.isNotEmpty) {
      try {
        token = await FirebaseMessaging.instance.getToken();
        _fcmToken = token;
      } catch (_) {}
    }
    if (token == null || token.isEmpty) return false;

    final platform = kIsWeb
        ? 'web'
        : Platform.isIOS
            ? 'ios'
            : 'android';

    try {
      final client = apiClient ?? HttpApiClient.shared;
      final res = await client.post(
        ApiEndpoints.fcmToken,
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
        body: {
          'token': token,
          'platform': platform,
        },
      );
      return res['success'] != false;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('FCM token sync error: $e');
      }
      return false;
    }
  }

  /// Removes the current device FCM token from `/api/v1/notifications/fcm-token`
  /// on logout while the auth token is still present.
  Future<bool> removeTokenFromBackend({ApiClient? apiClient}) async {
    if (!AuthSession.isAuthenticated) return false;
    final token = _fcmToken;
    if (token == null || token.isEmpty) return false;

    try {
      final client = apiClient ?? HttpApiClient.shared;
      final res = await client.delete(
        ApiEndpoints.fcmToken,
        headers: {
          if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
            'Authorization': 'Bearer ${AuthSession.token}',
        },
        body: {'token': token},
      );
      return res['success'] != false;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('FCM token remove error: $e');
      }
      return false;
    }
  }

  /// Requests OS-level notification permission on Android 13+ and iOS/macOS.
  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    if (!_initialized) {
      await init();
    }

    if (Firebase.apps.isNotEmpty) {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final androidGranted = await androidImpl?.requestNotificationsPermission();

    final iosImpl = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final iosGranted = await iosImpl?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    return androidGranted ?? iosGranted ?? true;
  }

  /// Extracts an image URL from either the FCM notification payload or data.
  static String? extractImageUrl(RemoteMessage message) {
    final candidates = [
      message.notification?.android?.imageUrl,
      message.notification?.apple?.imageUrl,
      message.data['image']?.toString(),
      message.data['imageUrl']?.toString(),
      message.data['image_url']?.toString(),
    ];
    for (final raw in candidates) {
      final url = raw?.trim() ?? '';
      if (url.startsWith('http://') || url.startsWith('https://')) {
        return url;
      }
    }
    return null;
  }

  /// Displays a local notification immediately on the device, with optional
  /// big-picture image support.
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
    String? imageUrl,
    int? id,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) {
      await init();
    }

    BigPictureStyleInformation? bigPictureStyle;
    ByteArrayAndroidBitmap? largeIcon;
    List<DarwinNotificationAttachment>? darwinAttachments;

    if (imageUrl != null && imageUrl.isNotEmpty) {
      final bytes = await _downloadImageBytes(imageUrl);
      if (bytes != null) {
        final bitmap = ByteArrayAndroidBitmap(bytes);
        largeIcon = bitmap;
        bigPictureStyle = BigPictureStyleInformation(
          bitmap,
          largeIcon: bitmap,
          hideExpandedLargeIcon: true,
          contentTitle: title,
          summaryText: body,
        );

        if (Platform.isIOS || Platform.isMacOS) {
          final tempPath = await _writeTempImage(bytes, imageUrl);
          if (tempPath != null) {
            darwinAttachments = [DarwinNotificationAttachment(tempPath)];
          }
        }
      }
    }

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_novabeauty',
      color: const Color(0xFF00123A),
      largeIcon:
          largeIcon ?? const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      styleInformation: bigPictureStyle,
    );
    final darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      attachments: darwinAttachments,
    );
    final details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );

    final notificationId =
        id ?? DateTime.now().millisecondsSinceEpoch.remainder(1 << 30);

    await _plugin.show(
      id: notificationId,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  Future<Uint8List?> _downloadImageBytes(String url) async {
    try {
      final uri = Uri.tryParse(url);
      if (uri == null) return null;
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        return res.bodyBytes;
      }
    } catch (_) {
      // Fall back to text-only notification if image download fails.
    }
    return null;
  }

  Future<String?> _writeTempImage(Uint8List bytes, String url) async {
    try {
      final lower = url.toLowerCase();
      final ext = lower.contains('.png') ? 'png' : 'jpg';
      final file = File(
        '${Directory.systemTemp.path}/nb_notif_${DateTime.now().microsecondsSinceEpoch}.$ext',
      );
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }
}
