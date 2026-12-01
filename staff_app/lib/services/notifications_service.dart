import 'api_service.dart';

class NotificationsFeed {
  final int unreadCount;
  final List<Map<String, dynamic>> notifications;
  final List<Map<String, dynamic>> watchOrders;
  final List<Map<String, dynamic>> redAlerts;
  final int redAlertCount;
  final int redAlertOrderCount;
  final List<Map<String, dynamic>> dueTodaySteps;
  final int dueTodayCount;
  final String serverTime;

  const NotificationsFeed({
    required this.unreadCount,
    required this.notifications,
    required this.watchOrders,
    this.redAlerts = const [],
    this.redAlertCount = 0,
    this.redAlertOrderCount = 0,
    this.dueTodaySteps = const [],
    this.dueTodayCount = 0,
    this.serverTime = '',
  });

  int get dueReachedCount => watchOrders.where((o) => (int.tryParse('${o['days_left']}') ?? 99) <= 0).length;

  int get dueSoonCount => watchOrders.where((o) {
        final d = int.tryParse('${o['days_left']}') ?? 99;
        return d > 0 && d <= 2;
      }).length;

  bool get hasRedAlerts => redAlertCount > 0 || redAlerts.isNotEmpty;
}

class NotificationsService {
  static final NotificationsService instance = NotificationsService._();
  NotificationsService._();

  Future<NotificationsFeed> fetchNotifications() async {
    final res = await ApiService.instance.get('/notifications');
    final rawNotifs = (res['notifications'] as List?) ?? [];
    final rawWatch = (res['scheduled_watch_orders'] as List?) ?? [];
    final rawRedAlerts = (res['red_alerts'] as List?) ?? [];
    final rawDueToday = (res['due_today_steps'] as List?) ?? [];

    final parsedRed = rawRedAlerts.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    final parsedDueToday = rawDueToday.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

    return NotificationsFeed(
      unreadCount: int.tryParse('${res['unread_count']}') ?? 0,
      notifications: rawNotifs.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(),
      watchOrders: rawWatch.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(),
      redAlerts: parsedRed,
      redAlertCount: int.tryParse('${res['red_alert_count']}') ?? parsedRed.length,
      redAlertOrderCount: int.tryParse('${res['red_alert_order_count']}') ?? 0,
      dueTodaySteps: parsedDueToday,
      dueTodayCount: int.tryParse('${res['due_today_count']}') ?? parsedDueToday.length,
      serverTime: (res['server_time'] ?? '').toString(),
    );
  }

  Future<void> markAllRead() async {
    await ApiService.instance.post('/notifications/read-all', {});
  }

  Future<void> markOneRead(int id) async {
    await ApiService.instance.post('/notifications/$id/read', {});
  }

  Future<Map<String, dynamic>> saveOrderProcessSchedule(
    int orderId,
    List<Map<String, dynamic>> steps,
  ) async {
    return ApiService.instance.post('/orders/$orderId/process-schedule', {
      'steps': steps,
    });
  }

  Future<Map<String, dynamic>> createScheduledNotification({
    required int orderId,
    required String notifyDateIso,
    required String title,
    required String message,
    int? processSno,
    String? processName,
    bool sendToProduction = true,
    bool sendToOwner = true,
  }) async {
    return ApiService.instance.post('/orders/$orderId/notifications', {
      'notify_date': notifyDateIso,
      'title': title,
      'message': message,
      if (processSno != null) 'process_s_no': processSno,
      if (processName != null && processName.isNotEmpty) 'process_name': processName,
      'send_to_production': sendToProduction,
      'send_to_owner': sendToOwner,
    });
  }

  Future<Map<String, dynamic>> deleteScheduledNotification({
    required int orderId,
    required int notificationId,
  }) async {
    return ApiService.instance.post('/orders/$orderId/notifications/$notificationId/delete', {});
  }
}
