import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/notifications_service.dart';
import '../../widgets/ui_kit.dart';
import '../login_screen.dart';
import '../shared/customer_orders_tab.dart';
import '../shared/live_production_tracker_tab.dart';
import '../shared/notifications_screen.dart';
import 'ai_combiner_tab.dart';
import 'design_catalog_tab.dart';

class SalesHomeScreen extends StatefulWidget {
  const SalesHomeScreen({super.key});

  @override
  State<SalesHomeScreen> createState() => _SalesHomeScreenState();
}

class _SalesHomeScreenState extends State<SalesHomeScreen> {
  int _tabIndex = 0;
  String _ordersFilter = 'all';
  int _unreadCount = 0;
  int _redAlertCount = 0;
  int _redAlertOrderCount = 0;
  Timer? _notifTimer;

  static const _titles = [
    'Design Catalog',
    'AI Design Combiner',
    'Orders & PDF Print',
    'Live Production Track',
  ];

  @override
  void initState() {
    super.initState();
    _refreshNotifications();
    _notifTimer = Timer.periodic(const Duration(seconds: 30), (_) => _refreshNotifications());
  }

  @override
  void dispose() {
    _notifTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshNotifications() async {
    try {
      final feed = await NotificationsService.instance.fetchNotifications();
      if (!mounted) return;
      setState(() {
        _unreadCount = feed.unreadCount;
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
            final baseType = (n['base_type'] ?? n['type'] ?? '').toString();
            final isRed = baseType.startsWith('process_red_alert');
            _setTab(2, ordersFilter: isRed ? 'red_alert' : 'all');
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
      const DesignCatalogTab(),
      const AiCombinerTab(),
      CustomerOrdersTab(initialFilter: _ordersFilter),
      const LiveProductionTrackerTab(),
    ];

    return Scaffold(
      appBar: AppBar(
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
                  Text(_titles[_tabIndex],
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppTheme.textDark)),
                  Text('Sales Team • ${ApiService.instance.user?['name'] ?? ''}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppTheme.textMuted, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          UiKit.notificationBellButton(unreadCount: _unreadCount, onPressed: _openNotifications),
          IconButton(tooltip: 'Logout', onPressed: _logout, icon: const Icon(Icons.logout_rounded)),
        ],
      ),
      body: Column(
        children: [
          if (_redAlertCount > 0)
            Material(
              color: AppTheme.danger,
              child: InkWell(
                onTap: () => _setTab(2, ordersFilter: 'red_alert'),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.notification_important_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'RED ALERT: $_redAlertCount process(es) across $_redAlertOrderCount order(s) not done by 9:00 PM!',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text('View ->',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white)),
                    ],
                  ),
                ),
              ),
            )
          else if (_unreadCount > 0)
            Material(
              color: const Color(0xFFFFF4E5),
              child: InkWell(
                onTap: _openNotifications,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppTheme.warning.withValues(alpha: 0.4))),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.notifications_active_rounded, color: AppTheme.danger, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$_unreadCount unread process alert(s)',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.woodDark),
                        ),
                      ),
                      const Text('View ->',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.danger)),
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
            NavigationDestination(icon: Icon(Icons.grid_view), label: 'Catalog'),
            NavigationDestination(icon: Icon(Icons.auto_awesome), label: 'AI Mix'),
            NavigationDestination(icon: Icon(Icons.picture_as_pdf), label: 'Orders'),
            NavigationDestination(icon: Icon(Icons.track_changes), label: 'Track'),
          ],
        ),
      ),
    );
  }
}
