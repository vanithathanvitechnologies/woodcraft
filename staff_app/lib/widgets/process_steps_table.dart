import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/app_theme.dart';
import 'ui_kit.dart';

class ProcessStepsTable extends StatefulWidget {
  final List<dynamic> steps;
  final bool editable;
  final int? busySno;
  final Future<void> Function(
    int sNo, {
    String? planningDate,
    String? actualDate,
    bool revertToPending,
    String? revertReason,
  })? onUpdateStep;

  const ProcessStepsTable({
    super.key,
    required this.steps,
    this.editable = false,
    this.busySno,
    this.onUpdateStep,
  });

  @override
  State<ProcessStepsTable> createState() => _ProcessStepsTableState();
}

class _ProcessStepsTableState extends State<ProcessStepsTable> {
  String _filter = 'all'; // all | scheduled | pending | red_alert | done

  String _todayShort() => DateFormat('dd.MM.yy').format(DateTime.now());

  DateTime? _parseStepDate(Map<String, dynamic> row) {
    final iso = (row['planned_date_iso'] ?? '').toString().trim();
    if (iso.isNotEmpty && iso != 'null') {
      final dt = DateTime.tryParse(iso);
      if (dt != null) return DateTime(dt.year, dt.month, dt.day);
    }
    final raw = (row['planning_date'] ?? '').toString().trim();
    if (raw.isEmpty || raw == '-' || raw == 'null') return null;
    final direct = DateTime.tryParse(raw);
    if (direct != null) return DateTime(direct.year, direct.month, direct.day);

    final m = RegExp(r'^(\d{1,2})[./-](\d{1,2})[./-](\d{2,4})$').firstMatch(raw);
    if (m != null) {
      final d = int.tryParse(m.group(1)!) ?? 0;
      final mo = int.tryParse(m.group(2)!) ?? 0;
      var y = int.tryParse(m.group(3)!) ?? 0;
      if (y < 100) y += 2000;
      if (y >= 2000 && mo >= 1 && mo <= 12 && d >= 1 && d <= 31) {
        return DateTime(y, mo, d);
      }
    }
    return null;
  }

  bool _isRowDone(Map<String, dynamic> row) {
    final a = (row['actual_date'] ?? '').toString().trim();
    return row['is_done'] == true || (a.isNotEmpty && a != '-' && a != 'null');
  }

  bool _isRowRedAlert(Map<String, dynamic> row) {
    if (_isRowDone(row)) return false;
    if (row['is_red_alert'] == true) return true;
    final d = _parseStepDate(row);
    if (d == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (d.isBefore(today)) return true;
    if (d == today && now.hour >= 21) return true;
    return false;
  }

  bool _isRowDueToday(Map<String, dynamic> row) {
    if (_isRowDone(row) || _isRowRedAlert(row)) return false;
    if (row['is_due_today'] == true) return true;
    final d = _parseStepDate(row);
    if (d == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return d == today && now.hour < 21;
  }

  int _overdueDays(Map<String, dynamic> row) {
    final srv = int.tryParse('${row['overdue_days']}') ?? 0;
    if (srv > 0) return srv;
    final d = _parseStepDate(row);
    if (d == null) return 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(d).inDays;
    return diff > 0 ? diff : 0;
  }

  Future<void> _editDateCell(
    BuildContext context, {
    required Map<String, dynamic> row,
    required bool isActual,
  }) async {
    if (!widget.editable || widget.onUpdateStep == null) return;
    final sNo = int.tryParse('${row['s_no']}') ?? 0;
    if (sNo < 6) return;

    final currentVal = ((isActual ? row['actual_date'] : row['planning_date']) ?? '').toString().trim();

    // Fast path: when tapping an empty Setting Date cell, open Calendar Date Picker directly!
    if (!isActual && currentVal.isEmpty) {
      final picked = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime(2024),
        lastDate: DateTime.now().add(const Duration(days: 730)),
        helpText: 'Set Target Date: $sNo. ${row['process_name']}',
      );
      if (picked != null && mounted) {
        await widget.onUpdateStep!(sNo, planningDate: DateFormat('dd.MM.yy').format(picked));
      }
      return;
    }

    // Completed step -> offer Edit Done Date or Revert Back to Pending with mandatory Reason
    if (isActual && _isRowDone(row)) {
      await _showCompletedActionDialog(context, row);
      return;
    }

    final ctrl = TextEditingController(text: currentVal.isNotEmpty ? currentVal : _todayShort());
    String? errorText;

    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            '$sNo. ${row['process_name']}',
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isActual ? 'Completed Date / Mark Done Status' : 'Set Process Planning Date',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.woodPrimary),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                onChanged: (_) {
                  if (errorText != null) setDialogState(() => errorText = null);
                },
                decoration: InputDecoration(
                  labelText: isActual ? 'Actual Done Date (e.g. ${_todayShort()})' : 'Set Date (e.g. ${_todayShort()})',
                  prefixIcon: const Icon(Icons.event_rounded),
                  errorText: errorText,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
                    onPressed: () => Navigator.pop(ctx, _todayShort()),
                    icon: const Icon(Icons.check_circle_rounded, size: 16),
                    label: Text(isActual ? 'Done Today (${_todayShort()})' : 'Today (${_todayShort()})'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: _parseStepDate(row) ?? DateTime.now(),
                        firstDate: DateTime(2024),
                        lastDate: DateTime.now().add(const Duration(days: 730)),
                      );
                      if (picked != null && ctx.mounted) {
                        Navigator.pop(ctx, DateFormat('dd.MM.yy').format(picked));
                      }
                    },
                    icon: const Icon(Icons.calendar_month_rounded, size: 16),
                    label: const Text('Pick Calendar'),
                  ),
                  if (!isActual)
                    OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, '-'),
                      child: const Text('Mark "-" (Skip)'),
                    ),
                  if (currentVal.isNotEmpty)
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, ''),
                      child: const Text('Clear Date', style: TextStyle(color: AppTheme.danger)),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                final val = ctrl.text.trim();
                if (val.isEmpty) {
                  setDialogState(() => errorText = 'Please enter or pick a date');
                  return;
                }
                Navigator.pop(ctx, val);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (result == null) return;
    if (isActual) {
      await widget.onUpdateStep!(sNo, actualDate: result);
    } else {
      await widget.onUpdateStep!(sNo, planningDate: result);
    }
  }

  Future<void> _showCompletedActionDialog(BuildContext context, Map<String, dynamic> row) async {
    if (!widget.editable || widget.onUpdateStep == null) return;
    final sNo = int.tryParse('${row['s_no']}') ?? 0;
    final actualVal = (row['actual_date'] ?? '').toString().trim();
    final reasonCtrl = TextEditingController();
    final dateCtrl = TextEditingController(text: actualVal.isNotEmpty ? actualVal : _todayShort());
    bool showRevertForm = false;
    String? reasonError;

    const quickReasons = [
      'Rework required',
      'Quality check failed',
      'Wrongly marked Done',
      'Material / finish issue',
    ];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            '$sNo. ${row['process_name']}',
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.success.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Completed Date: $actualVal',
                          style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.success, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (!showRevertForm) ...[
                  TextField(
                    controller: dateCtrl,
                    decoration: InputDecoration(
                      labelText: 'Update Completed Date (dd.MM.yy)',
                      prefixIcon: const Icon(Icons.event_available_rounded),
                      suffixIcon: IconButton(
                        tooltip: 'Pick from Calendar',
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2024),
                            lastDate: DateTime.now().add(const Duration(days: 730)),
                          );
                          if (picked != null) {
                            setDialogState(() => dateCtrl.text = DateFormat('dd.MM.yy').format(picked));
                          }
                        },
                        icon: const Icon(Icons.calendar_month_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF5F5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.danger.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Need to reopen this process?',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: AppTheme.danger),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'You can change a Completed process back to Pending with a valid reason.',
                          style: TextStyle(fontSize: 11.5, color: Colors.black54),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.danger,
                              side: const BorderSide(color: AppTheme.danger),
                            ),
                            onPressed: () => setDialogState(() => showRevertForm = true),
                            icon: const Icon(Icons.restart_alt_rounded, size: 18),
                            label: const Text('Change to Pending (With Reason)'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  const Text(
                    'Move Completed Process Back to Pending *',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppTheme.danger),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: quickReasons.map((r) {
                      return ActionChip(
                        label: Text(r, style: const TextStyle(fontSize: 11)),
                        onPressed: () {
                          setDialogState(() {
                            reasonCtrl.text = r;
                            reasonError = null;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: reasonCtrl,
                    maxLines: 3,
                    autofocus: true,
                    onChanged: (_) {
                      if (reasonError != null) setDialogState(() => reasonError = null);
                    },
                    decoration: InputDecoration(
                      labelText: 'Reason for reverting to Pending *',
                      hintText: 'Enter exact reason (e.g. polish touchup needed, rework)...',
                      errorText: reasonError,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            if (!showRevertForm)
              ElevatedButton(
                onPressed: () async {
                  final d = dateCtrl.text.trim();
                  if (d.isEmpty) return;
                  Navigator.pop(ctx);
                  await widget.onUpdateStep!(sNo, actualDate: d);
                },
                child: const Text('Save Date'),
              )
            else ...[
              TextButton(
                onPressed: () => setDialogState(() => showRevertForm = false),
                child: const Text('Back'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
                onPressed: () async {
                  final reason = reasonCtrl.text.trim();
                  if (reason.length < 3) {
                    setDialogState(() => reasonError = 'Please enter a valid reason (min 3 characters)');
                    return;
                  }
                  Navigator.pop(ctx);
                  await widget.onUpdateStep!(
                    sNo,
                    revertToPending: true,
                    revertReason: reason,
                  );
                },
                icon: const Icon(Icons.restart_alt_rounded, size: 17),
                label: const Text('Confirm Pending'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _quickMarkDone(Map<String, dynamic> row) async {
    if (!widget.editable || widget.onUpdateStep == null) return;
    final sNo = int.tryParse('${row['s_no']}') ?? 0;
    if (sNo < 6) return;
    await widget.onUpdateStep!(sNo, actualDate: _todayShort());
  }

  Widget _filterChip(String key, String label, {bool danger = false}) {
    final selected = _filter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        visualDensity: VisualDensity.compact,
        label: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : (danger ? AppTheme.danger : AppTheme.woodDark),
          ),
        ),
        selected: selected,
        showCheckmark: false,
        selectedColor: danger ? AppTheme.danger : AppTheme.woodPrimary,
        backgroundColor: danger ? const Color(0xFFFFEBEE) : const Color(0xFFF6EFE6),
        side: BorderSide(color: danger ? AppTheme.danger.withValues(alpha: 0.45) : AppTheme.border),
        onSelected: (_) => setState(() => _filter = key),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final parsed = widget.steps.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    if (parsed.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: Text('Process list not initialized yet.')),
      );
    }

    final trackable = parsed.where((r) => (int.tryParse('${r['s_no']}') ?? 0) >= 6).toList();
    final doneCount = trackable.where(_isRowDone).length;
    final plannedCount = trackable.where((r) {
      final p = (r['planning_date'] ?? '').toString().trim();
      return p.isNotEmpty && p != '-';
    }).length;
    final pendingCount = trackable.where((r) => !_isRowDone(r)).length;
    final redCount = trackable.where(_isRowRedAlert).length;

    final visibleRows = parsed.where((row) {
      final sNo = int.tryParse('${row['s_no']}') ?? 0;
      if (sNo <= 5 || row['is_readonly'] == 1) {
        return _filter == 'all';
      }
      switch (_filter) {
        case 'scheduled':
          final p = (row['planning_date'] ?? '').toString().trim();
          return p.isNotEmpty && p != '-';
        case 'pending':
          return !_isRowDone(row);
        case 'red_alert':
          return _isRowRedAlert(row);
        case 'done':
          return _isRowDone(row);
        default:
          return true;
      }
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            UiKit.iconChip(Icons.task_alt_rounded, '$doneCount / ${trackable.length} Done', color: AppTheme.success),
            UiKit.iconChip(Icons.calendar_month_rounded, 'Set Dates: $plannedCount', color: AppTheme.woodPrimary),
            if (redCount > 0)
              UiKit.iconChip(Icons.notification_important_rounded, 'RED ALERT: $redCount', color: AppTheme.danger),
          ],
        ),
        if (widget.editable) ...[
          const SizedBox(height: 6),
          const Text(
            'Tap "Set" to pick a Setting Date. Tap "Done" when completed, or tap a completed date to revert to Pending with a Reason.',
            style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
          ),
        ],
        const SizedBox(height: 8),
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _filterChip('all', 'All (${trackable.length})'),
              _filterChip('scheduled', 'Scheduled ($plannedCount)'),
              _filterChip('pending', 'Pending ($pendingCount)'),
              if (redCount > 0) _filterChip('red_alert', 'Red Alert ($redCount)', danger: true),
              _filterChip('done', 'Done ($doneCount)'),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black26, width: 1),
            borderRadius: BorderRadius.circular(10),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // Table Header
              Container(
                color: AppTheme.woodDark,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                child: const Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text('S.No',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11)),
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      flex: 5,
                      child: Text('Process',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      flex: 2,
                      child: Text('Set Date',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.brass, fontWeight: FontWeight.w800, fontSize: 11)),
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      flex: 2,
                      child: Text('Status / Done',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.brass, fontWeight: FontWeight.w800, fontSize: 11)),
                    ),
                  ],
                ),
              ),
              if (visibleRows.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No processes match this filter.', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                ),
              ...visibleRows.map((row) {
                final sNo = int.tryParse('${row['s_no']}') ?? 0;
                final isHeaderRow = sNo <= 5 || row['is_readonly'] == 1;
                final plan = (row['planning_date'] ?? '').toString().trim();
                final actual = (row['actual_date'] ?? '').toString().trim();
                final isDone = !isHeaderRow && _isRowDone(row);
                final isRedAlert = !isHeaderRow && _isRowRedAlert(row);
                final isDueToday = !isHeaderRow && _isRowDueToday(row);
                final overdueDays = isRedAlert ? _overdueDays(row) : 0;
                final isBusy = widget.busySno == sNo;

                final bgColor = isHeaderRow
                    ? const Color(0xFFF6EFE6)
                    : (isDone
                        ? const Color(0xFFEAF7EF)
                        : (isRedAlert
                            ? const Color(0xFFFFEBEE)
                            : (isDueToday ? const Color(0xFFFFF8E6) : Colors.white)));

                return Container(
                  decoration: BoxDecoration(
                    color: bgColor,
                    border: Border(
                      top: BorderSide(
                        color: isRedAlert ? AppTheme.danger.withValues(alpha: 0.45) : const Color(0xFFD9D0C5),
                        width: isRedAlert ? 1.1 : 0.8,
                      ),
                      left: isRedAlert
                          ? const BorderSide(color: AppTheme.danger, width: 3.5)
                          : (isDueToday
                              ? const BorderSide(color: AppTheme.warning, width: 3)
                              : BorderSide.none),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 30,
                        child: Text(
                          '$sNo',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: isHeaderRow || isRedAlert ? FontWeight.w800 : FontWeight.w700,
                            color: isRedAlert
                                ? AppTheme.danger
                                : (isHeaderRow ? AppTheme.woodDark : Colors.black87),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${row['process_name'] ?? ''}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isHeaderRow || isDone || isRedAlert ? FontWeight.w800 : FontWeight.w500,
                                      color: isRedAlert
                                          ? const Color(0xFF991B1B)
                                          : (isHeaderRow ? AppTheme.woodDark : AppTheme.textDark),
                                    ),
                                  ),
                                ),
                                if (isDone)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 4),
                                    child: Icon(Icons.check_circle_rounded, size: 14, color: AppTheme.success),
                                  ),
                              ],
                            ),
                            if (isRedAlert) ...[
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.danger,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  overdueDays > 0 ? 'RED ALERT • ${overdueDays}d Overdue' : 'RED ALERT • Missed 9 PM',
                                  style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900),
                                ),
                              ),
                            ] else if (isDueToday) ...[
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.warning.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: const Text(
                                  'DUE TODAY • Before 9 PM',
                                  style: TextStyle(color: Color(0xFF9A5B00), fontSize: 9.5, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                            if (!isDone && (row['revert_reason'] ?? '').toString().trim().isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF3E0),
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(color: AppTheme.warning.withValues(alpha: 0.6)),
                                ),
                                child: Text(
                                  'Reverted to Pending: ${row['revert_reason']}',
                                  style: const TextStyle(color: Color(0xFF8D4004), fontSize: 10, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 2,
                        child: isHeaderRow
                            ? const SizedBox.shrink()
                            : InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: widget.editable && !isBusy
                                    ? () => _editDateCell(context, row: row, isActual: false)
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isRedAlert
                                        ? Colors.white
                                        : (widget.editable ? AppTheme.bg : Colors.transparent),
                                    borderRadius: BorderRadius.circular(6),
                                    border: widget.editable || isRedAlert
                                        ? Border.all(
                                            color: isRedAlert
                                                ? AppTheme.danger
                                                : (plan.isNotEmpty ? AppTheme.woodPrimary : Colors.black12),
                                          )
                                        : null,
                                  ),
                                  child: Text(
                                    plan.isNotEmpty ? plan : (widget.editable ? 'Set' : '-'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: plan.isNotEmpty ? FontWeight.w800 : FontWeight.w500,
                                      color: isRedAlert
                                          ? AppTheme.danger
                                          : (plan.isNotEmpty ? AppTheme.woodDark : Colors.black38),
                                    ),
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 2,
                        child: isHeaderRow
                            ? const SizedBox.shrink()
                            : isBusy
                                ? const Center(
                                    child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                                  )
                                : InkWell(
                                    borderRadius: BorderRadius.circular(6),
                                    onTap: widget.editable
                                        ? () {
                                            if (!isDone) {
                                              _quickMarkDone(row);
                                            } else {
                                              _editDateCell(context, row: row, isActual: true);
                                            }
                                          }
                                        : null,
                                    onLongPress: widget.editable
                                        ? () => _editDateCell(context, row: row, isActual: true)
                                        : null,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: isDone
                                            ? AppTheme.success.withValues(alpha: 0.16)
                                            : (widget.editable
                                                ? (isRedAlert ? AppTheme.success : const Color(0xFFFFF8EE))
                                                : Colors.transparent),
                                        borderRadius: BorderRadius.circular(6),
                                        border: widget.editable
                                            ? Border.all(
                                                color: isDone
                                                    ? AppTheme.success
                                                    : (isRedAlert
                                                        ? AppTheme.success
                                                        : AppTheme.brass.withValues(alpha: 0.7)),
                                              )
                                            : null,
                                      ),
                                      child: Text(
                                        isDone
                                            ? actual
                                            : (widget.editable ? 'Done' : (actual.isNotEmpty ? actual : '-')),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: isDone
                                              ? AppTheme.success
                                              : (widget.editable
                                                  ? (isRedAlert ? Colors.white : AppTheme.woodPrimary)
                                                  : Colors.black38),
                                        ),
                                      ),
                                    ),
                                  ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

/// Compact read-only card showing only the latest updated production status
/// (used in Owner / Sales views instead of the full 36-row workshop sheet).
class LatestProcessStatusCard extends StatelessWidget {
  final Map<String, dynamic> order;
  final List<dynamic> steps;

  const LatestProcessStatusCard({
    super.key,
    required this.order,
    required this.steps,
  });

  DateTime? _parseTs(dynamic raw) {
    final s = (raw ?? '').toString().trim();
    if (s.isEmpty || s == 'null') return null;
    return DateTime.tryParse(s.contains('T') ? s : s.replaceFirst(' ', 'T'));
  }

  Map<String, dynamic>? _pickLatestStep(List<Map<String, dynamic>> trackable) {
    bool isVal(dynamic v) {
      final s = (v ?? '').toString().trim();
      return s.isNotEmpty && s != '-';
    }

    final completed = trackable.where((r) => isVal(r['actual_date'])).toList();
    final candidates = completed.isNotEmpty
        ? completed
        : trackable.where((r) => isVal(r['planning_date'])).toList();
    if (candidates.isEmpty) return null;

    candidates.sort((a, b) {
      final ta = _parseTs(a['updated_at']);
      final tb = _parseTs(b['updated_at']);
      if (ta != null && tb != null) {
        final cmp = ta.compareTo(tb);
        if (cmp != 0) return cmp;
      }
      final sa = int.tryParse('${a['s_no']}') ?? 0;
      final sb = int.tryParse('${b['s_no']}') ?? 0;
      return sa.compareTo(sb);
    });
    return candidates.last;
  }

  @override
  Widget build(BuildContext context) {
    final parsed = steps.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    final trackable = parsed.where((r) => (int.tryParse('${r['s_no']}') ?? 0) >= 6).toList();
    final totalSteps = trackable.isNotEmpty ? trackable.length : (int.tryParse('${order['process_total_steps']}') ?? 31);
    final doneCount = trackable.isNotEmpty
        ? trackable.where((r) {
            final a = (r['actual_date'] ?? '').toString().trim();
            return a.isNotEmpty && a != '-';
          }).length
        : (int.tryParse('${order['process_done_count']}') ?? 0);

    final latest = _pickLatestStep(trackable);
    final stage = int.tryParse('${order['current_stage']}') ?? 1;
    final isComplete = stage == 8 || (doneCount >= totalSteps && totalSteps > 0);
    final ratio = isComplete ? 1.0 : (totalSteps > 0 ? (doneCount / totalSteps).clamp(0.0, 1.0) : 0.0);

    final latestTitle = latest != null
        ? '${latest['s_no']}. ${latest['process_name'] ?? ''}'
        : (order['current_stage_name'] ?? 'Pending / New Job').toString();
    final planDate = (latest?['planning_date'] ?? '').toString().trim();
    final actualDate = (latest?['actual_date'] ?? '').toString().trim();
    final updatedBy = (latest?['updated_by_name'] ?? '').toString().trim();
    final updatedAtRaw = latest?['updated_at'] ?? order['last_progress_at'] ?? order['updated_at'];
    final updatedAtText = UiKit.formatDateTime(updatedAtRaw);
    final accentColor = isComplete
        ? AppTheme.success
        : (actualDate.isNotEmpty && actualDate != '-' ? AppTheme.woodPrimary : AppTheme.info);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$doneCount / $totalSteps Processes Done',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: accentColor),
                ),
              ),
              const Spacer(),
              Text(
                '${(ratio * 100).round()}%',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: accentColor),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                isComplete
                    ? Icons.verified_rounded
                    : (actualDate.isNotEmpty && actualDate != '-'
                        ? Icons.check_circle_rounded
                        : Icons.schedule_rounded),
                size: 20,
                color: accentColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  latestTitle,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppTheme.woodDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              color: accentColor,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          if (latest == null)
            const Text(
              'No production steps updated yet by workshop.',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (planDate.isNotEmpty && planDate != '-')
                  UiKit.iconChip(Icons.event_note_rounded, 'Planned: $planDate', color: AppTheme.woodPrimary),
                if (actualDate.isNotEmpty && actualDate != '-')
                  UiKit.iconChip(Icons.task_alt_rounded, 'Actual: $actualDate', color: AppTheme.success),
                if (updatedAtText != '-')
                  UiKit.iconChip(Icons.update_rounded, 'Updated: $updatedAtText', color: AppTheme.textMuted),
                if (updatedBy.isNotEmpty)
                  UiKit.iconChip(Icons.engineering_rounded, updatedBy, color: AppTheme.info),
              ],
            ),
        ],
      ),
    );
  }
}
