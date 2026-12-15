import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../screens/production/production_job_detail_screen.dart';
import '../screens/shared/notifications_screen.dart';
import '../screens/shared/order_process_schedule_screen.dart';
import 'api_service.dart';

/// Top-level background handler required by firebase_messaging when app is
/// in background or terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {
    // Firebase config file not placed yet — fail silently without crashing
  }
}

class FirebasePushService {
  FirebasePushService._();
  static final FirebasePushService instance = FirebasePushService._();

  static const String updatesChannelId = 'woodcraft_updates';
  static const String redAlertsChannelId = 'woodcraft_red_alerts';

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final ValueNotifier<int> incomingPushCounter = ValueNotifier<int>(0);

  final FlutterLocalNotificationsPlugin _localPlugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _firebaseReady = false;
  String? _currentToken;

  bool get isFirebaseReady => _firebaseReady;
  String? get currentToken => _currentToken;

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
      case TargetPlatform.windows:
        return 'windows';
      case TargetPlatform.macOS:
        return 'macos';
      case TargetPlatform.linux:
        return 'linux';
      default:
        return 'other';
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    if (!_isMobilePlatform) {
      return;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;
    } catch (e) {
      debugPrint('[FCM Staff] Firebase not configured yet (add google-services.json): $e');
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
      FirebaseMessaging.onMessageOpenedApp.listen((msg) {
        _handleNotificationTapData(msg.data);
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        Future.delayed(const Duration(milliseconds: 900), () {
          _handleNotificationTapData(initialMessage.data);
        });
      }

      messaging.onTokenRefresh.listen((newToken) {
        _currentToken = newToken;
        registerTokenWithServer(newToken);
      });
    } catch (e) {
      debugPrint('[FCM Staff] Init warning: $e');
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(android: androidInit, iOS: darwinInit);
    await _localPlugin.initialize(
      settings,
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

    final androidPlugin = _localPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          updatesChannelId,
          'WoodCraft Order Updates',
          description: 'Assigned jobs, order updates, stage progress & scheduled reminders',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          redAlertsChannelId,
          'WoodCraft Urgent Red Alerts',
          description: '9:00 PM missed deadlines, overdue deliveries & workshop blockers',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
    }
  }

  Future<void> syncTokenWithServer() async {
    if (!_firebaseReady || ApiService.instance.token == null) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        _currentToken = token;
        await registerTokenWithServer(token);
      }
    } catch (e) {
      debugPrint('[FCM Staff] getToken failed: $e');
    }
  }

  Future<void> registerTokenWithServer(String token) async {
    if (token.isEmpty || ApiService.instance.token == null) return;
    try {
      await ApiService.instance.post('/notifications/register-token', {
        'fcm_token': token,
        'platform': _platformName(),
        'app_id': 'staff_app',
      });
    } catch (e) {
      debugPrint('[FCM Staff] Token registration skipped: $e');
    }
  }

  Future<void> unregisterTokenFromServer() async {
    if (!_firebaseReady || ApiService.instance.token == null) return;
    try {
      final token = _currentToken ?? await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await ApiService.instance.post('/notifications/unregister-token', {
          'fcm_token': token,
        });
      }
    } catch (_) {
      // Ignore logout network failures
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    incomingPushCounter.value++;

    final notif = message.notification;
    final data = message.data;
    final title = (notif?.title ?? data['title'] ?? 'WoodCraft Alert').toString();
    final body = (notif?.body ?? data['body'] ?? data['message'] ?? '').toString();
    final baseType = (data['base_type'] ?? data['type'] ?? '').toString();
    final isUrgent = baseType.startsWith('process_red_alert') ||
        baseType == 'delivery_reached' ||
        baseType == 'order_blocker' ||
        baseType == 'process_reverted';

    try {
      await _localPlugin.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            isUrgent ? redAlertsChannelId : updatesChannelId,
            isUrgent ? 'WoodCraft Urgent Red Alerts' : 'WoodCraft Order Updates',
            importance: isUrgent ? Importance.max : Importance.high,
            priority: isUrgent ? Priority.max : Priority.high,
            color: isUrgent ? const Color(0xFFD13B34) : const Color(0xFF2563EB),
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
      debugPrint('[FCM Staff] Foreground display error: $e');
    }
  }

  void _handleNotificationTapData(Map<String, dynamic> data) {
    final nav = navigatorKey.currentState;
    if (nav == null || ApiService.instance.token == null) return;

    final orderId = int.tryParse('${data['order_id'] ?? ''}');
    final jobId = (data['job_id'] ?? '').toString();
    final baseType = (data['base_type'] ?? data['type'] ?? '').toString();
    final role = ApiService.instance.role.toLowerCase();

    if (orderId != null && orderId > 0) {
      if (role == 'production') {
        nav.push(MaterialPageRoute(builder: (_) => ProductionJobDetailScreen(jobId: orderId)));
        return;
      }
      if (baseType.startsWith('process_') || baseType == 'custom_reminder') {
        nav.push(
          MaterialPageRoute(
            builder: (_) => OrderProcessScheduleScreen(
              orderId: orderId,
              initialJobId: jobId.isNotEmpty ? jobId : null,
              editable: role == 'admin',
              initialTab: baseType == 'custom_reminder' ? 1 : 0,
            ),
          ),
        );
        return;
      }
    }

    nav.push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
  }
}
