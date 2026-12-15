import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/notifications_service.dart';
import '../../widgets/ui_kit.dart';
import '../production/production_job_detail_screen.dart';
import 'order_process_schedule_screen.dart';

class NotificationsScreen extends StatefulWidget {
  final Future<void> Function(Map<String, dynamic> notification)? onOpenOrderForOwner;
  const NotificationsScreen({super.key, this.onOpenOrderForOwner});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotificationsFeed? _feed;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final feed = await NotificationsService.instance.fetchNotifications();
      if (mounted) setState(() => _feed = feed);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await NotificationsService.instance.markAllRead();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All notifications marked as read')),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  String _normalizedType(Map<String, dynamic> n) {
    final base = (n['base_type'] ?? '').toString().trim();
    if (base.isNotEmpty) return base;
    final raw = (n['type'] ?? '').toString().trim();
    if (raw.startsWith('process_red_alert')) return 'process_red_alert';
    if (raw.startsWith('process_due')) return 'process_due';
    if (raw.startsWith('custom_reminder')) return 'custom_reminder';
    if (raw.startsWith('stage_update')) return 'stage_update';
    if (raw.startsWith('process_done')) return 'process_done';
    if (raw.startsWith('process_reverted')) return 'process_reverted';
    if (raw.startsWith('delivery_update')) return 'delivery_update';
    if (raw.startsWith('blocker:')) return 'order_blocker';
    if (raw.startsWith('progress_photo')) return 'progress_photo';
    return raw;
  }

  Future<void> _openOrderFromAlert(int orderId, {String? jobId, Map<String, dynamic>? notification}) async {
    final role = ApiService.instance.role.toLowerCase();
    if (!mounted) return;
    if (role == 'production') {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProductionJobDetailScreen(jobId: orderId)),
      );
      _load();
      return;
    }

    final type = notification != null ? _normalizedType(notification) : 'process_red_alert';
    if (type == 'process_red_alert' || type == 'process_due' || type == 'custom_reminder') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderProcessScheduleScreen(
            orderId: orderId,
            initialJobId: jobId,
            editable: role == 'admin',
            initialTab: type == 'custom_reminder' ? 1 : 0,
          ),
        ),
      );
      _load();
      return;
    }

    if (widget.onOpenOrderForOwner != null && notification != null) {
      await widget.onOpenOrderForOwner!(notification);
      if (mounted) Navigator.pop(context, true);
      return;
    }
    _load();
  }

  Future<void> _onTapNotification(Map<String, dynamic> n) async {
    final id = int.tryParse('${n['id']}');
    final isUnread = n['is_read'] == 0 || n['is_read'] == false;
    if (isUnread && id != null) {
      try {
        await NotificationsService.instance.markOneRead(id);
      } catch (_) {}
    }

    final orderId = int.tryParse('${n['order_id']}');
    if (orderId != null && mounted) {
      await _openOrderFromAlert(
        orderId,
        jobId: n['job_id']?.toString(),
        notification: n,
      );
      return;
    }
    _load();
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'process_red_alert':
      case 'delivery_reached':
      case 'order_blocker':
      case 'process_reverted':
        return AppTheme.danger;
      case 'process_due':
      case 'pre_delivery_2d':
        return AppTheme.warning;
      case 'process_done':
      case 'delivery_update':
        return AppTheme.success;
      case 'custom_reminder':
      case 'order_assigned':
      case 'order_created':
      case 'stage_update':
      case 'progress_photo':
        return AppTheme.info;
      default:
        return AppTheme.woodPrimary;
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'process_red_alert':
      case 'order_blocker':
        return Icons.notification_important_rounded;
      case 'delivery_reached':
        return Icons.warning_amber_rounded;
      case 'process_due':
        return Icons.calendar_month_rounded;
      case 'custom_reminder':
        return Icons.schedule_send_rounded;
      case 'pre_delivery_2d':
        return Icons.notifications_active_rounded;
      case 'order_assigned':
        return Icons.assignment_turned_in_rounded;
      case 'order_created':
        return Icons.add_shopping_cart_rounded;
      case 'stage_update':
        return Icons.trending_up_rounded;
      case 'process_done':
        return Icons.check_circle_rounded;
      case 'process_reverted':
        return Icons.undo_rounded;
      case 'delivery_update':
        return Icons.local_shipping_rounded;
      case 'progress_photo':
        return Icons.photo_camera_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'process_red_alert':
        return 'RED ALERT (9 PM Missed)';
      case 'process_due':
        return 'Scheduled Process';
      case 'custom_reminder':
        return 'Scheduled Reminder';
      case 'delivery_reached':
        return 'Delivery Date Reached';
      case 'pre_delivery_2d':
        return '2-Day Alert';
      case 'order_assigned':
        return 'Assigned Job';
      case 'order_created':
        return 'New Order';
      case 'stage_update':
        return 'Stage Updated';
      case 'process_done':
        return 'Process Completed';
      case 'process_reverted':
        return 'Process Reverted';
      case 'order_blocker':
        return 'Workshop Blocker';
      case 'delivery_update':
        return 'Delivery Update';
      case 'progress_photo':
        return 'Progress Photo';
      default:
        return 'Alert';
    }
  }

  @override
  Widget build(BuildContext context) {
    final feed = _feed;
    final notifs = feed?.notifications ?? const [];
    final watch = feed?.watchOrders ?? const [];
    final redAlerts = feed?.redAlerts ?? const [];
    final dueToday = feed?.dueTodaySteps ?? const [];
    final urgentWatch = watch.where((o) => (int.tryParse('${o['days_left']}') ?? 99) <= 2).toList();
    final isProduction = ApiService.instance.role.toLowerCase() == 'production';

    return Scaffold(
      appBar: AppBar(
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.border),
        ),
        title: const Text('Alerts & Notifications', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
        actions: [
          if ((feed?.unreadCount ?? 0) > 0)
            TextButton.icon(
              onPressed: _markAllRead,
              icon: const Icon(Icons.done_all_rounded, color: AppTheme.info, size: 18),
              label: const Text('Mark All', style: TextStyle(color: AppTheme.info, fontWeight: FontWeight.w700)),
            ),
          IconButton(tooltip: 'Refresh', onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  // 1. Persistent ACTIVE RED ALERTS section (missed 9 PM deadline and still not Done)
                  if (redAlerts.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.danger, width: 1.6),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(color: AppTheme.danger, shape: BoxShape.circle),
                                child: const Icon(Icons.notification_important_rounded, color: Colors.white, size: 18),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'ACTIVE RED ALERTS (${redAlerts.length})',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14,
                                        color: AppTheme.danger,
                                      ),
                                    ),
                                    Text(
                                      isProduction
                                          ? 'Missed 9:00 PM deadline • Tap job to mark Done & clear alert'
                                          : 'Missed 9:00 PM deadline • Active until Production marks Done',
                                      style: const TextStyle(fontSize: 11, color: Color(0xFF7F1D1D)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...redAlerts.map((ra) {
                            final orderId = int.tryParse('${ra['order_id']}') ?? 0;
                            final overdueDays = int.tryParse('${ra['overdue_days']}') ?? 0;
                            final delayLabel = overdueDays > 0 ? 'Overdue ${overdueDays}d' : 'Missed 9 PM Today';
                            final cust = (ra['customer_name'] ?? '').toString().trim();
                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: orderId > 0
                                  ? () => _openOrderFromAlert(orderId, jobId: ra['job_id']?.toString())
                                  : null,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppTheme.danger.withValues(alpha: 0.45)),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${ra['job_id']} • #${ra['s_no']} ${ra['process_name']}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13,
                                              color: Color(0xFF991B1B),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Set Date: ${ra['planning_date'] ?? ra['planned_date_iso'] ?? '-'}'
                                            '${cust.isNotEmpty ? ' • $cust' : ''}'
                                            '${(ra['production_place'] ?? '').toString().isNotEmpty ? ' • ${ra['production_place']}' : ''}',
                                            style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    UiKit.iconChip(
                                      Icons.error_rounded,
                                      delayLabel,
                                      color: AppTheme.danger,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],

                  // 2. Due Today Processes (before 9:00 PM)
                  if (dueToday.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E6),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.warning.withValues(alpha: 0.55)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.schedule_rounded, color: AppTheme.warning, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Processes Due Today Before 9:00 PM (${dueToday.length})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                    color: AppTheme.woodDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...dueToday.map((dt) {
                            final orderId = int.tryParse('${dt['order_id']}') ?? 0;
                            return InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: orderId > 0
                                  ? () => _openOrderFromAlert(orderId, jobId: dt['job_id']?.toString())
                                  : null,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppTheme.warning.withValues(alpha: 0.35)),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${dt['job_id']} • #${dt['s_no']} ${dt['process_name']}',
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                      ),
                                    ),
                                    UiKit.iconChip(Icons.today_rounded, 'Before 9 PM', color: AppTheme.warning),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],

                  // 3. Incomplete Orders Due Within 2 Days
                  if (urgentWatch.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF5EB),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.warning.withValues(alpha: 0.45)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.schedule_rounded, color: AppTheme.danger, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Incomplete Orders Due Within 2 Days (${urgentWatch.length})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: AppTheme.woodDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...urgentWatch.map((o) {
                            final dLeft = int.tryParse('${o['days_left']}') ?? 0;
                            final isReached = dLeft <= 0;
                            final dueText = dLeft < 0
                                ? 'Overdue ${dLeft.abs()}d'
                                : (dLeft == 0 ? 'Delivery Reached Today' : 'Due in ${dLeft}d');
                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _onTapNotification({
                                'order_id': o['id'],
                                'job_id': o['job_id'],
                                'type': isReached ? 'delivery_reached' : 'pre_delivery_2d',
                              }),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: (isReached ? AppTheme.danger : AppTheme.warning).withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${o['job_id']} • ${o['woodwork_category']}',
                                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Stage ${o['current_stage']}/8 (${o['current_stage_name']})'
                                            '${(o['created_at'] ?? '').toString().isNotEmpty ? ' • Order: ${UiKit.formatDate(o['created_at'])}' : ''}'
                                            '${(o['production_place'] ?? '').toString().isNotEmpty ? ' • Place: ${o['production_place']}' : ''}',
                                            style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    UiKit.iconChip(
                                      isReached ? Icons.error_outline_rounded : Icons.notifications_active_rounded,
                                      dueText,
                                      color: isReached ? AppTheme.danger : AppTheme.warning,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],

                  UiKit.sectionHeader(
                    Icons.notifications_rounded,
                    'Notifications (${notifs.length})',
                  ),
                  const SizedBox(height: 10),
                  if (notifs.isEmpty)
                    UiKit.cardContainer(
                      child: const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Text(
                            'No notifications yet. Process schedule reminders, 9 PM red alerts, and delivery alerts appear here automatically.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        ),
                      ),
                    )
                  else
                    ...notifs.map((n) {
                      final type = _normalizedType(n);
                      final color = _typeColor(type);
                      final unread = n['is_read'] == 0 || n['is_read'] == false;
                      final isRedNotif = type == 'process_red_alert';
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _onTapNotification(n),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isRedNotif && unread
                                ? const Color(0xFFFFF5F5)
                                : (unread ? const Color(0xFFFFFBF2) : Colors.white),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: unread ? color.withValues(alpha: 0.65) : AppTheme.border,
                              width: unread ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 19,
                                backgroundColor: color.withValues(alpha: 0.14),
                                child: Icon(_typeIcon(type), size: 20, color: color),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        UiKit.iconChip(_typeIcon(type), _typeLabel(type), color: color),
                                        const Spacer(),
                                        if (unread)
                                          Container(
                                            width: 9,
                                            height: 9,
                                            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${n['title'] ?? ''}',
                                      style: TextStyle(
                                        fontWeight: unread ? FontWeight.w800 : FontWeight.w700,
                                        fontSize: 13.5,
                                        color: isRedNotif ? AppTheme.danger : AppTheme.woodDark,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${n['message'] ?? ''}',
                                      style: const TextStyle(fontSize: 12.5, color: Colors.black87, height: 1.35),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Date: ${n['notify_for_date'] ?? n['expected_delivery_date'] ?? '-'} • ${n['created_at'] ?? ''}',
                                      style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}
