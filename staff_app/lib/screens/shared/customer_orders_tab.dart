import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/pdf_service.dart';
import '../../widgets/ui_kit.dart';
import '../sales/order_form_helpers.dart';
import 'order_process_schedule_screen.dart';

class CustomerOrdersTab extends StatefulWidget {
  final String initialFilter; // 'all' | 'pending' | 'due_reached' | 'red_alert' | 'completed'
  const CustomerOrdersTab({super.key, this.initialFilter = 'all'});

  @override
  State<CustomerOrdersTab> createState() => _CustomerOrdersTabState();
}

class _CustomerOrdersTabState extends State<CustomerOrdersTab> {
  final _searchCtrl = TextEditingController();
  late String _statusFilter;
  List<Map<String, dynamic>> _allOrders = [];
  List<Map<String, dynamic>> _orderFormFields = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialFilter;
    final cached = ApiService.instance.cachedMasterSettings;
    if (cached != null && cached['order_form_fields'] is List) {
      _orderFormFields = OrderFormHelpers.parseOrderFormFields(cached['order_form_fields']);
    }
    _load();
  }

  @override
  void didUpdateWidget(covariant CustomerOrdersTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFilter != widget.initialFilter && widget.initialFilter != _statusFilter) {
      _statusFilter = widget.initialFilter;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _isRedAlert(Map<String, dynamic> o) => (int.tryParse('${o['red_alert_count']}') ?? 0) > 0;
  bool _isPending(Map<String, dynamic> o) =>
      o['is_pending'] == true || (int.tryParse('${o['current_stage']}') ?? 1) < 8;
  bool _isDueReached(Map<String, dynamic> o) =>
      o['is_delivery_reached'] == true || o['is_delayed'] == true;
  bool _isCompleted(Map<String, dynamic> o) => (int.tryParse('${o['current_stage']}') ?? 1) == 8;

  List<Map<String, dynamic>> get _filteredOrders {
    switch (_statusFilter) {
      case 'red_alert':
        return _allOrders.where(_isRedAlert).toList();
      case 'pending':
        return _allOrders.where(_isPending).toList();
      case 'due_reached':
        return _allOrders.where(_isDueReached).toList();
      case 'completed':
        return _allOrders.where(_isCompleted).toList();
      default:
        return _allOrders;
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final q = _searchCtrl.text.trim();
      final qs = q.isNotEmpty ? '?search=${Uri.encodeQueryComponent(q)}' : '';

      final results = await Future.wait([
        ApiService.instance.get('/orders$qs'),
        ApiService.instance.getMasterSettings().catchError((_) => <String, dynamic>{}),
      ]);
      final res = results[0];
      final settingsRes = results[1];
      if (!mounted) return;
      final raw = (res['orders'] as List?) ?? [];
      final settings = (settingsRes['settings'] is Map)
          ? Map<String, dynamic>.from(settingsRes['settings'] as Map)
          : <String, dynamic>{};
      setState(() {
        _allOrders = raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        if (settings['order_form_fields'] is List) {
          _orderFormFields = OrderFormHelpers.parseOrderFormFields(settings['order_form_fields']);
        }
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openOrderActions(int orderId) async {
    try {
      final res = await ApiService.instance.get('/orders/$orderId');
      final order = Map<String, dynamic>.from(res['order'] as Map);
      if (!mounted) return;

      final prodMember = (order['assigned_production_user_name'] ?? '').toString().trim();
      final prodPlace = (order['production_place'] ?? '').toString().trim();
      final branchName = (order['branch_name'] ?? '').toString().trim();
      final jobSheetUrl = (order['job_sheet_url'] ?? '').toString().trim();
      final jobsList = OrderFormHelpers.normalizeOrderJobs(order);
      final orderCustomFields = OrderFormHelpers.extractCustomFieldsList(order['custom_fields']);
      final role = ApiService.instance.role.toLowerCase();
      final canUpdateJobStatus = ['admin', 'owner', 'production'].contains(role);
      final canSchedule = role == 'admin';
      final redAlertCount = int.tryParse('${order['red_alert_count']}') ?? 0;
      final redAlertSteps = (order['red_alert_steps'] as List?) ?? [];
      final plannedCount = int.tryParse('${order['process_planned_count']}') ?? 0;
      final schedNotifCount = ((order['scheduled_notifications'] as List?) ?? []).length;

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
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
                      if (branchName.isNotEmpty)
                        UiKit.iconChip(Icons.store_mall_directory_rounded, branchName, color: AppTheme.woodDark),
                      UiKit.iconChip(Icons.layers_rounded, '${jobsList.length} Job${jobsList.length > 1 ? 's' : ''}',
                          color: AppTheme.woodPrimary),
                      UiKit.iconChip(Icons.door_front_door_rounded, '${order['woodwork_category']}'),
                      UiKit.iconChip(Icons.forest_rounded, '${order['wood_species']}', color: AppTheme.woodAccent),
                      UiKit.iconChip(Icons.straighten_rounded, '${order['width_inches']}"×${order['height_inches']}"'),
                      UiKit.iconChip(Icons.calendar_today_rounded, 'Order Date: ${UiKit.formatDate(order['created_at'])}',
                          color: AppTheme.textMuted),
                      UiKit.iconChip(Icons.event_available_rounded, 'Delivery: ${order['expected_delivery_date']}',
                          color: AppTheme.warning),
                      UiKit.iconChip(
                        UiKit.stageIcon(int.tryParse('${order['current_stage']}') ?? 1),
                        'Stage ${order['current_stage']}/8 • ${order['current_stage_name']}',
                        color: (int.tryParse('${order['current_stage']}') ?? 1) == 8 ? AppTheme.success : AppTheme.woodPrimary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  UiKit.sectionHeader(Icons.layers_rounded, 'Order Jobs Breakdown (${jobsList.length})'),
                  const SizedBox(height: 8),
                  ...jobsList.asMap().entries.map((entry) {
                    final i = entry.key + 1;
                    final j = entry.value;
                    final jobItemId = int.tryParse('${j['id'] ?? ''}');
                    final jCustom = OrderFormHelpers.extractCustomFieldsList(j['custom_fields']);
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF6EE),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Job $i: ${j['woodwork_category']} • ${j['width_inches']}"×${j['height_inches']}" • Qty ${j['quantity'] ?? 1}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _JobStatusPicker(
                                initialStatus: (j['job_status'] ?? 'pending').toString(),
                                enabled: canUpdateJobStatus,
                                onChanged: (status) async {
                                  final result = await ApiService.instance.patch(
                                    '/production/jobs/$orderId/items/${jobItemId ?? 0}/status',
                                    {'status': status},
                                  );
                                  final updated = result['job'];
                                  if (updated is Map) {
                                    j['id'] = updated['id'] ?? jobItemId;
                                    j['job_status'] = (updated['job_status'] ?? status).toString();
                                  } else {
                                    j['job_status'] = status;
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Builder(builder: (_) {
                            final specLine = OrderFormHelpers.buildJobSpecSummary(
                              j,
                              fieldConfigs: _orderFormFields,
                            );
                            if (specLine.isEmpty) return const SizedBox.shrink();
                            return Text(
                              specLine,
                              style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                            );
                          }),
                          if (OrderFormHelpers.isFieldEnabled(_orderFormFields, 'carving_pattern') &&
                              (j['carving_pattern'] ?? '').toString().trim().isNotEmpty)
                            Text(
                              '${OrderFormHelpers.fieldLabel(_orderFormFields, 'carving_pattern', 'Carving')}: ${j['carving_pattern']}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          if (OrderFormHelpers.isFieldEnabled(_orderFormFields, 'hardware') &&
                              (j['hardware'] ?? '').toString().trim().isNotEmpty)
                            Text(
                              '${OrderFormHelpers.fieldLabel(_orderFormFields, 'hardware', 'Hardware')}: ${j['hardware']}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          if (jCustom.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: jCustom
                                    .map((cf) => UiKit.iconChip(Icons.label_outline_rounded, '${cf['label']}: ${cf['value']}',
                                        color: AppTheme.woodPrimary))
                                    .toList(),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  if (orderCustomFields.isNotEmpty) ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: orderCustomFields
                          .map((cf) => UiKit.iconChip(Icons.tune_rounded, '${cf['label']}: ${cf['value']}',
                              color: AppTheme.info))
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (jobSheetUrl.isNotEmpty) ...[
                    OutlinedButton.icon(
                      onPressed: () {
                        final full = ApiService.instance.mediaUrl(jobSheetUrl);
                        if (full.toLowerCase().endsWith('.pdf')) {
                          launchUrl(
                            Uri.parse(full),
                            mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
                            webOnlyWindowName: '_blank',
                          );
                        } else {
                          UiKit.showFullImagePopup(context, imageUrl: full, title: 'Uploaded Job Sheet');
                        }
                      },
                      icon: const Icon(Icons.description_rounded, size: 17),
                      label: const Text('View Uploaded Job Sheet'),
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (redAlertCount > 0) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.danger, width: 1.4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.notification_important_rounded, color: AppTheme.danger, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'RED ALERT: $redAlertCount Process(es) Not Done Before 9:00 PM',
                                  style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w900, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ...redAlertSteps.take(4).map((rs) {
                            final m = rs is Map ? rs : const {};
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Text(
                                '• #${m['s_no']} ${m['process_name']} (Target: ${m['planning_date'] ?? m['planned_date_iso'] ?? '-'})',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF7F1D1D), fontWeight: FontWeight.w700),
                              ),
                            );
                          }),
                          const SizedBox(height: 2),
                          const Text(
                            'This Red Alert remains active until Production marks the process Done.',
                            style: TextStyle(fontSize: 11, color: AppTheme.danger),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (canSchedule) ...[
                    // Process Dates & Notifications (Admin only)
                    UiKit.sectionHeader(
                      Icons.calendar_month_rounded,
                      'Process Dates & Notifications',
                      trailing: UiKit.iconChip(
                        Icons.event_note_rounded,
                        '$plannedCount/31 Set',
                        color: AppTheme.woodPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.woodPrimary),
                            onPressed: () async {
                              Navigator.pop(ctx);
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => OrderProcessScheduleScreen(
                                    orderId: orderId,
                                    initialJobId: order['job_id']?.toString(),
                                    editable: true,
                                    initialTab: 0,
                                  ),
                                ),
                              );
                              _load();
                            },
                            icon: const Icon(Icons.calendar_month_rounded, size: 17),
                            label: const Text('Set Process Dates'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              Navigator.pop(ctx);
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => OrderProcessScheduleScreen(
                                    orderId: orderId,
                                    initialJobId: order['job_id']?.toString(),
                                    editable: true,
                                    initialTab: 1,
                                  ),
                                ),
                              );
                              _load();
                            },
                            icon: const Icon(Icons.add_alert_rounded, size: 17),
                            label: Text(schedNotifCount > 0 ? 'Notify ($schedNotifCount)' : 'Create Alert'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ] else if (role != 'sales' && plannedCount > 0) ...[
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OrderProcessScheduleScreen(
                                orderId: orderId,
                                initialJobId: order['job_id']?.toString(),
                                editable: false,
                                initialTab: 0,
                              ),
                            ),
                          );
                          _load();
                        },
                        icon: const Icon(Icons.calendar_month_rounded, size: 17),
                        label: Text('View Process Dates & Alerts ($plannedCount Set)'),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Production Team Member & Place (Read-only display)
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

                  UiKit.sectionHeader(Icons.picture_as_pdf_rounded, 'PDF Print & Dispatch'),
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
                  if (order['is_dispatched'] != 1) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
                        onPressed: () async {
                          await ApiService.instance.post('/orders/${order['id']}/dispatch', {});
                          if (ctx.mounted) Navigator.pop(ctx);
                          _load();
                        },
                        icon: const Icon(Icons.send_rounded),
                        label: const Text('Send to Production Team'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Widget _softPill({
    IconData? icon,
    required String text,
    Color bg = const Color(0xFFF1F5F9),
    Color fg = const Color(0xFF334155),
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w700, color: fg),
            ),
          ),
        ],
      ),
    );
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
          child: Icon(icon, size: 15, color: iconColor ?? const Color(0xFF475569)),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: AppTheme.textMuted, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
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

  Widget _filterChip(String key, String label, int count) {
    final selected = _statusFilter == key;
    final isAlertKey = key == 'red_alert' || key == 'due_reached';
    final selectedBg = isAlertKey ? const Color(0xFFFEE2E2) : AppTheme.softBlueBg;
    final selectedFg = isAlertKey ? const Color(0xFFB91C1C) : const Color(0xFF1D4ED8);
    final selectedBorder = isAlertKey ? const Color(0xFFFECACA) : const Color(0xFFBFDBFE);

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => _statusFilter = key),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? selectedBg : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? selectedBorder : AppTheme.border),
          ),
          alignment: Alignment.center,
          child: Text(
            '$label ($count)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? selectedFg : const Color(0xFF475569),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allCount = _allOrders.length;
    final redCount = _allOrders.where(_isRedAlert).length;
    final pendingCount = _allOrders.where(_isPending).length;
    final dueReachedCount = _allOrders.where(_isDueReached).length;
    final completedCount = _allOrders.where(_isCompleted).length;
    final orders = _filteredOrders;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => _load(),
                  decoration: InputDecoration(
                    hintText: 'Search Job ID, customer, mobile, place...',
                    hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13.5),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textMuted),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppTheme.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppTheme.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppTheme.info, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 46,
                height: 46,
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.softBlueBg,
                    foregroundColor: AppTheme.info,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                  onPressed: _load,
                  icon: const Icon(Icons.search_rounded, size: 22),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            children: [
              _filterChip('all', 'All Orders', allCount),
              _filterChip('red_alert', 'Red Alert', redCount),
              _filterChip('pending', 'Pending', pendingCount),
              _filterChip('due_reached', 'Delivery Reached', dueReachedCount),
              _filterChip('completed', 'Completed', completedCount),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : orders.isEmpty
                  ? const Center(child: Text('No orders match this filter.'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                        itemCount: orders.length,
                        itemBuilder: (_, i) {
                          final o = orders[i];
                          final stage = int.tryParse('${o['current_stage']}') ?? 1;
                          final isReached = o['is_delivery_reached'] == true || o['is_delayed'] == true;
                          final isDueSoon = o['is_due_soon'] == true;
                          final redAlertCount = int.tryParse('${o['red_alert_count']}') ?? 0;
                          final redSteps = (o['red_alert_steps'] as List?) ?? [];
                          final plannedCount = int.tryParse('${o['process_planned_count']}') ?? 0;
                          final dueTodayCount = int.tryParse('${o['due_today_count']}') ?? 0;
                          final prodMember = (o['assigned_production_user_name'] ?? '').toString().trim();
                          final prodPlace = (o['production_place'] ?? '').toString().trim();
                          final orderDateText = UiKit.formatDate(o['created_at']);
                          final lastProgressText = UiKit.formatDateTime(o['last_progress_at'] ?? o['updated_at']);
                          final daysLeft = int.tryParse('${o['days_left']}') ?? 0;
                          final hasRedAlert = redAlertCount > 0;
                          final firstRedStep = redSteps.isNotEmpty && redSteps.first is Map ? redSteps.first as Map : null;

                          return InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _openOrderActions(o['id'] as int),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppTheme.border),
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
                                  if (hasRedAlert) ...[
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                      margin: const EdgeInsets.only(bottom: 12),
                                      decoration: BoxDecoration(
                                        color: AppTheme.crimsonBanner,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.notification_important_rounded, color: Colors.white, size: 16),
                                          const SizedBox(width: 7),
                                          Expanded(
                                            child: Text(
                                              firstRedStep != null
                                                  ? 'RED ALERT ($redAlertCount) • #${firstRedStep['s_no']} ${firstRedStep['process_name']} not done by 9 PM'
                                                  : 'RED ALERT • $redAlertCount overdue process(es) not done by 9 PM',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          width: 56,
                                          height: 80,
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
                                                      const Icon(Icons.door_front_door_rounded, size: 30, color: AppTheme.woodPrimary),
                                                )
                                              : const Icon(Icons.door_front_door_rounded, size: 30, color: AppTheme.woodPrimary),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFF27272A),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Text(
                                                    '#${o['job_id']}',
                                                    style: const TextStyle(
                                                      color: Color(0xFFFDE68A),
                                                      fontWeight: FontWeight.w800,
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                if (isReached)
                                                  _softPill(
                                                    icon: Icons.warning_amber_rounded,
                                                    text: daysLeft == 0 ? 'Due Today' : 'Overdue ${daysLeft.abs()}d',
                                                    bg: const Color(0xFFFEE2E2),
                                                    fg: const Color(0xFFB91C1C),
                                                  )
                                                else if (isDueSoon)
                                                  _softPill(
                                                    icon: Icons.schedule_rounded,
                                                    text: 'Due in ${daysLeft}d',
                                                    bg: const Color(0xFFFEF3C7),
                                                    fg: const Color(0xFFB45309),
                                                  ),
                                                const Spacer(),
                                                const Icon(Icons.picture_as_pdf_rounded, size: 19, color: Color(0xFF475569)),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              '${o['customer_name']}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 15,
                                                color: AppTheme.textDark,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 5,
                                              children: [
                                                if ((o['branch_name'] ?? '').toString().isNotEmpty)
                                                  _softPill(
                                                    icon: Icons.store_mall_directory_rounded,
                                                    text: '${o['branch_name']}',
                                                    bg: const Color(0xFFF1F5F9),
                                                    fg: AppTheme.textDark,
                                                  ),
                                                if ((int.tryParse('${o['job_count'] ?? 1}') ?? 1) > 1)
                                                  _softPill(
                                                    icon: Icons.layers_rounded,
                                                    text: '${o['job_count']} Jobs',
                                                    bg: AppTheme.softBlueBg,
                                                    fg: AppTheme.info,
                                                  ),
                                                _softPill(
                                                  icon: Icons.phone_rounded,
                                                  text: '${o['customer_mobile']}',
                                                  bg: const Color(0xFFDBEAFE),
                                                  fg: const Color(0xFF1D4ED8),
                                                ),
                                                _softPill(
                                                  icon: Icons.forest_rounded,
                                                  text: '${o['wood_species']}',
                                                  bg: const Color(0xFFF1EFEA),
                                                  fg: const Color(0xFF44403C),
                                                ),
                                                _softPill(
                                                  icon: UiKit.stageIcon(stage),
                                                  text: '${o['current_stage_name']}',
                                                  bg: stage == 8 ? const Color(0xFFDCFCE7) : const Color(0xFFF1EFEA),
                                                  fg: stage == 8 ? const Color(0xFF15803D) : const Color(0xFF44403C),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  const Divider(height: 1, color: AppTheme.border),
                                  const SizedBox(height: 10),
                                  // Structured 2x2 Bottom Metadata Grid
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: _softPill(
                                            icon: Icons.engineering_rounded,
                                            text: prodMember.isNotEmpty ? 'Prod: $prodMember' : 'Unassigned',
                                            bg: const Color(0xFFEAF0F6),
                                            fg: const Color(0xFF334155),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _metaCell(
                                          icon: Icons.calendar_today_rounded,
                                          label: 'Order Date:',
                                          value: orderDateText,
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
                                          icon: Icons.event_available_rounded,
                                          label: 'Delivery:',
                                          value: '${o['expected_delivery_date'] ?? '-'}',
                                          iconColor: isReached ? AppTheme.danger : const Color(0xFF475569),
                                          valueColor: isReached ? AppTheme.danger : AppTheme.textDark,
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
                                  if (plannedCount > 0 || prodPlace.isNotEmpty || (dueTodayCount > 0 && !hasRedAlert)) ...[
                                    const SizedBox(height: 9),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        if (plannedCount > 0)
                                          _softPill(
                                            icon: Icons.calendar_month_rounded,
                                            text: 'Dates Set: $plannedCount/31',
                                            bg: const Color(0xFFEAF0F6),
                                            fg: const Color(0xFF334155),
                                          ),
                                        if (prodPlace.isNotEmpty)
                                          _softPill(
                                            icon: Icons.location_city_rounded,
                                            text: prodPlace,
                                            bg: AppTheme.softBlueBg,
                                            fg: const Color(0xFF1D4ED8),
                                          ),
                                        if (dueTodayCount > 0 && !hasRedAlert)
                                          _softPill(
                                            icon: Icons.schedule_rounded,
                                            text: '$dueTodayCount Due Today (<9 PM)',
                                            bg: const Color(0xFFFEF3C7),
                                            fg: const Color(0xFFB45309),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}

class _JobStatusPicker extends StatefulWidget {
  final String initialStatus;
  final bool enabled;
  final Future<void> Function(String status) onChanged;

  const _JobStatusPicker({
    required this.initialStatus,
    required this.enabled,
    required this.onChanged,
  });

  @override
  State<_JobStatusPicker> createState() => _JobStatusPickerState();
}

class _JobStatusPickerState extends State<_JobStatusPicker> {
  late String _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _status = _normalizeStatus(widget.initialStatus);
  }

  @override
  void didUpdateWidget(covariant _JobStatusPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStatus != widget.initialStatus) {
      _status = _normalizeStatus(widget.initialStatus);
    }
  }

  String _normalizeStatus(String value) => value == 'completed' ? 'completed' : 'pending';

  @override
  Widget build(BuildContext context) {
    final isComplete = _status == 'completed';
    final color = isComplete ? AppTheme.success : AppTheme.warning;

    if (!widget.enabled) {
      return UiKit.iconChip(
        isComplete ? Icons.check_circle_rounded : Icons.hourglass_bottom_rounded,
        isComplete ? 'Complete' : 'Pending',
        color: color,
      );
    }

    return DropdownButton<String>(
      value: _status,
      isDense: true,
      underline: const SizedBox.shrink(),
      borderRadius: BorderRadius.circular(10),
      icon: Icon(Icons.arrow_drop_down_rounded, color: color),
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800),
      items: const [
        DropdownMenuItem(value: 'pending', child: Text('Pending')),
        DropdownMenuItem(value: 'completed', child: Text('Complete')),
      ],
      onChanged: _saving
          ? null
          : (nextStatus) async {
              if (nextStatus == null || nextStatus == _status) return;
              final previousStatus = _status;
              setState(() {
                _status = nextStatus;
                _saving = true;
              });
              final messenger = ScaffoldMessenger.of(context);
              try {
                await widget.onChanged(nextStatus);
                if (!mounted) return;
              } catch (error) {
                if (mounted) {
                  setState(() => _status = previousStatus);
                  messenger.showSnackBar(
                    SnackBar(content: Text('Could not update job status: $error')),
                  );
                }
              } finally {
                if (mounted) setState(() => _saving = false);
              }
            },
    );
  }
}
