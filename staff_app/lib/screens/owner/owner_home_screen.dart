import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/firebase_push_service.dart';
import '../../services/notifications_service.dart';
import '../../widgets/ui_kit.dart';
import '../login_screen.dart';
import '../shared/customer_orders_tab.dart';
import '../shared/live_production_tracker_tab.dart';
import '../shared/notifications_screen.dart';
import 'owner_dashboard_tab.dart';
import 'owner_reports_tab.dart';
import 'role_management_tab.dart';

class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  int _tabIndex = 0;
  String _ordersFilter = 'all';
  int _unreadCount = 0;
  int _urgentWatchCount = 0;
  int _redAlertCount = 0;
  int _redAlertOrderCount = 0;
  Timer? _notifTimer;

  static const _titles = [
    'Welcome, Owner',
    'Orders',
    'Production Tracking',
    'Reports & History',
    'Role Management',
  ];

  @override
  void initState() {
    super.initState();
    _refreshNotifications();
    FirebasePushService.instance.incomingPushCounter.addListener(_onIncomingPush);
    FirebasePushService.instance.syncTokenWithServer();
    _notifTimer = Timer.periodic(const Duration(seconds: 60), (_) => _refreshNotifications());
  }

  void _onIncomingPush() {
    _refreshNotifications();
  }

  @override
  void dispose() {
    FirebasePushService.instance.incomingPushCounter.removeListener(_onIncomingPush);
    _notifTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshNotifications() async {
    try {
      final feed = await NotificationsService.instance.fetchNotifications();
      if (!mounted) return;
      final urgentCount = feed.dueReachedCount + feed.dueSoonCount;
      setState(() {
        _unreadCount = feed.unreadCount;
        _urgentWatchCount = urgentCount;
        _redAlertCount = feed.redAlertCount;
        _redAlertOrderCount = feed.redAlertOrderCount;
      });
    } catch (_) {}
  }

  void _setTab(int idx, {String? ordersFilter}) {
    setState(() {
      _tabIndex = idx;
      if (ordersFilter != null) {
        _ordersFilter = ordersFilter;
      }
    });
    _refreshNotifications();
  }

  Future<void> _openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationsScreen(
          onOpenOrderForOwner: (n) async {
            final type = (n['base_type'] ?? n['type'] ?? '').toString();
            if (type.startsWith('process_red_alert')) {
              _setTab(1, ordersFilter: 'red_alert');
            } else {
              _setTab(1, ordersFilter: type == 'delivery_reached' ? 'due_reached' : 'pending');
            }
          },
        ),
      ),
    );
    _refreshNotifications();
  }

  Future<void> _logout() async {
    await ApiService.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      OwnerDashboardTab(onNavigateTab: _setTab),
      CustomerOrdersTab(initialFilter: _ordersFilter),
      const LiveProductionTrackerTab(),
      const OwnerReportsTab(),
      const RoleManagementTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.border),
        ),
        title: Row(
          children: [
            SizedBox(
              width: 78,
              height: 34,
              child: Image.asset('assets/images/app_logo.png', fit: BoxFit.contain),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _titles[_tabIndex],
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                  Text(
                    'WoodCraft • ${ApiService.instance.user?['name'] ?? ''}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppTheme.textMuted, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          UiKit.notificationBellButton(unreadCount: _unreadCount, onPressed: _openNotifications),
          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, color: Color(0xFF334155)),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_redAlertCount > 0)
            Material(
              color: AppTheme.crimsonBanner,
              child: InkWell(
                onTap: () => _setTab(1, ordersFilter: 'red_alert'),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Row(
                    children: [
                      const Icon(Icons.notification_important_rounded, color: Colors.white, size: 19),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'RED ALERT: $_redAlertCount process(es) across $_redAlertOrderCount order(s) missed 9:00 PM deadline!',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'View ->',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_unreadCount > 0 || _urgentWatchCount > 0)
            Material(
              color: const Color(0xFFFEF3C7),
              child: InkWell(
                onTap: _openNotifications,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Color(0xFFFDE68A))),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.notifications_active_rounded, color: Color(0xFFD97706), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _unreadCount > 0
                              ? '$_unreadCount new delivery alert(s) • Incomplete orders due within 2 days / reached'
                              : '$_urgentWatchCount incomplete order(s) due within 2 days / reached',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF78350F)),
                        ),
                      ),
                      const Text(
                        'View ->',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFB45309)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(child: pages[_tabIndex]),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppTheme.border)),
        ),
        child: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) => _setTab(idx),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
            NavigationDestination(icon: Icon(Icons.receipt_long_rounded), label: 'Orders'),
            NavigationDestination(icon: Icon(Icons.track_changes_rounded), label: 'Track'),
            NavigationDestination(icon: Icon(Icons.bar_chart_rounded), label: 'Reports'),
            NavigationDestination(icon: Icon(Icons.admin_panel_settings_rounded), label: 'Roles'),
          ],
        ),
      ),
    );
  }
}
