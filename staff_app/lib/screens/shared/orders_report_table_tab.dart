import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../services/api_service.dart';
import '../../widgets/ui_kit.dart';
import '../production/production_job_detail_screen.dart';

class OrdersReportTableTab extends StatefulWidget {
  final bool isProductionWorkshop;
  final void Function(Map<String, dynamic> order)? onOpenOrder;

  const OrdersReportTableTab({
    super.key,
    this.isProductionWorkshop = false,
    this.onOpenOrder,
  });

  @override
  State<OrdersReportTableTab> createState() => _OrdersReportTableTabState();
}

class _OrdersReportTableTabState extends State<OrdersReportTableTab> {
  final _searchCtrl = TextEditingController();
  String _dateField = 'created_at'; // created_at | expected_delivery_date
  DateTime? _fromDate;
  DateTime? _toDate;
  String _statusFilter = 'all'; // all | pending | red_alert | completed
  bool _loading = true;
  bool _exporting = false;
  List<Map<String, dynamic>> _orders = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _buildQueryParams() {
    final qp = <String>[
      'date_field=$_dateField',
      'filter=$_statusFilter',
    ];
    if (_fromDate != null) {
      qp.add('from_date=${DateFormat('yyyy-MM-dd').format(_fromDate!)}');
    }
    if (_toDate != null) {
      qp.add('to_date=${DateFormat('yyyy-MM-dd').format(_toDate!)}');
    }
    final q = _searchCtrl.text.trim();
    if (q.isNotEmpty) {
      qp.add('search=${Uri.encodeQueryComponent(q)}');
    }
    return qp.join('&');
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.get('/reports/orders?${_buildQueryParams()}');
      final raw = (res['orders'] as List?) ?? [];
      if (!mounted) return;
      setState(() {
        _orders = raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _exportExcel() async {
    setState(() => _exporting = true);
    try {
      final bytes = await ApiService.instance.getBytes('/reports/export/excel?${_buildQueryParams()}');
      final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Save Orders Excel Report',
        fileName: 'woodcraft-orders-report-$dateStr.xlsx',
        bytes: bytes,
        mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (!mounted) return;
      if (kIsWeb || savedUri != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.success,
            content: Text(
              kIsWeb
                  ? 'Excel report downloaded: woodcraft-orders-report-$dateStr.xlsx'
                  : 'Excel report saved: woodcraft-orders-report-$dateStr.xlsx',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _pickFromDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _fromDate ?? now,
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _fromDate = picked);
      _load();
    }
  }

  Future<void> _pickToDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _toDate ?? _fromDate ?? now,
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _toDate = picked);
      _load();
    }
  }

  void _applyPreset(String preset) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    setState(() {
      if (preset == 'today') {
        _fromDate = today;
        _toDate = today;
      } else if (preset == '7d') {
        _fromDate = today.subtract(const Duration(days: 6));
        _toDate = today;
      } else if (preset == 'month') {
        _fromDate = DateTime(now.year, now.month, 1);
        _toDate = today;
      } else {
        _fromDate = null;
        _toDate = null;
      }
    });
    _load();
  }

  void _openRow(Map<String, dynamic> o) {
    if (widget.onOpenOrder != null) {
      widget.onOpenOrder!(o);
      return;
    }
    final id = int.tryParse('${o['id']}');
    if (id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductionJobDetailScreen(jobId: id)),
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final totalOrders = _orders.length;
    final totalJobs = _orders.fold<int>(0, (s, o) => s + (int.tryParse('${o['job_count'] ?? 1}') ?? 1));
    final redOrders = _orders.where((o) => (int.tryParse('${o['red_alert_count'] ?? 0}') ?? 0) > 0).length;
    final doneOrders = _orders.where((o) => (int.tryParse('${o['current_stage'] ?? 1}') ?? 1) == 8).length;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Filter & Export Controls Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.table_chart_rounded, color: AppTheme.woodPrimary, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Orders Report & Date Filter',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.woodDark),
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1D6F42),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        onPressed: _exporting ? null : _exportExcel,
                        icon: _exporting
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.file_download_rounded, size: 17),
                        label: Text(_exporting ? 'Exporting...' : 'Export Excel'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          key: ValueKey('df_$_dateField'),
                          initialValue: _dateField,
                          decoration: const InputDecoration(
                            labelText: 'Filter Date By',
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem(value: 'created_at', child: Text('Order Date')),
                            DropdownMenuItem(value: 'expected_delivery_date', child: Text('Delivery Date')),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _dateField = v);
                              _load();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onSubmitted: (_) => _load(),
                          decoration: InputDecoration(
                            labelText: 'Search Job / Wood',
                            isDense: true,
                            suffixIcon: IconButton(
                              onPressed: _load,
                              icon: const Icon(Icons.search_rounded, size: 18),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickFromDate,
                          icon: const Icon(Icons.calendar_today_rounded, size: 15),
                          label: Text(
                            _fromDate != null
                                ? 'From: ${DateFormat('dd.MM.yy').format(_fromDate!)}'
                                : 'From Date',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickToDate,
                          icon: const Icon(Icons.event_rounded, size: 15),
                          label: Text(
                            _toDate != null
                                ? 'To: ${DateFormat('dd.MM.yy').format(_toDate!)}'
                                : 'To Date',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ActionChip(label: const Text('Today'), onPressed: () => _applyPreset('today')),
                      ActionChip(label: const Text('Last 7 Days'), onPressed: () => _applyPreset('7d')),
                      ActionChip(label: const Text('This Month'), onPressed: () => _applyPreset('month')),
                      ActionChip(label: const Text('All Dates'), onPressed: () => _applyPreset('all')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final item in const [
                          ['all', 'All Orders'],
                          ['pending', 'Pending'],
                          ['red_alert', 'Red Alert'],
                          ['completed', 'Completed'],
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(item[1]),
                              selected: _statusFilter == item[0],
                              selectedColor: item[0] == 'red_alert' ? AppTheme.danger : AppTheme.woodPrimary,
                              labelStyle: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: _statusFilter == item[0] ? Colors.white : AppTheme.woodDark,
                              ),
                              onSelected: (_) {
                                setState(() => _statusFilter = item[0]);
                                _load();
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Summary Chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              UiKit.iconChip(Icons.list_alt_rounded, '$totalOrders Orders', color: AppTheme.woodDark),
              UiKit.iconChip(Icons.layers_rounded, '$totalJobs Jobs', color: AppTheme.woodPrimary),
              UiKit.iconChip(Icons.notification_important_rounded, '$redOrders Red Alert',
                  color: redOrders > 0 ? AppTheme.danger : AppTheme.textMuted),
              UiKit.iconChip(Icons.verified_rounded, '$doneOrders Completed', color: AppTheme.success),
            ],
          ),
          const SizedBox(height: 10),

          // Order Table
          Card(
            clipBehavior: Clip.antiAlias,
            child: _loading
                ? const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : _orders.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(child: Text('No orders match the selected date filter.')),
                      )
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(AppTheme.woodDark),
                          headingTextStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                          dataTextStyle: const TextStyle(fontSize: 12, color: AppTheme.textDark),
                          columnSpacing: 16,
                          columns: [
                            const DataColumn(label: Text('Job ID')),
                            const DataColumn(label: Text('Branch')),
                            const DataColumn(label: Text('Order Date')),
                            const DataColumn(label: Text('Delivery')),
                            if (!widget.isProductionWorkshop) const DataColumn(label: Text('Customer')),
                            const DataColumn(label: Text('Jobs Breakdown')),
                            const DataColumn(label: Text('Qty')),
                            const DataColumn(label: Text('Dates Set')),
                            const DataColumn(label: Text('Done Steps')),
                            const DataColumn(label: Text('Stage')),
                            const DataColumn(label: Text('Priority')),
                          ],
                          rows: _orders.map((o) {
                            final stageNum = int.tryParse('${o['current_stage'] ?? 1}') ?? 1;
                            final redCount = int.tryParse('${o['red_alert_count'] ?? 0}') ?? 0;
                            return DataRow(
                              color: redCount > 0
                                  ? WidgetStateProperty.all(const Color(0xFFFFF5F5))
                                  : null,
                              onSelectChanged: (_) => _openRow(o),
                              cells: [
                                DataCell(
                                  InkWell(
                                    onTap: () => _openRow(o),
                                    child: Text(
                                      '${o['job_id']}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.woodPrimary,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(Text('${o['branch_name'] ?? 'Main'}')),
                                DataCell(Text('${o['order_date'] ?? UiKit.formatDate(o['created_at'])}')),
                                DataCell(Text('${o['expected_delivery_date'] ?? '-'}')),
                                if (!widget.isProductionWorkshop)
                                  DataCell(Text('${o['customer_name'] ?? '-'} (${o['customer_mobile'] ?? ''})')),
                                DataCell(
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 230),
                                    child: Text(
                                      '${o['jobs_summary'] ?? o['woodwork_category']}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                DataCell(Text('${o['quantity'] ?? 1}')),
                                DataCell(Text('${o['process_planned_count'] ?? 0}')),
                                DataCell(Text('${o['process_done_count'] ?? 0}/${o['process_total_steps'] ?? 31}')),
                                DataCell(
                                  Text(
                                    '${o['current_stage_name'] ?? ''}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: stageNum == 8 ? AppTheme.success : AppTheme.woodDark,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    '${o['priority'] ?? 'Normal'}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: UiKit.priorityColor(o['priority']?.toString()),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
