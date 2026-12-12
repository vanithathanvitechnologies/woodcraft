import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/notifications_service.dart';
import '../../widgets/ui_kit.dart';

class OrderProcessScheduleScreen extends StatefulWidget {
  final int orderId;
  final String? initialJobId;
  final bool editable;
  final int initialTab; // 0 = Process Dates, 1 = Create & View Notifications

  const OrderProcessScheduleScreen({
    super.key,
    required this.orderId,
    this.initialJobId,
    this.editable = true,
    this.initialTab = 0,
  });

  @override
  State<OrderProcessScheduleScreen> createState() => _OrderProcessScheduleScreenState();
}

class _DraftStep {
  final int sNo;
  final String processName;
  DateTime? plannedDate;
  String actualDate;
  bool isDone;
  bool isRedAlert;
  bool isDueToday;
  int overdueDays;
  bool notifyEnabled;
  bool notifyProduction;
  bool notifyOwner;
  String notifyMessage;

  _DraftStep({
    required this.sNo,
    required this.processName,
    required this.plannedDate,
    required this.actualDate,
    required this.isDone,
    required this.isRedAlert,
    required this.isDueToday,
    required this.overdueDays,
    required this.notifyEnabled,
    required this.notifyProduction,
    required this.notifyOwner,
    required this.notifyMessage,
  });
}

class _OrderProcessScheduleScreenState extends State<OrderProcessScheduleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  Map<String, dynamic>? _order;
  List<_DraftStep> _steps = [];
  List<Map<String, dynamic>> _scheduledNotifications = [];
  bool _loading = true;
  bool _savingSchedule = false;
  bool _dirty = false;
  bool _autoNotifyOnDate = true;
  String _stepFilter = 'all'; // all | dated | red_alert | pending | done
  final _searchCtrl = TextEditingController();

  // Create Notification Form state
  int? _notifProcessSno;
  DateTime _notifDate = DateTime.now();
  final _notifTitleCtrl = TextEditingController();
  final _notifMessageCtrl = TextEditingController();
  bool _notifToProd = true;
  bool _notifToOwner = true;
  bool _creatingNotif = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this, initialIndex: widget.initialTab.clamp(0, 1));
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    _notifTitleCtrl.dispose();
    _notifMessageCtrl.dispose();
    super.dispose();
  }

  DateTime? _parseDate(dynamic rawIso, dynamic rawDisplay) {
    final iso = (rawIso ?? '').toString().trim();
    if (iso.isNotEmpty && iso != 'null') {
      final dt = DateTime.tryParse(iso);
      if (dt != null) return DateTime(dt.year, dt.month, dt.day);
    }
    final s = (rawDisplay ?? '').toString().trim();
    if (s.isEmpty || s == '-' || s == 'null') return null;
    final direct = DateTime.tryParse(s);
    if (direct != null) return DateTime(direct.year, direct.month, direct.day);

    final m = RegExp(r'^(\d{1,2})[./-](\d{1,2})[./-](\d{2,4})$').firstMatch(s);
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

  bool _computeLocalRedAlert(_DraftStep step) {
    if (step.isDone) return false;
    final d = step.plannedDate;
    if (d == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final plannedDay = DateTime(d.year, d.month, d.day);
    if (plannedDay.isBefore(today)) return true;
    if (plannedDay == today && now.hour >= 21) return true;
    return false;
  }

  bool _computeLocalDueToday(_DraftStep step) {
    if (step.isDone) return false;
    final d = step.plannedDate;
    if (d == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final plannedDay = DateTime(d.year, d.month, d.day);
    return plannedDay == today && now.hour < 21;
  }

  int _computeOverdueDays(_DraftStep step) {
    final d = step.plannedDate;
    if (d == null) return 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final plannedDay = DateTime(d.year, d.month, d.day);
    final diff = today.difference(plannedDay).inDays;
    return diff > 0 ? diff : 0;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.get('/orders/${widget.orderId}');
      final order = Map<String, dynamic>.from(res['order'] as Map);
      final rawSteps = (order['process_steps'] as List?) ?? [];
      final rawSchedNotifs = (order['scheduled_notifications'] as List?) ?? [];

      final parsedSteps = <_DraftStep>[];
      for (final raw in rawSteps) {
        if (raw is! Map) continue;
        final m = Map<String, dynamic>.from(raw);
        final sNo = int.tryParse('${m['s_no']}') ?? 0;
        if (sNo < 6) continue;
        final actual = (m['actual_date'] ?? '').toString().trim();
        final isDone = m['is_done'] == true || (actual.isNotEmpty && actual != '-');
        final planned = _parseDate(m['planned_date_iso'], m['planning_date']);
        final draft = _DraftStep(
          sNo: sNo,
          processName: (m['process_name'] ?? 'Process #$sNo').toString(),
          plannedDate: planned,
          actualDate: actual,
          isDone: isDone,
          isRedAlert: m['is_red_alert'] == true,
          isDueToday: m['is_due_today'] == true,
          overdueDays: int.tryParse('${m['overdue_days']}') ?? 0,
          notifyEnabled: m['notify_enabled'] == 1 || m['notify_enabled'] == true,
          notifyProduction: m['notify_production'] != 0 && m['notify_production'] != false,
          notifyOwner: m['notify_owner'] != 0 && m['notify_owner'] != false,
          notifyMessage: (m['notify_message'] ?? '').toString().trim(),
        );
        // Re-evaluate live clock status cleanly
        draft.isRedAlert = draft.isRedAlert || _computeLocalRedAlert(draft);
        draft.isDueToday = !draft.isRedAlert && (draft.isDueToday || _computeLocalDueToday(draft));
        if (draft.isRedAlert && draft.overdueDays == 0) {
          draft.overdueDays = _computeOverdueDays(draft);
        }
        parsedSteps.add(draft);
      }

      if (!mounted) return;
      setState(() {
        _order = order;
        _steps = parsedSteps;
        _scheduledNotifications =
            rawSchedNotifs.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        _dirty = false;
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickStepDate(_DraftStep step) async {
    if (!widget.editable) return;
    final now = DateTime.now();
    final initial = step.plannedDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(DateTime(2024)) ? now : initial,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      helpText: '${step.sNo}. ${step.processName}',
    );
    if (picked == null) return;
    setState(() {
      step.plannedDate = DateTime(picked.year, picked.month, picked.day);
      if (_autoNotifyOnDate && !step.notifyEnabled) {
        step.notifyEnabled = true;
        step.notifyProduction = true;
        step.notifyOwner = true;
      }
      step.isRedAlert = _computeLocalRedAlert(step);
      step.isDueToday = _computeLocalDueToday(step);
      step.overdueDays = _computeOverdueDays(step);
      _dirty = true;
    });
  }

  void _clearStepDate(_DraftStep step) {
    if (!widget.editable) return;
    setState(() {
      step.plannedDate = null;
      step.notifyEnabled = false;
      step.isRedAlert = false;
      step.isDueToday = false;
      step.overdueDays = 0;
      _dirty = true;
    });
  }

  Future<void> _editStepNotifyNote(_DraftStep step) async {
    if (!widget.editable) return;
    final ctrl = TextEditingController(text: step.notifyMessage);
    final res = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Notification Note — #${step.sNo}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(step.processName, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.woodPrimary)),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Custom reminder note (optional)',
                hintText: 'e.g. Confirm wood moisture & finish before 9 PM',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Save Note')),
        ],
      ),
    );
    if (res != null) {
      setState(() {
        step.notifyMessage = res;
        _dirty = true;
      });
    }
  }

  void _enableAllDatedNotifications(bool enable) {
    if (!widget.editable) return;
    setState(() {
      for (final s in _steps) {
        if (s.plannedDate != null && !s.isDone) {
          s.notifyEnabled = enable;
          if (enable) {
            s.notifyProduction = true;
            s.notifyOwner = true;
          }
        }
      }
      _dirty = true;
    });
  }

  Future<void> _saveSchedule() async {
    if (!widget.editable || _savingSchedule) return;
    setState(() => _savingSchedule = true);
    try {
      final payload = _steps.map((s) {
        final iso = s.plannedDate != null ? DateFormat('yyyy-MM-dd').format(s.plannedDate!) : '';
        return {
          's_no': s.sNo,
          'planning_date': iso,
          'notify_enabled': s.plannedDate != null && s.notifyEnabled,
          'notify_production': s.notifyProduction,
          'notify_owner': s.notifyOwner,
          'notify_message': s.notifyMessage,
        };
      }).toList();

      await NotificationsService.instance.saveOrderProcessSchedule(widget.orderId, payload);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.success,
          content: Text('Process dates & scheduled notifications saved! Production & Owner will be notified on set dates.'),
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _savingSchedule = false);
    }
  }

  void _onSelectNotifProcess(int? sNo) {
    setState(() {
      _notifProcessSno = sNo;
      if (sNo != null) {
        final matched = _steps.where((s) => s.sNo == sNo);
        if (matched.isNotEmpty) {
          final step = matched.first;
          if (step.plannedDate != null) {
            _notifDate = step.plannedDate!;
          }
          _notifTitleCtrl.text = 'Process Due: ${step.sNo}. ${step.processName}';
          _notifMessageCtrl.text =
              'Please complete "${step.processName}" before 9:00 PM on ${DateFormat('dd MMM yyyy').format(_notifDate)}.';
        }
      }
    });
  }

  Future<void> _createCustomNotification() async {
    if (!widget.editable || _creatingNotif) return;
    if (!_notifToProd && !_notifToOwner) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least Production Team or Owner App')),
      );
      return;
    }

    String? procName;
    if (_notifProcessSno != null) {
      final matched = _steps.where((s) => s.sNo == _notifProcessSno);
      if (matched.isNotEmpty) procName = matched.first.processName;
    }

    final title = _notifTitleCtrl.text.trim().isNotEmpty
        ? _notifTitleCtrl.text.trim()
        : (procName != null ? 'Process Reminder: $procName' : 'Order Process Reminder');
    final msg = _notifMessageCtrl.text.trim().isNotEmpty
        ? _notifMessageCtrl.text.trim()
        : 'Scheduled reminder for ${DateFormat('dd MMM yyyy').format(_notifDate)}. Please complete before 9:00 PM.';

    setState(() => _creatingNotif = true);
    try {
      final res = await NotificationsService.instance.createScheduledNotification(
        orderId: widget.orderId,
        notifyDateIso: DateFormat('yyyy-MM-dd').format(_notifDate),
        title: title,
        message: msg,
        processSno: _notifProcessSno,
        processName: procName,
        sendToProduction: _notifToProd,
        sendToOwner: _notifToOwner,
      );
      final list = (res['scheduled_notifications'] as List?) ?? [];
      if (!mounted) return;
      setState(() {
        _scheduledNotifications = list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        _notifProcessSno = null;
        _notifTitleCtrl.clear();
        _notifMessageCtrl.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.success,
          content: Text((res['message'] ?? 'Notification created!').toString()),
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _creatingNotif = false);
    }
  }

  Future<void> _deleteCustomNotification(int notifId) async {
    try {
      final res = await NotificationsService.instance.deleteScheduledNotification(
        orderId: widget.orderId,
        notificationId: notifId,
      );
      final list = (res['scheduled_notifications'] as List?) ?? [];
      if (mounted) {
        setState(() {
          _scheduledNotifications = list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Scheduled notification deleted')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  List<_DraftStep> get _filteredSteps {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _steps.where((s) {
      if (q.isNotEmpty && !s.processName.toLowerCase().contains(q) && !'${s.sNo}'.contains(q)) {
        return false;
      }
      switch (_stepFilter) {
        case 'dated':
          return s.plannedDate != null;
        case 'red_alert':
          return s.isRedAlert;
        case 'pending':
          return !s.isDone;
        case 'done':
          return s.isDone;
        default:
          return true;
      }
    }).toList();
  }

  Widget _buildRedAlertBanner(List<_DraftStep> redSteps) {
    if (redSteps.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE),
        border: Border(bottom: BorderSide(color: AppTheme.danger.withValues(alpha: 0.5), width: 1.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: const BoxDecoration(color: AppTheme.danger, shape: BoxShape.circle),
            child: const Icon(Icons.notification_important_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RED ALERT: ${redSteps.length} Process(es) Missed 9:00 PM Deadline!',
                  style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w900, fontSize: 13),
                ),
                const SizedBox(height: 3),
                Text(
                  redSteps
                      .take(4)
                      .map((s) =>
                          '#${s.sNo} ${s.processName} (${s.plannedDate != null ? DateFormat('dd.MM.yy').format(s.plannedDate!) : '-'})')
                      .join(' • '),
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF7F1D1D), fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Red alert stays active until Production marks each overdue work as Done.',
                  style: TextStyle(fontSize: 11, color: AppTheme.danger),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProcessDatesTab() {
    final datedCount = _steps.where((s) => s.plannedDate != null).length;
    final doneCount = _steps.where((s) => s.isDone).length;
    final redCount = _steps.where((s) => s.isRedAlert).length;
    final notifyCount = _steps.where((s) => s.plannedDate != null && s.notifyEnabled).length;
    final visible = _filteredSteps;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  UiKit.iconChip(Icons.event_note_rounded, 'Dated: $datedCount/31', color: AppTheme.woodPrimary),
                  UiKit.iconChip(Icons.notifications_active_rounded, 'Notify ON: $notifyCount', color: AppTheme.warning),
                  UiKit.iconChip(Icons.task_alt_rounded, 'Done: $doneCount/31', color: AppTheme.success),
                  if (redCount > 0)
                    UiKit.iconChip(Icons.warning_amber_rounded, 'Red Alert: $redCount', color: AppTheme.danger),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'Filter process name or S.No...',
                        prefixIcon: Icon(Icons.search_rounded, size: 19),
                        isDense: true,
                      ),
                    ),
                  ),
                  if (widget.editable && datedCount > 0) ...[
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      tooltip: 'Bulk Notification Toggle',
                      onSelected: (v) {
                        if (v == 'enable_all') _enableAllDatedNotifications(true);
                        if (v == 'disable_all') _enableAllDatedNotifications(false);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'enable_all',
                          child: Row(
                            children: [
                              Icon(Icons.notifications_active_rounded, size: 18, color: AppTheme.success),
                              SizedBox(width: 8),
                              Text('Notify ON for all dated'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'disable_all',
                          child: Row(
                            children: [
                              Icon(Icons.notifications_off_rounded, size: 18, color: AppTheme.textMuted),
                              SizedBox(width: 8),
                              Text('Notify OFF for all'),
                            ],
                          ),
                        ),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: const Icon(Icons.tune_rounded, size: 20, color: AppTheme.woodPrimary),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _stepFilterChip('all', 'All (${_steps.length})'),
                    _stepFilterChip('dated', 'Dated ($datedCount)'),
                    if (redCount > 0) _stepFilterChip('red_alert', 'Red Alert ($redCount)', danger: true),
                    _stepFilterChip('pending', 'Pending (${_steps.length - doneCount})'),
                    _stepFilterChip('done', 'Done ($doneCount)'),
                  ],
                ),
              ),
              if (widget.editable) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    SizedBox(
                      height: 24,
                      width: 24,
                      child: Checkbox(
                        value: _autoNotifyOnDate,
                        activeColor: AppTheme.woodPrimary,
                        onChanged: (v) => setState(() => _autoNotifyOnDate = v ?? true),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Auto-enable Production & Owner notification when setting a process date',
                        style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 96),
            itemCount: visible.length,
            itemBuilder: (_, idx) {
              final step = visible[idx];
              final dateLabel = step.plannedDate != null
                  ? DateFormat('dd MMM yyyy').format(step.plannedDate!)
                  : 'Set Process Date';
              final borderColor = step.isRedAlert
                  ? AppTheme.danger
                  : (step.isDone
                      ? AppTheme.success.withValues(alpha: 0.5)
                      : (step.isDueToday ? AppTheme.warning : AppTheme.border));
              final cardBg = step.isRedAlert
                  ? const Color(0xFFFFF5F5)
                  : (step.isDone ? const Color(0xFFF3FBF6) : Colors.white);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor, width: step.isRedAlert ? 1.5 : 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: step.isRedAlert
                                ? AppTheme.danger
                                : (step.isDone ? AppTheme.success : AppTheme.woodDark),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${step.sNo}',
                            style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.processName,
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  if (step.isDone)
                                    UiKit.iconChip(Icons.check_circle_rounded, 'Done (${step.actualDate})', color: AppTheme.success)
                                  else if (step.isRedAlert)
                                    UiKit.iconChip(
                                      Icons.notification_important_rounded,
                                      step.overdueDays > 0
                                          ? 'RED ALERT • ${step.overdueDays}d Overdue'
                                          : 'RED ALERT • Missed 9:00 PM',
                                      color: AppTheme.danger,
                                    )
                                  else if (step.isDueToday)
                                    UiKit.iconChip(Icons.schedule_rounded, 'Due Today (Before 9:00 PM)', color: AppTheme.warning)
                                  else if (step.plannedDate != null)
                                    UiKit.iconChip(Icons.event_available_rounded, 'Scheduled', color: AppTheme.info),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              alignment: Alignment.centerLeft,
                              backgroundColor: step.plannedDate != null
                                  ? AppTheme.woodPrimary.withValues(alpha: 0.06)
                                  : AppTheme.bg,
                              side: BorderSide(
                                color: step.isRedAlert
                                    ? AppTheme.danger
                                    : (step.plannedDate != null ? AppTheme.woodPrimary : AppTheme.border),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                            onPressed: widget.editable ? () => _pickStepDate(step) : null,
                            icon: Icon(
                              Icons.calendar_month_rounded,
                              size: 17,
                              color: step.isRedAlert
                                  ? AppTheme.danger
                                  : (step.plannedDate != null ? AppTheme.woodPrimary : AppTheme.textMuted),
                            ),
                            label: Text(
                              dateLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: step.plannedDate != null ? FontWeight.w800 : FontWeight.w600,
                                color: step.isRedAlert
                                    ? AppTheme.danger
                                    : (step.plannedDate != null ? AppTheme.woodDark : AppTheme.textMuted),
                              ),
                            ),
                          ),
                        ),
                        if (widget.editable && step.plannedDate != null && !step.isDone) ...[
                          const SizedBox(width: 6),
                          IconButton(
                            tooltip: 'Clear Date',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _clearStepDate(step),
                            icon: const Icon(Icons.close_rounded, size: 18, color: AppTheme.danger),
                          ),
                        ],
                        if (step.plannedDate != null) ...[
                          const SizedBox(width: 6),
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: widget.editable
                                ? () => setState(() {
                                      step.notifyEnabled = !step.notifyEnabled;
                                      if (step.notifyEnabled && !step.notifyProduction && !step.notifyOwner) {
                                        step.notifyProduction = true;
                                        step.notifyOwner = true;
                                      }
                                      _dirty = true;
                                    })
                                : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: step.notifyEnabled
                                    ? AppTheme.warning.withValues(alpha: 0.14)
                                    : Colors.black.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: step.notifyEnabled ? AppTheme.warning : Colors.black12,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    step.notifyEnabled
                                        ? Icons.notifications_active_rounded
                                        : Icons.notifications_off_outlined,
                                    size: 16,
                                    color: step.notifyEnabled ? AppTheme.warning : AppTheme.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    step.notifyEnabled ? 'Notify ON' : 'Notify OFF',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: step.notifyEnabled ? AppTheme.woodDark : AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (step.plannedDate != null && step.notifyEnabled) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FilterChip(
                            visualDensity: VisualDensity.compact,
                            label: const Text('Production Team', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                            selected: step.notifyProduction,
                            onSelected: widget.editable
                                ? (v) => setState(() {
                                      step.notifyProduction = v;
                                      if (!step.notifyProduction && !step.notifyOwner) {
                                        step.notifyEnabled = false;
                                      }
                                      _dirty = true;
                                    })
                                : null,
                          ),
                          FilterChip(
                            visualDensity: VisualDensity.compact,
                            label: const Text('Owner App', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                            selected: step.notifyOwner,
                            onSelected: widget.editable
                                ? (v) => setState(() {
                                      step.notifyOwner = v;
                                      if (!step.notifyProduction && !step.notifyOwner) {
                                        step.notifyEnabled = false;
                                      }
                                      _dirty = true;
                                    })
                                : null,
                          ),
                          if (widget.editable)
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              avatar: const Icon(Icons.edit_note_rounded, size: 15, color: AppTheme.woodPrimary),
                              label: Text(
                                step.notifyMessage.isNotEmpty ? 'Edit Note' : 'Add Note',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                              onPressed: () => _editStepNotifyNote(step),
                            ),
                        ],
                      ),
                      if (step.notifyMessage.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Text(
                            'Note: ${step.notifyMessage}',
                            style: const TextStyle(fontSize: 11.5, color: AppTheme.woodPrimary, fontStyle: FontStyle.italic),
                          ),
                        ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _stepFilterChip(String key, String label, {bool danger = false}) {
    final selected = _stepFilter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : (danger ? AppTheme.danger : AppTheme.woodDark),
          ),
        ),
        selected: selected,
        showCheckmark: false,
        selectedColor: danger ? AppTheme.danger : AppTheme.woodPrimary,
        backgroundColor: danger ? const Color(0xFFFFEBEE) : const Color(0xFFF6EFE6),
        side: BorderSide(color: danger ? AppTheme.danger.withValues(alpha: 0.5) : AppTheme.border),
        onSelected: (_) => setState(() => _stepFilter = key),
      ),
    );
  }

  Widget _buildNotificationsTab() {
    final autoSteps = _steps.where((s) => s.plannedDate != null && s.notifyEnabled).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
      children: [
        if (widget.editable) ...[
          UiKit.cardContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiKit.sectionHeader(Icons.add_alert_rounded, 'Create Scheduled Notification'),
                const SizedBox(height: 4),
                const Text(
                  'On the chosen date, this notification is automatically sent to Production Team & Owner App.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  key: ValueKey('notif_proc_$_notifProcessSno'),
                  initialValue: _notifProcessSno,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Link to Process (Optional)',
                    prefixIcon: Icon(Icons.playlist_add_check_rounded),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('General Order Notification'),
                    ),
                    ..._steps.map((s) {
                      final dText = s.plannedDate != null
                          ? ' (${DateFormat('dd.MM.yy').format(s.plannedDate!)})'
                          : '';
                      return DropdownMenuItem<int?>(
                        value: s.sNo,
                        child: Text(
                          '${s.sNo}. ${s.processName}$dText',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }),
                  ],
                  onChanged: _onSelectNotifProcess,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _notifDate,
                        firstDate: DateTime(2024),
                        lastDate: DateTime.now().add(const Duration(days: 730)),
                        helpText: 'Select Notification Date',
                      );
                      if (picked != null) {
                        setState(() => _notifDate = DateTime(picked.year, picked.month, picked.day));
                      }
                    },
                    icon: const Icon(Icons.event_rounded, size: 18, color: AppTheme.woodPrimary),
                    label: Text(
                      'Notification Date: ${DateFormat('dd MMM yyyy (yyyy-MM-dd)').format(_notifDate)}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _notifTitleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notification Title',
                    hintText: 'e.g. Complete Seasoning 1st Stage today',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _notifMessageCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Message / Instructions',
                    hintText: 'Instructions sent to Production Team & Owner on that date',
                    prefixIcon: Icon(Icons.message_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Send Notification To:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.woodDark),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilterChip(
                      avatar: const Icon(Icons.engineering_rounded, size: 16),
                      label: const Text('Production Team'),
                      selected: _notifToProd,
                      onSelected: (v) => setState(() => _notifToProd = v),
                    ),
                    FilterChip(
                      avatar: const Icon(Icons.admin_panel_settings_rounded, size: 16),
                      label: const Text('Owner App'),
                      selected: _notifToOwner,
                      onSelected: (v) => setState(() => _notifToOwner = v),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.woodPrimary),
                    onPressed: _creatingNotif ? null : _createCustomNotification,
                    icon: _creatingNotif
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.notifications_active_rounded, size: 18),
                    label: Text(_creatingNotif ? 'Creating...' : 'Create Notification'),
                  ),
                ),
              ],
            ),
          ),
        ],

        UiKit.sectionHeader(
          Icons.schedule_send_rounded,
          'Custom Scheduled Notifications (${_scheduledNotifications.length})',
        ),
        const SizedBox(height: 8),
        if (_scheduledNotifications.isEmpty)
          UiKit.cardContainer(
            child: const Text(
              'No custom notifications created for this order yet.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
            ),
          )
        else
          ..._scheduledNotifications.map((sn) {
            final isSent = sn['is_sent'] == 1 || sn['is_sent'] == true;
            final toProd = sn['send_to_production'] == 1 || sn['send_to_production'] == true;
            final toOwner = sn['send_to_owner'] == 1 || sn['send_to_owner'] == true;
            final id = int.tryParse('${sn['id']}') ?? 0;

            return UiKit.cardContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      UiKit.iconChip(
                        Icons.event_rounded,
                        'Date: ${sn['notify_date'] ?? '-'}',
                        color: AppTheme.woodPrimary,
                      ),
                      const SizedBox(width: 6),
                      UiKit.iconChip(
                        isSent ? Icons.check_circle_rounded : Icons.schedule_rounded,
                        isSent ? 'Sent' : 'Scheduled',
                        color: isSent ? AppTheme.success : AppTheme.info,
                      ),
                      const Spacer(),
                      if (widget.editable && id > 0)
                        IconButton(
                          tooltip: 'Delete Notification',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _deleteCustomNotification(id),
                          icon: const Icon(Icons.delete_outline_rounded, size: 19, color: AppTheme.danger),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${sn['title'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppTheme.woodDark),
                  ),
                  if ((sn['process_name'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Process #${sn['process_s_no'] ?? ''}: ${sn['process_name']}',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.woodPrimary),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text('${sn['message'] ?? ''}', style: const TextStyle(fontSize: 12.5, color: Colors.black87)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      if (toProd) UiKit.iconChip(Icons.engineering_rounded, 'Production Team', color: AppTheme.info),
                      if (toOwner) UiKit.iconChip(Icons.admin_panel_settings_rounded, 'Owner App', color: AppTheme.warning),
                    ],
                  ),
                ],
              ),
            );
          }),

        const SizedBox(height: 8),
        UiKit.sectionHeader(
          Icons.notifications_rounded,
          'Auto Process-Date Notifications (${autoSteps.length})',
        ),
        const SizedBox(height: 8),
        if (autoSteps.isEmpty)
          UiKit.cardContainer(
            child: const Text(
              'No process-date notifications enabled yet. Set dates in the "Process Dates" tab and save.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
            ),
          )
        else
          ...autoSteps.map((s) {
            final dStr = s.plannedDate != null ? DateFormat('dd MMM yyyy').format(s.plannedDate!) : '-';
            return UiKit.cardContainer(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: (s.isRedAlert ? AppTheme.danger : (s.isDone ? AppTheme.success : AppTheme.warning))
                        .withValues(alpha: 0.14),
                    child: Icon(
                      s.isDone
                          ? Icons.check_circle_rounded
                          : (s.isRedAlert ? Icons.warning_amber_rounded : Icons.notifications_active_rounded),
                      size: 17,
                      color: s.isRedAlert ? AppTheme.danger : (s.isDone ? AppTheme.success : AppTheme.warning),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s.sNo}. ${s.processName}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            UiKit.iconChip(Icons.event_rounded, dStr, color: s.isRedAlert ? AppTheme.danger : AppTheme.woodPrimary),
                            if (s.notifyProduction) UiKit.iconChip(Icons.engineering_rounded, 'Prod', color: AppTheme.info),
                            if (s.notifyOwner) UiKit.iconChip(Icons.admin_panel_settings_rounded, 'Owner', color: AppTheme.warning),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final jobId = (_order?['job_id'] ?? widget.initialJobId ?? 'Order #${widget.orderId}').toString();
    final custName = (_order?['customer_name'] ?? '').toString().trim();
    final redSteps = _steps.where((s) => s.isRedAlert).toList();
    final datedCount = _steps.where((s) => s.plannedDate != null).length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.editable ? 'Process Dates & Notifications' : 'Process Schedule & Alerts',
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppTheme.textDark),
            ),
            Text(
              custName.isNotEmpty ? '$jobId • $custName' : jobId,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
            ),
          ],
        ),
        actions: [
          IconButton(tooltip: 'Refresh', onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: AppTheme.info,
          labelColor: AppTheme.info,
          unselectedLabelColor: AppTheme.textMuted,
          tabs: [
            Tab(icon: const Icon(Icons.calendar_month_rounded, size: 18), text: 'Process Dates ($datedCount/31)'),
            Tab(
              icon: const Icon(Icons.notifications_active_rounded, size: 18),
              text: 'Notifications (${_scheduledNotifications.length})',
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildRedAlertBanner(redSteps),
                Expanded(
                  child: TabBarView(
                    controller: _tabCtrl,
                    children: [
                      _buildProcessDatesTab(),
                      _buildNotificationsTab(),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: widget.editable && !_loading
          ? AnimatedBuilder(
              animation: _tabCtrl,
              builder: (_, __) {
                if (_tabCtrl.index != 0) return const SizedBox.shrink();
                return SafeArea(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: const Border(top: BorderSide(color: AppTheme.border)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, -3),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _dirty ? AppTheme.success : AppTheme.woodPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _savingSchedule ? null : _saveSchedule,
                      icon: _savingSchedule
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.save_rounded),
                      label: Text(
                        _savingSchedule
                            ? 'Saving Process Dates & Notifications...'
                            : (_dirty
                                ? 'Save Process Dates & Notifications ($datedCount set)'
                                : 'Save Process Dates & Notifications'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                );
              },
            )
          : null,
    );
  }
}
