import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/pdf_service.dart';
import '../../widgets/process_steps_table.dart';
import '../../widgets/ui_kit.dart';
import '../shared/order_process_schedule_screen.dart';

class OwnerDashboardTab extends StatefulWidget {
  final void Function(int tabIndex, {String? ordersFilter}) onNavigateTab;
  const OwnerDashboardTab({super.key, required this.onNavigateTab});

  @override
  State<OwnerDashboardTab> createState() => _OwnerDashboardTabState();
}

class _OwnerDashboardTabState extends State<OwnerDashboardTab> {
  Map<String, dynamic>? _kpis;
  List<Map<String, dynamic>> _pendingOrders = [];
  List<Map<String, dynamic>> _dueReachedOrders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService.instance.get('/reports/summary'),
        ApiService.instance.get('/orders?pending_only=true'),
      ]);
      final rawPending = (results[1]['orders'] as List?) ?? [];
      final pendingList = rawPending.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      final reachedList = pendingList
          .where((o) => o['is_delivery_reached'] == true || o['is_delayed'] == true)
          .toList();

      setState(() {
        _kpis = Map<String, dynamic>.from(results[0]['kpis'] as Map);
        _pendingOrders = pendingList;
        _dueReachedOrders = reachedList;
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openOrderDetails(int orderId) async {
    try {
      final res = await ApiService.instance.get('/orders/$orderId');
      final order = Map<String, dynamic>.from(res['order'] as Map);
      if (!mounted) return;

      final prodMember = (order['assigned_production_user_name'] ?? '').toString().trim();
      final prodPlace = (order['production_place'] ?? '').toString().trim();
      final processSteps = (order['process_steps'] as List?) ?? [];
      final summary = order['process_summary'] is Map ? Map<String, dynamic>.from(order['process_summary'] as Map) : null;
      final doneSteps = int.tryParse('${summary?['done_count'] ?? order['process_done_count'] ?? 0}') ?? 0;
      final totalSteps = int.tryParse('${summary?['total_steps'] ?? order['process_total_steps'] ?? 31}') ?? 31;
      final redAlertCount = int.tryParse('${order['red_alert_count'] ?? summary?['red_alert_count'] ?? 0}') ?? 0;
      final redAlertSteps = (order['red_alert_steps'] as List?) ?? [];
      final stage = int.tryParse('${order['current_stage']}') ?? 1;

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(10)),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MouseRegion(
                    cursor: (order['ai_output_image_url'] ?? '').toString().isNotEmpty
                        ? SystemMouseCursors.click
                        : MouseCursor.defer,
                    child: GestureDetector(
                      onTap: (order['ai_output_image_url'] ?? '').toString().isNotEmpty
                          ? () => UiKit.showFullImagePopup(
                                ctx,
                                imageUrl: ApiService.instance.mediaUrl(order['ai_output_image_url'].toString()),
                                title: '${order['job_id']} • ${order['woodwork_category']}',
                                subtitle: '${order['wood_species']} • ${order['width_inches']}"×${order['height_inches']}"',
                              )
                          : null,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 78,
                          height: 112,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: (order['ai_output_image_url'] ?? '').toString().isNotEmpty
                              ? Image.network(
                                  ApiService.instance.mediaUrl(order['ai_output_image_url'].toString()),
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.door_front_door_rounded, size: 38),
                                )
                              : const Icon(Icons.door_front_door_rounded, size: 38),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(color: AppTheme.woodDark, borderRadius: BorderRadius.circular(8)),
                          child: Text('${order['job_id']}',
                              style: const TextStyle(color: AppTheme.brass, fontWeight: FontWeight.w800, fontSize: 12)),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.person_rounded, size: 15, color: AppTheme.woodPrimary),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text('${order['customer_name']}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            const Icon(Icons.phone_rounded, size: 14, color: AppTheme.info),
                            const SizedBox(width: 5),
                            Text('${order['customer_mobile']}', style: const TextStyle(fontSize: 12.5)),
                          ],
                        ),
                        if ((order['customer_address'] ?? '').toString().isNotEmpty)
                          Row(
                            children: [
                              const Icon(Icons.location_on_rounded, size: 14, color: AppTheme.textMuted),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text('${order['customer_address']}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  UiKit.iconChip(Icons.door_front_door_rounded, '${order['woodwork_category']}'),
                  UiKit.iconChip(Icons.forest_rounded, '${order['wood_species']}', color: AppTheme.woodAccent),
                  UiKit.iconChip(Icons.straighten_rounded, '${order['width_inches']}"×${order['height_inches']}"'),
                  UiKit.iconChip(Icons.calendar_today_rounded, 'Order Date: ${UiKit.formatDate(order['created_at'])}',
                      color: AppTheme.textMuted),
                  UiKit.iconChip(Icons.event_available_rounded, 'Delivery: ${order['expected_delivery_date'] ?? '-'}',
                      color: AppTheme.warning),
                  UiKit.iconChip(
                    UiKit.stageIcon(stage),
                    'Steps $doneSteps/$totalSteps • ${order['current_stage_name']}',
                    color: stage == 8 ? AppTheme.success : AppTheme.woodPrimary,
                  ),
                ],
              ),
              if (redAlertCount > 0) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.danger, width: 1.4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.notification_important_rounded, color: AppTheme.danger, size: 19),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'RED ALERT: $redAlertCount Process(es) Not Done Before 9:00 PM',
                              style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w900, fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ...redAlertSteps.take(4).map((rs) {
                        final m = rs is Map ? rs : const {};
                        return Text(
                          '• #${m['s_no']} ${m['process_name']} (Target: ${m['planning_date'] ?? m['planned_date_iso'] ?? '-'})',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF7F1D1D), fontWeight: FontWeight.w700),
                        );
                      }),
                    ],
                  ),
                ),
              ],
              if (order['has_blocker'] == 1) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.danger.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: AppTheme.danger),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('WORKSHOP BLOCKER: ${order['blocker_note']}',
                            style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              UiKit.sectionHeader(Icons.engineering_rounded, 'Production Assignment & Place'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: UiKit.specTile(
                      Icons.person_pin_rounded,
                      'Production Team Member',
                      prodMember.isNotEmpty ? prodMember : 'Unassigned',
                      iconColor: AppTheme.woodPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: UiKit.specTile(
                      Icons.location_city_rounded,
                      'Production Place',
                      prodPlace.isNotEmpty ? prodPlace : '-',
                      iconColor: AppTheme.info,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              UiKit.sectionHeader(Icons.picture_as_pdf_rounded, 'PDF Print'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => PdfService.printCustomerCopy(order, context: context),
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                      label: const Text('Customer Copy'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => PdfService.printWorkshopJobSheet(order, context: context),
                      icon: const Icon(Icons.print_rounded, size: 18),
                      label: const Text('Workshop Sheet'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              UiKit.sectionHeader(Icons.update_rounded, 'Latest Production Status'),
              const SizedBox(height: 10),
              LatestProcessStatusCard(order: order, steps: processSteps),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OrderProcessScheduleScreen(
                          orderId: orderId,
                          initialJobId: order['job_id']?.toString(),
                          editable: false,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.calendar_month_rounded, size: 17),
                  label: const Text('View Full Process Dates & Alerts'),
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Widget _orderPreviewCard(Map<String, dynamic> o, {required bool highlightDueReached}) {
    final stage = int.tryParse('${o['current_stage']}') ?? 1;
    final prodMember = (o['assigned_production_user_name'] ?? '').toString().trim();
    final prodPlace = (o['production_place'] ?? '').toString().trim();
    final custMobile = (o['customer_mobile'] ?? '').toString().trim();
    final orderDateText = UiKit.formatDate(o['created_at']);
    final lastProgressText = UiKit.formatDateTime(o['last_progress_at'] ?? o['updated_at']);
    final daysLeft = int.tryParse('${o['days_left']}') ?? 0;
    final redAlertCount = int.tryParse('${o['red_alert_count']}') ?? 0;
    final hasRed = highlightDueReached || redAlertCount > 0;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        final orderId = int.tryParse('${o['id']}');
        if (orderId != null) {
          _openOrderDetails(orderId);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: hasRed ? const Color(0xFFFFF5F5) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: redAlertCount > 0
                ? AppTheme.danger
                : (highlightDueReached ? AppTheme.danger.withValues(alpha: 0.45) : AppTheme.border),
            width: redAlertCount > 0 ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(color: AppTheme.woodDark.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 50,
                height: 68,
                padding: const EdgeInsets.all(2),
                color: Colors.white,
                child: (o['ai_output_image_url'] ?? '').toString().isNotEmpty
                    ? Image.network(
                        ApiService.instance.mediaUrl(o['ai_output_image_url'].toString()),
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.door_front_door_rounded, color: AppTheme.woodPrimary),
                      )
                    : const Icon(Icons.door_front_door_rounded, color: AppTheme.woodPrimary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('#${o['job_id']}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppTheme.woodDark)),
                      if (redAlertCount > 0) ...[
                        const SizedBox(width: 6),
                        UiKit.iconChip(
                          Icons.notification_important_rounded,
                          'RED ALERT ($redAlertCount)',
                          color: AppTheme.danger,
                        ),
                      ] else if (highlightDueReached) ...[
                        const SizedBox(width: 8),
                        UiKit.iconChip(
                          Icons.warning_amber_rounded,
                          daysLeft == 0 ? 'Reached Today' : 'Overdue ${daysLeft.abs()}d',
                          color: AppTheme.danger,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${o['customer_name']} • ${o['woodwork_category']} (${o['wood_species']})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textDark),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      UiKit.iconChip(
                        UiKit.stageIcon(stage),
                        'Steps ${o['process_done_count'] ?? 0}/${o['process_total_steps'] ?? 31} • ${o['current_stage_name']}',
                        color: stage >= 4 ? AppTheme.warning : AppTheme.info,
                      ),
                      UiKit.iconChip(
                        Icons.calendar_today_rounded,
                        'Order Date: $orderDateText',
                        color: AppTheme.textMuted,
                      ),
                      UiKit.iconChip(
                        Icons.event_available_rounded,
                        'Delivery: ${o['expected_delivery_date'] ?? '-'}',
                        color: highlightDueReached ? AppTheme.danger : AppTheme.woodPrimary,
                      ),
                      if (custMobile.isNotEmpty)
                        UiKit.iconChip(Icons.phone_rounded, custMobile, color: AppTheme.info),
                      UiKit.iconChip(Icons.update_rounded, 'Last Progress: $lastProgressText', color: AppTheme.woodAccent),
                      if (prodMember.isNotEmpty)
                        UiKit.iconChip(Icons.engineering_rounded, prodMember, color: AppTheme.woodPrimary),
                      if (prodPlace.isNotEmpty)
                        UiKit.iconChip(Icons.location_city_rounded, prodPlace, color: AppTheme.info),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final k = _kpis ?? {};
    final pendingCount = int.tryParse('${k['pending_orders'] ?? k['active_orders']}') ?? _pendingOrders.length;
    final dueReachedCount =
        int.tryParse('${k['delivery_reached_incomplete_orders'] ?? k['delayed_orders']}') ?? _dueReachedOrders.length;
    final dueSoonCount = int.tryParse('${k['due_soon_orders']}') ?? 0;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (dueReachedCount > 0 || dueSoonCount > 0)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: dueReachedCount > 0 ? const Color(0xFFFDECEC) : const Color(0xFFFFF5EB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: (dueReachedCount > 0 ? AppTheme.danger : AppTheme.warning).withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    dueReachedCount > 0 ? Icons.warning_amber_rounded : Icons.notifications_active_rounded,
                    color: dueReachedCount > 0 ? AppTheme.danger : AppTheme.warning,
                    size: 26,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dueReachedCount > 0
                              ? '$dueReachedCount Incomplete Order(s) Reached Delivery Date'
                              : '$dueSoonCount Order(s) Due Within 2 Days',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: dueReachedCount > 0 ? AppTheme.danger : AppTheme.woodDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${dueReachedCount > 0 ? "$dueSoonCount due within 2 days • " : ""}Tap to review incomplete deliveries',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => widget.onNavigateTab(1, ordersFilter: dueReachedCount > 0 ? 'due_reached' : 'pending'),
                    child: const Text('View', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),

          // KPI Cards Grid (No amount/revenue details shown)
          LayoutBuilder(
            builder: (ctx, constraints) {
              final cols = constraints.maxWidth > 700 ? 4 : 2;
              return GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisExtent: 132,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                children: [
                  _pastelTile(
                    icon: Icons.hourglass_bottom_rounded,
                    iconBg: const Color(0xFFFFF1E0),
                    iconColor: const Color(0xFFEA580C),
                    title: 'Pending Orders',
                    value: '$pendingCount',
                    onTap: () => widget.onNavigateTab(1, ordersFilter: 'pending'),
                  ),
                  _pastelTile(
                    icon: Icons.warning_amber_rounded,
                    iconBg: const Color(0xFFFDECEC),
                    iconColor: AppTheme.danger,
                    title: 'Delivery Reached',
                    value: '$dueReachedCount',
                    onTap: () => widget.onNavigateTab(1, ordersFilter: 'due_reached'),
                  ),
                  _pastelTile(
                    icon: Icons.verified_rounded,
                    iconBg: const Color(0xFFE7F7EE),
                    iconColor: const Color(0xFF16A34A),
                    title: 'Completed',
                    value: '${k['completed_orders'] ?? 0}',
                    onTap: () => widget.onNavigateTab(1, ordersFilter: 'completed'),
                  ),
                  _pastelTile(
                    icon: Icons.inventory_2_rounded,
                    iconBg: const Color(0xFFE8F1FD),
                    iconColor: const Color(0xFF2563EB),
                    title: 'Total Orders',
                    value: '${k['total_orders'] ?? 0}',
                    onTap: () => widget.onNavigateTab(1, ordersFilter: 'all'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),

          // Section 1: Delivery Date Reached (Not Completed)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: UiKit.sectionHeader(
                  Icons.warning_amber_rounded,
                  'Delivery Date Reached (Not Completed) (${_dueReachedOrders.length})',
                ),
              ),
              TextButton(
                onPressed: () => widget.onNavigateTab(1, ordersFilter: 'due_reached'),
                child: const Text('All ->', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_dueReachedOrders.isEmpty)
            UiKit.cardContainer(
              child: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: AppTheme.success),
                  SizedBox(width: 10),
                  Expanded(child: Text('No overdue or due-today incomplete orders right now.')),
                ],
              ),
            )
          else
            ..._dueReachedOrders.take(6).map((o) => _orderPreviewCard(o, highlightDueReached: true)),

          const SizedBox(height: 14),

          // Section 2: Pending Orders
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: UiKit.sectionHeader(
                  Icons.hourglass_bottom_rounded,
                  'Pending Orders (${_pendingOrders.length})',
                ),
              ),
              TextButton(
                onPressed: () => widget.onNavigateTab(1, ordersFilter: 'pending'),
                child: const Text('View All ->', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_pendingOrders.isEmpty)
            UiKit.cardContainer(child: const Center(child: Text('All orders are completed!')))
          else
            ..._pendingOrders.take(8).map((o) => _orderPreviewCard(o, highlightDueReached: o['is_delivery_reached'] == true)),
        ],
      ),
    );
  }

  Widget _pastelTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.border),
          boxShadow: [
            BoxShadow(color: AppTheme.woodDark.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, size: 22, color: iconColor),
            ),
            const SizedBox(height: 8),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted)),
            const SizedBox(height: 2),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.woodDark)),
          ],
        ),
      ),
    );
  }
}
