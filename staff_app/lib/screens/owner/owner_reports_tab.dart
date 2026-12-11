import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/pdf_service.dart';
import '../../widgets/process_steps_table.dart';
import '../../widgets/ui_kit.dart';
import '../shared/orders_report_table_tab.dart';

class OwnerReportsTab extends StatefulWidget {
  const OwnerReportsTab({super.key});

  @override
  State<OwnerReportsTab> createState() => _OwnerReportsTabState();
}

class _OwnerReportsTabState extends State<OwnerReportsTab> {
  Map<String, dynamic>? _report;
  bool _loading = true;
  bool _showOrderTable = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.instance.get('/reports/summary');
      setState(() => _report = data);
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
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _openFilteredOrdersModal({
    required String title,
    required IconData icon,
    required String query,
    required bool Function(Map<String, dynamic> order) filterFn,
  }) async {
    try {
      final res = await ApiService.instance.get('/orders$query');
      if (!mounted) return;
      final raw = (res['orders'] as List?) ?? [];
      final matching = raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where(filterFn)
          .toList();

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.45,
          maxChildSize: 0.94,
          builder: (_, scrollCtrl) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                child: Column(
                  children: [
                    Container(
                      width: 44,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(10)),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: UiKit.sectionHeader(
                            icon,
                            '$title (${matching.length} ${matching.length == 1 ? 'job' : 'jobs'})',
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: matching.isEmpty
                    ? const Center(child: Text('No matching orders found.'))
                    : ListView.builder(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.all(14),
                        itemCount: matching.length,
                        itemBuilder: (_, idx) {
                          final o = matching[idx];
                          final stage = int.tryParse('${o['current_stage']}') ?? 1;
                          final prodMember = (o['assigned_production_user_name'] ?? '').toString().trim();
                          final prodPlace = (o['production_place'] ?? '').toString().trim();
                          final custMobile = (o['customer_mobile'] ?? '').toString().trim();
                          final orderDateText = UiKit.formatDate(o['created_at']);
                          final lastProgressText = UiKit.formatDateTime(o['last_progress_at'] ?? o['updated_at']);

                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              final oid = int.tryParse('${o['id']}');
                              if (oid != null) _openOrderDetails(oid);
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppTheme.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.woodDark.withValues(alpha: 0.04),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                            Text(
                                              '#${o['job_id']}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14,
                                                color: AppTheme.woodDark,
                                              ),
                                            ),
                                            const Spacer(),
                                            const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Colors.black38),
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
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 5,
                                          children: [
                                            UiKit.iconChip(
                                              UiKit.stageIcon(stage),
                                              'Steps ${o['process_done_count'] ?? 0}/${o['process_total_steps'] ?? 31} • ${o['current_stage_name']}',
                                              color: stage == 8 ? AppTheme.success : AppTheme.info,
                                            ),
                                            UiKit.iconChip(
                                              Icons.calendar_today_rounded,
                                              'Order Date: $orderDateText',
                                              color: AppTheme.textMuted,
                                            ),
                                            UiKit.iconChip(
                                              Icons.event_available_rounded,
                                              'Delivery: ${o['expected_delivery_date'] ?? '-'}',
                                              color: AppTheme.woodPrimary,
                                            ),
                                            if (custMobile.isNotEmpty)
                                              UiKit.iconChip(Icons.phone_rounded, custMobile, color: AppTheme.info),
                                            UiKit.iconChip(
                                              Icons.update_rounded,
                                              'Last Progress: $lastProgressText',
                                              color: AppTheme.woodAccent,
                                            ),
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
                        },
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

  Widget _kpiCard(IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(color: AppTheme.woodDark.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 17, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: color)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final switcher = Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: Row(
        children: [
          ChoiceChip(
            avatar: const Icon(Icons.bar_chart_rounded, size: 16),
            label: const Text('Analytics Summary'),
            selected: !_showOrderTable,
            selectedColor: AppTheme.woodPrimary,
            labelStyle: TextStyle(
              color: !_showOrderTable ? Colors.white : AppTheme.woodDark,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
            onSelected: (_) => setState(() => _showOrderTable = false),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            avatar: const Icon(Icons.table_chart_rounded, size: 16),
            label: const Text('Order Table & Excel'),
            selected: _showOrderTable,
            selectedColor: AppTheme.woodPrimary,
            labelStyle: TextStyle(
              color: _showOrderTable ? Colors.white : AppTheme.woodDark,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
            onSelected: (_) => setState(() => _showOrderTable = true),
          ),
        ],
      ),
    );

    if (_showOrderTable) {
      return Column(
        children: [
          switcher,
          const Divider(height: 1),
          Expanded(
            child: OrdersReportTableTab(
              isProductionWorkshop: false,
              onOpenOrder: (o) {
                final oid = int.tryParse('${o['id']}');
                if (oid != null) _openOrderDetails(oid);
              },
            ),
          ),
        ],
      );
    }

    if (_loading) {
      return Column(
        children: [
          switcher,
          const Divider(height: 1),
          const Expanded(child: Center(child: CircularProgressIndicator())),
        ],
      );
    }
    if (_report == null) {
      return Column(
        children: [
          switcher,
          const Divider(height: 1),
          Expanded(child: Center(child: ElevatedButton(onPressed: _load, child: const Text('Retry')))),
        ],
      );
    }

    final kpis = Map<String, dynamic>.from(_report!['kpis'] as Map);
    final byStage = (_report!['by_stage'] as List?) ?? [];
    final byWood = (_report!['by_wood'] as List?) ?? [];
    final maxStage = byStage.fold<int>(
        1, (m, e) => (int.tryParse('${e['count']}') ?? 1) > m ? (int.tryParse('${e['count']}') ?? 1) : m);

    return Column(
      children: [
        switcher,
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          LayoutBuilder(
            builder: (ctx, constraints) {
              final cols = constraints.maxWidth > 720 ? 4 : 2;
              return GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisExtent: 108,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                children: [
                  _kpiCard(Icons.inventory_2_rounded, 'Total Orders', '${kpis['total_orders'] ?? 0}', AppTheme.woodDark),
                  _kpiCard(Icons.hourglass_bottom_rounded, 'Pending Orders',
                      '${kpis['pending_orders'] ?? kpis['active_orders'] ?? 0}', AppTheme.warning),
                  _kpiCard(Icons.warning_amber_rounded, 'Delivery Reached',
                      '${kpis['delivery_reached_incomplete_orders'] ?? kpis['delayed_orders'] ?? 0}', AppTheme.danger),
                  _kpiCard(Icons.verified_rounded, 'Completed', '${kpis['completed_orders'] ?? 0}', AppTheme.success),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          UiKit.cardContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiKit.sectionHeader(Icons.timeline_rounded, 'Orders by Production Stage'),
                const SizedBox(height: 14),
                if (byStage.isEmpty) const Text('No orders yet.'),
                ...byStage.map((s) {
                  final stNum = int.tryParse('${s['stage_number']}') ?? 1;
                  final stName = (s['stage_name'] ?? '').toString().trim();
                  final cnt = int.tryParse('${s['count']}') ?? 0;
                  final jobLabel = '$cnt ${cnt == 1 ? 'job' : 'jobs'}';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _openFilteredOrdersModal(
                        title: '$stNum. $stName',
                        icon: UiKit.stageIcon(stNum),
                        query: '?stage=$stNum',
                        filterFn: (o) => (o['current_stage_name'] ?? '').toString().trim() == stName,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(UiKit.stageIcon(stNum), size: 16, color: AppTheme.woodPrimary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text('$stNum. $stName',
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                ),
                                UiKit.iconChip(Icons.work_outline_rounded, jobLabel),
                                const SizedBox(width: 4),
                                const Icon(Icons.chevron_right_rounded, size: 18, color: AppTheme.textMuted),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: cnt / maxStage,
                                minHeight: 7,
                                color: AppTheme.woodPrimary,
                                backgroundColor: AppTheme.bg,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          UiKit.cardContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiKit.sectionHeader(Icons.forest_rounded, 'Orders by Wood Species'),
                const SizedBox(height: 12),
                if (byWood.isEmpty) const Text('No wood data yet.'),
                ...byWood.map((w) {
                  final woodName = (w['wood_species'] ?? '').toString().trim();
                  final cnt = int.tryParse('${w['order_count'] ?? 0}') ?? 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _openFilteredOrdersModal(
                        title: woodName,
                        icon: Icons.forest_rounded,
                        query: '',
                        filterFn: (o) => (o['wood_species'] ?? '').toString().trim() == woodName,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: AppTheme.bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.woodAccent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.forest_rounded, size: 17, color: AppTheme.woodPrimary),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(woodName, style: const TextStyle(fontWeight: FontWeight.w800)),
                                  Text('${w['pending_count'] ?? 0} pending • ${w['completed_count'] ?? 0} completed',
                                      style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted)),
                                ],
                              ),
                            ),
                            UiKit.iconChip(Icons.inventory_2_rounded, '$cnt ${cnt == 1 ? 'order' : 'orders'}'),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right_rounded, size: 18, color: AppTheme.textMuted),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    ),
    ),
    ],
    );
  }
}
