import 'dart:async';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../screens/order_track_screen.dart';
import 'customer_api_service.dart';

@pragma('vm:entry-point')
Future<void> customerFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
}

class CustomerFirebasePushService {
  CustomerFirebasePushService._();
  static final CustomerFirebasePushService instance = CustomerFirebasePushService._();

  static const String updatesChannelId = 'woodcraft_updates';

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final ValueNotifier<int> incomingPushCounter = ValueNotifier<int>(0);

  FlutterLocalNotificationsPlugin? _localPlugin;
  bool _initialized = false;
  bool _firebaseReady = false;
  String? _currentToken;

  bool get isFirebaseReady => _firebaseReady;

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String _platformName() {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      default:
        return 'other';
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    if (!_isMobilePlatform) return;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp().timeout(const Duration(seconds: 5));
      }
      _firebaseReady = true;
    } catch (e) {
      debugPrint('[FCM Customer] Firebase not configured yet (add google-services.json): $e');
      _firebaseReady = false;
      return;
    }

    try {
      FirebaseMessaging.onBackgroundMessage(customerFirebaseBackgroundHandler);
    } catch (e) {
      debugPrint('[FCM Customer] Background handler registration warning: $e');
    }

    unawaited(_configureMessaging());
  }

  Future<void> _configureMessaging() async {
    try {
      await _initLocalNotifications();

      final messaging = FirebaseMessaging.instance;
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen((msg) => _handleNotificationTapData(msg.data));

      messaging.onTokenRefresh.listen((newToken) {
        _currentToken = newToken;
        registerTokenWithServer(newToken);
      });

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      final initialMsg = await messaging
          .getInitialMessage()
          .timeout(const Duration(seconds: 5), onTimeout: () => null);
      if (initialMsg != null) {
        Future.delayed(const Duration(milliseconds: 900), () {
          _handleNotificationTapData(initialMsg.data);
        });
      }

      await Future.delayed(const Duration(milliseconds: 600));
      await messaging.requestPermission(alert: true, badge: true, sound: true);
    } catch (e) {
      debugPrint('[FCM Customer] Init warning: $e');
    }
  }

  Future<void> _initLocalNotifications() async {
    final localPlugin = _localPlugin ??= FlutterLocalNotificationsPlugin();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await localPlugin.initialize(
      const InitializationSettings(android: androidInit, iOS: darwinInit),
      onDidReceiveNotificationResponse: (resp) {
        final payload = resp.payload;
        if (payload != null && payload.isNotEmpty) {
          try {
            final decoded = jsonDecode(payload);
            if (decoded is Map) {
              _handleNotificationTapData(Map<String, dynamic>.from(decoded));
            }
          } catch (_) {}
        }
      },
    );

    final androidPlugin = localPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          updatesChannelId,
          'Suresh Timbers Order Updates',
          description: 'Live woodwork progress, workshop photos & delivery updates',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );
    }
  }

  Future<void> syncTokenWithServer() async {
    if (kIsWeb || !_firebaseReady || CustomerApiService.instance.token == null) return;
    try {
      final token = await FirebaseMessaging.instance
          .getToken()
          .timeout(const Duration(seconds: 6), onTimeout: () => null);
      if (token != null && token.isNotEmpty) {
        _currentToken = token;
        await registerTokenWithServer(token);
      }
    } catch (e) {
      debugPrint('[FCM Customer] getToken failed: $e');
    }
  }

  Future<void> registerTokenWithServer(String token) async {
    if (kIsWeb || token.isEmpty || CustomerApiService.instance.token == null) return;
    try {
      await CustomerApiService.instance.registerFcmToken(token, platform: _platformName());
    } catch (e) {
      debugPrint('[FCM Customer] Token registration skipped: $e');
    }
  }

  Future<void> unregisterTokenFromServer() async {
    if (kIsWeb || !_firebaseReady || CustomerApiService.instance.token == null) return;
    try {
      final token = _currentToken ??
          await FirebaseMessaging.instance
              .getToken()
              .timeout(const Duration(seconds: 4), onTimeout: () => null);
      if (token != null && token.isNotEmpty) {
        await CustomerApiService.instance
            .unregisterFcmToken(token)
            .timeout(const Duration(seconds: 4));
      }
    } catch (_) {}
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    incomingPushCounter.value++;

    final notif = message.notification;
    final data = message.data;
    final title = (notif?.title ?? data['title'] ?? 'Suresh Timbers Update').toString();
    final body = (notif?.body ?? data['body'] ?? data['message'] ?? '').toString();

    try {
      await _localPlugin?.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            updatesChannelId,
            'Suresh Timbers Order Updates',
            importance: Importance.high,
            priority: Priority.high,
            color: const Color(0xFF5C2E14),
            styleInformation: BigTextStyleInformation(body),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode(data),
      );
    } catch (e) {
      debugPrint('[FCM Customer] Foreground display error: $e');
    }
  }

  void _handleNotificationTapData(Map<String, dynamic> data) {
    final nav = navigatorKey.currentState;
    if (nav == null || CustomerApiService.instance.token == null) return;

    final orderId = int.tryParse('${data['order_id'] ?? ''}');
    if (orderId != null && orderId > 0) {
      nav.push(MaterialPageRoute(builder: (_) => OrderTrackScreen(orderId: orderId)));
    }
  }
}
