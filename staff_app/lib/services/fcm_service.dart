import 'dart:io' show Platform;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_service.dart';

const AndroidNotificationChannel _woodcraftAlertsChannel = AndroidNotificationChannel(
  'woodcraft_alerts',
  'WoodCraft Job & Process Alerts',
  description: 'Job assignments, scheduled process dates, and delivery reminders.',
  importance: Importance.high,
  playSound: true,
);

const AndroidNotificationChannel _woodcraftRedAlertsChannel = AndroidNotificationChannel(
  'woodcraft_red_alerts',
  'WoodCraft Red Alerts & Blockers',
  description: 'Urgent 9:00 PM missed process deadlines, delivery overdue, and workshop blockers.',
  importance: Importance.max,
  playSound: true,
  enableVibration: true,
);

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Ignore if Firebase is not configured on this build yet
  }
}

class FcmService {
  static final FcmService instance = FcmService._();
  FcmService._();

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  bool _firebaseReady = false;
  bool _initialized = false;
  String? _currentToken;

  bool get isReady => _firebaseReady;
  String? get currentToken => _currentToken;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    if (kIsWeb) return;

    try {
      await Firebase.initializeApp();
      _firebaseReady = true;
    } catch (e) {
      // Allows the app to run normally before google-services.json is added
      debugPrint('FCM skipped (Firebase not configured yet): $e');
      _firebaseReady = false;
      return;
    }

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      await _initLocalNotifications();

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      messaging.onTokenRefresh.listen((newToken) {
        _currentToken = newToken;
        syncTokenWithBackend();
      });

      _currentToken = await messaging.getToken();
    } catch (e) {
      debugPrint('FCM setup warning: $e');
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);
    await _localNotifications.initialize(initSettings);

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(_woodcraftAlertsChannel);
      await androidPlugin.createNotificationChannel(_woodcraftRedAlertsChannel);
      await androidPlugin.requestNotificationsPermission();
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;
    final data = message.data;
    final title = notification?.title ?? data['title']?.toString() ?? 'WoodCraft Alert';
    final body = notification?.body ?? data['body']?.toString() ?? '';
    if (body.isEmpty && notification == null) return;

    final channelId = data['channel_id']?.toString() == _woodcraftRedAlertsChannel.id
        ? _woodcraftRedAlertsChannel.id
        : _woodcraftAlertsChannel.id;
    final isUrgent = channelId == _woodcraftRedAlertsChannel.id;

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        isUrgent ? _woodcraftRedAlertsChannel.name : _woodcraftAlertsChannel.name,
        channelDescription: isUrgent
            ? _woodcraftRedAlertsChannel.description
            : _woodcraftAlertsChannel.description,
        importance: isUrgent ? Importance.max : Importance.high,
        priority: isUrgent ? Priority.max : Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      details,
    );
  }

  Future<void> syncTokenWithBackend() async {
    if (!_firebaseReady || ApiService.instance.token == null) return;
    try {
      final token = _currentToken ?? await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      _currentToken = token;

      final platform = Platform.isIOS ? 'ios' : 'android';
      await ApiService.instance.post('/notifications/register-token', {
        'fcm_token': token,
        'platform': platform,
        'device_info': '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      });
    } catch (e) {
      debugPrint('FCM token sync failed: $e');
    }
  }

  Future<void> unregisterTokenFromBackend() async {
    if (!_firebaseReady || ApiService.instance.token == null) return;
    try {
      final token = _currentToken ?? await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      await ApiService.instance.post('/notifications/unregister-token', {
        'fcm_token': token,
      });
    } catch (e) {
      debugPrint('FCM token unregister failed: $e');
    }
  }
}
