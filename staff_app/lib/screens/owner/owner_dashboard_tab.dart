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

  Widget _metaCell({
    required IconData icon,
    required String label,
    required String value,
    Color? iconColor,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15.5, color: iconColor ?? const Color(0xFF475569)),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.8,
                  fontWeight: FontWeight.w700,
                  color: valueColor ?? AppTheme.textDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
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
    final isCompleted = stage == 8;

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
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: highlightDueReached && redAlertCount == 0
                ? AppTheme.danger.withValues(alpha: 0.35)
                : AppTheme.border,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.045),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Door Thumbnail cleanly aligned beside Order Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 54,
                    height: 70,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.border),
                    ),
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
                      Wrap(
                        spacing: 7,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '#${o['job_id']}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: AppTheme.textDark,
                            ),
                          ),
                          if (redAlertCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                              decoration: BoxDecoration(
                                color: AppTheme.crimsonBanner,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.notification_important_rounded, color: Colors.white, size: 12.5),
                                  const SizedBox(width: 4),
                                  Text(
                                    'RED ALERT ($redAlertCount)',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (highlightDueReached)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                              decoration: BoxDecoration(
                                color: AppTheme.danger,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 12.5),
                                  const SizedBox(width: 4),
                                  Text(
                                    daysLeft == 0 ? 'Reached Today' : 'Overdue ${daysLeft.abs()}d',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${o['customer_name']} • ${o['woodwork_category']} (${o['wood_species']})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 7),
                      // High-Contrast Stage Progress Pill
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isCompleted ? AppTheme.success : AppTheme.info,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(UiKit.stageIcon(stage), size: 13.5, color: Colors.white),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'Steps ${o['process_done_count'] ?? 0}/${o['process_total_steps'] ?? 31} • ${o['current_stage_name']}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.2,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            const Divider(height: 1, color: AppTheme.border),
            const SizedBox(height: 10),
            // Clean 2x2 Metadata Grid
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _metaCell(
                    icon: Icons.calendar_today_rounded,
                    label: 'Order Date:',
                    value: orderDateText,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _metaCell(
                    icon: Icons.event_available_rounded,
                    label: 'Delivery:',
                    value: '${o['expected_delivery_date'] ?? '-'}',
                    iconColor: highlightDueReached ? AppTheme.danger : const Color(0xFF475569),
                    valueColor: highlightDueReached ? AppTheme.danger : AppTheme.textDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _metaCell(
                    icon: Icons.phone_rounded,
                    label: 'Phone:',
                    value: custMobile.isNotEmpty ? custMobile : '-',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _metaCell(
                    icon: Icons.schedule_rounded,
                    label: 'Last Progress:',
                    value: lastProgressText,
                  ),
                ),
              ],
            ),
            if (prodMember.isNotEmpty || prodPlace.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.end,
                  children: [
                    if (prodPlace.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.softBlueBg.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          prodPlace,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.info,
                          ),
                        ),
                      ),
                    if (prodMember.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8EEF6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          prodMember,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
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
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
        children: [
          if (dueReachedCount > 0 || dueSoonCount > 0)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: dueReachedCount > 0 ? const Color(0xFFFEF2F2) : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: (dueReachedCount > 0 ? AppTheme.danger : AppTheme.warning).withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    dueReachedCount > 0 ? Icons.warning_amber_rounded : Icons.notifications_active_rounded,
                    color: dueReachedCount > 0 ? AppTheme.danger : AppTheme.warning,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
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
                            fontSize: 12.5,
                            color: dueReachedCount > 0 ? AppTheme.danger : AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '${dueReachedCount > 0 ? "$dueSoonCount due within 2 days • " : ""}Tap to review incomplete deliveries',
                          style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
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

          // Compact 4-Column Soft-Tinted KPI Strip (Single Horizontal Row)
          Row(
            children: [
              Expanded(
                child: _pastelTile(
                  icon: Icons.hourglass_bottom_rounded,
                  cardBg: const Color(0xFFFFF7ED),
                  borderColor: const Color(0xFFFED7AA),
                  iconBg: const Color(0xFFFFEDD5),
                  iconColor: const Color(0xFFD97706),
                  title: 'Pending\nOrders',
                  value: '$pendingCount',
                  onTap: () => widget.onNavigateTab(1, ordersFilter: 'pending'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _pastelTile(
                  icon: Icons.warning_amber_rounded,
                  cardBg: const Color(0xFFFEF2F2),
                  borderColor: const Color(0xFFFECACA),
                  iconBg: const Color(0xFFFEE2E2),
                  iconColor: const Color(0xFFDC2626),
                  title: 'Delivery\nReached',
                  value: '$dueReachedCount',
                  onTap: () => widget.onNavigateTab(1, ordersFilter: 'due_reached'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _pastelTile(
                  icon: Icons.verified_rounded,
                  cardBg: const Color(0xFFF0FDF4),
                  borderColor: const Color(0xFFBBF7D0),
                  iconBg: const Color(0xFFDCFCE7),
                  iconColor: const Color(0xFF16A34A),
                  title: 'Completed',
                  value: '${k['completed_orders'] ?? 0}',
                  onTap: () => widget.onNavigateTab(1, ordersFilter: 'completed'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _pastelTile(
                  icon: Icons.inventory_2_rounded,
                  cardBg: const Color(0xFFEFF6FF),
                  borderColor: const Color(0xFFBFDBFE),
                  iconBg: const Color(0xFFDBEAFE),
                  iconColor: const Color(0xFF2563EB),
                  title: 'Total\nOrders',
                  value: '${k['total_orders'] ?? 0}',
                  onTap: () => widget.onNavigateTab(1, ordersFilter: 'all'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Section 1: Delivery Date Reached (Not Completed)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: UiKit.sectionHeader(
                  Icons.warning_amber_rounded,
                  'Delivery Date Reached (Not Completed) (${_dueReachedOrders.length})',
                  iconBg: const Color(0xFF92400E),
                  iconColor: Colors.white,
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => widget.onNavigateTab(1, ordersFilter: 'due_reached'),
                child: const Text(
                  'All ->',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: Color(0xFF475569)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          if (_dueReachedOrders.isEmpty)
            UiKit.cardContainer(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No overdue or due-today incomplete orders right now.',
                      style: TextStyle(fontSize: 12.5, color: AppTheme.textDark, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            )
          else
            ..._dueReachedOrders.take(6).map((o) => _orderPreviewCard(o, highlightDueReached: true)),

          const SizedBox(height: 6),

          // Section 2: Pending Orders
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: UiKit.sectionHeader(
                  Icons.hourglass_bottom_rounded,
                  'Pending Orders (${_pendingOrders.length})',
                  iconBg: const Color(0xFFFFEDD5),
                  iconColor: const Color(0xFFD97706),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => widget.onNavigateTab(1, ordersFilter: 'pending'),
                child: const Text(
                  'View All ->',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: Color(0xFF475569)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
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
    required Color cardBg,
    required Color borderColor,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 104),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor.withValues(alpha: 0.75)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, size: 16.5, color: iconColor),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 9.8,
                height: 1.12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w900,
                color: AppTheme.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
