import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_theme.dart';
import '../../services/api_service.dart';
import '../../widgets/job_wise_status_table.dart';
import '../../widgets/process_steps_table.dart';
import '../../widgets/ui_kit.dart';
import 'order_process_schedule_screen.dart';

class LiveProductionTrackerTab extends StatefulWidget {
  const LiveProductionTrackerTab({super.key});

  @override
  State<LiveProductionTrackerTab> createState() => _LiveProductionTrackerTabState();
}

class _LiveProductionTrackerTabState extends State<LiveProductionTrackerTab> {
  List<Map<String, dynamic>> _allOrders = [];
  bool _loading = true;
  bool _onlyPending = false;
  bool _onlyDelayed = false;
  bool _onlyBlockers = false;
  bool _onlyRedAlerts = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _isRedAlert(Map<String, dynamic> o) => (int.tryParse('${o['red_alert_count']}') ?? 0) > 0;
  bool _isPending(Map<String, dynamic> o) =>
      o['is_pending'] == true || (int.tryParse('${o['current_stage']}') ?? 1) < 8;
  bool _isDelayed(Map<String, dynamic> o) =>
      o['is_delivery_reached'] == true || o['is_delayed'] == true;
  bool _isBlocker(Map<String, dynamic> o) => o['has_blocker'] == 1 || o['has_blocker'] == true;

  List<Map<String, dynamic>> get _filteredOrders {
    return _allOrders.where((o) {
      if (_onlyPending && !_isPending(o)) return false;
      if (_onlyDelayed && !_isDelayed(o)) return false;
      if (_onlyBlockers && !_isBlocker(o)) return false;
      if (_onlyRedAlerts && !_isRedAlert(o)) return false;
      return true;
    }).toList();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.instance.get('/orders');
      if (!mounted) return;
      final raw = (data['orders'] as List?) ?? [];
      setState(() {
        _allOrders = raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _shareWhatsApp(Map<String, dynamic> order) async {
    final mobile = (order['customer_mobile'] ?? '').toString().replaceAll(RegExp(r'\D'), '');
    final msg = Uri.encodeComponent(
      'Hello ${order['customer_name']}, update on your Wooden Door order (${order['job_id']}): '
      'Current Stage is "${order['current_stage_name']}" (${order['current_stage']}/8). '
      'Expected Delivery: ${order['expected_delivery_date']}.',
    );
    final url = Uri.parse('https://wa.me/91$mobile?text=$msg');
    try {
      if (kIsWeb) {
        await launchUrl(url, mode: LaunchMode.platformDefault, webOnlyWindowName: '_blank');
      } else if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  Future<void> _openTimeline(int orderId) async {
    try {
      final res = await ApiService.instance.get('/orders/$orderId');
      final order = Map<String, dynamic>.from(res['order'] as Map);
      if (!mounted) return;
      final history = (order['stage_history'] as List?) ?? [];
      final photos = (order['progress_photos'] as List?) ?? [];
      final processSteps = (order['process_steps'] as List?) ?? [];
      final redAlertCount = int.tryParse('${order['red_alert_count']}') ?? 0;
      final redAlertSteps = (order['red_alert_steps'] as List?) ?? [];
      final role = ApiService.instance.role.toLowerCase();
      final canSchedule = role == 'admin';
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.88,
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
              UiKit.sectionHeader(Icons.update_rounded, '${order['job_id']} • Latest Production Status'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  UiKit.iconChip(Icons.person_rounded, '${order['customer_name']}'),
                  UiKit.iconChip(Icons.phone_rounded, '${order['customer_mobile']}', color: AppTheme.info),
                  UiKit.iconChip(Icons.calendar_today_rounded, 'Order Date: ${UiKit.formatDate(order['created_at'])}',
                      color: AppTheme.textMuted),
                  UiKit.iconChip(Icons.event_available_rounded, 'Delivery: ${order['expected_delivery_date']}',
                      color: AppTheme.warning),
                ],
              ),
              const SizedBox(height: 14),
              if (redAlertCount > 0)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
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
                              'RED ALERT: $redAlertCount Process(es) Missed 9:00 PM Deadline',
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
              if (order['has_blocker'] == 1)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 14),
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
              LatestProcessStatusCard(
                order: order,
                steps: processSteps,
              ),
              if (canSchedule) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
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
                          ),
                        ),
                      );
                      _load();
                    },
                    icon: const Icon(Icons.calendar_month_rounded, size: 17),
                    label: const Text('Set Process Dates & Notifications'),
                  ),
                ),
              ],
              if (history.isNotEmpty) ...[
                const SizedBox(height: 14),
                UiKit.sectionHeader(Icons.history_rounded, 'Timestamped Updates'),
                const SizedBox(height: 8),
                ...history.map((h) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 15,
                        backgroundColor: (h['is_blocker'] == 1 ? AppTheme.danger : AppTheme.woodPrimary).withValues(alpha: 0.12),
                        child: Icon(
                          h['is_blocker'] == 1 ? Icons.report_problem_rounded : Icons.schedule_rounded,
                          size: 16,
                          color: h['is_blocker'] == 1 ? AppTheme.danger : AppTheme.woodPrimary,
                        ),
                      ),
                      title: Text('${h['stage_name']} — ${h['notes'] ?? ''}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${h['created_at']} ${h['updated_by_name'] != null ? "• ${h['updated_by_name']}" : ""}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    )),
              ],
              if (photos.isNotEmpty) ...[
                const SizedBox(height: 12),
                UiKit.sectionHeader(Icons.photo_camera_rounded, 'Workshop Progress Photos'),
                const SizedBox(height: 10),
                SizedBox(
                  height: 130,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: photos.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final p = photos[i];
                      return Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              ApiService.instance.mediaUrl(p['photo_url']?.toString()),
                              width: 120,
                              height: 95,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 120,
                                height: 95,
                                color: AppTheme.bg,
                                child: const Icon(Icons.broken_image_rounded),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text('${p['stage_name']}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Widget _statusFilterPill({
    required IconData icon,
    required String label,
    required int count,
    required bool selected,
    required Color tintBg,
    required Color tintBorder,
    required Color tintFg,
    required Color activeBg,
    required VoidCallback onTap,
  }) {
    final bg = selected ? activeBg : tintBg;
    final fg = selected ? Colors.white : tintFg;
    final border = selected ? activeBg : tintBorder;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14.5, color: fg),
            const SizedBox(width: 5),
            Text(
              '$label ($count)',
              style: TextStyle(
                fontSize: 11.8,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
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
            const SizedBox(width: 4.5),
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

  @override
  Widget build(BuildContext context) {
    final redCount = _allOrders.where(_isRedAlert).length;
    final pendingCount = _allOrders.where(_isPending).length;
    final delayedCount = _allOrders.where(_isDelayed).length;
    final blockerCount = _allOrders.where(_isBlocker).length;
    final orders = _filteredOrders;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _statusFilterPill(
                        icon: Icons.notification_important_rounded,
                        label: 'Red Alert',
                        count: redCount,
                        selected: _onlyRedAlerts,
                        tintBg: const Color(0xFFFEE2E2),
                        tintBorder: const Color(0xFFFECACA),
                        tintFg: const Color(0xFFB91C1C),
                        activeBg: AppTheme.danger,
                        onTap: () => setState(() => _onlyRedAlerts = !_onlyRedAlerts),
                      ),
                      const SizedBox(width: 8),
                      _statusFilterPill(
                        icon: Icons.hourglass_bottom_rounded,
                        label: 'Pending',
                        count: pendingCount,
                        selected: _onlyPending,
                        tintBg: const Color(0xFFFEF3C7),
                        tintBorder: const Color(0xFFFDE68A),
                        tintFg: const Color(0xFFB45309),
                        activeBg: AppTheme.warning,
                        onTap: () => setState(() => _onlyPending = !_onlyPending),
                      ),
                      const SizedBox(width: 8),
                      _statusFilterPill(
                        icon: Icons.warning_amber_rounded,
                        label: 'Delivery Reached',
                        count: delayedCount,
                        selected: _onlyDelayed,
                        tintBg: Colors.white,
                        tintBorder: AppTheme.border,
                        tintFg: const Color(0xFF475569),
                        activeBg: AppTheme.danger,
                        onTap: () => setState(() => _onlyDelayed = !_onlyDelayed),
                      ),
                      const SizedBox(width: 8),
                      _statusFilterPill(
                        icon: Icons.report_problem_rounded,
                        label: 'Blockers',
                        count: blockerCount,
                        selected: _onlyBlockers,
                        tintBg: Colors.white,
                        tintBorder: AppTheme.border,
                        tintFg: const Color(0xFF475569),
                        activeBg: AppTheme.warning,
                        onTap: () => setState(() => _onlyBlockers = !_onlyBlockers),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.border),
                ),
                child: IconButton(
                  tooltip: 'Refresh',
                  constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                  padding: EdgeInsets.zero,
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded, size: 19, color: Color(0xFF475569)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : orders.isEmpty
                  ? const Center(child: Text('No active production jobs match this filter.'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                        itemCount: orders.length,
                        itemBuilder: (ctx, i) {
                          final o = orders[i];
                          final stage = int.tryParse('${o['current_stage']}') ?? 1;
                          final doneSteps = int.tryParse('${o['process_done_count']}') ?? 0;
                          final totalSteps = int.tryParse('${o['process_total_steps']}') ?? 31;
                          final progressRatio = stage == 8 ? 1.0 : (doneSteps / totalSteps).clamp(0.0, 1.0);
                          final isDelayed = o['is_delivery_reached'] == true || o['is_delayed'] == true;
                          final hasBlocker = o['has_blocker'] == 1;
                          final redAlertCount = int.tryParse('${o['red_alert_count']}') ?? 0;
                          final redSteps = (o['red_alert_steps'] as List?) ?? [];
                          final hasRedAlert = redAlertCount > 0;
                          final firstRedStep = redSteps.isNotEmpty && redSteps.first is Map ? redSteps.first as Map : null;
                          final isDone = stage == 8;
                          final prodMember = (o['assigned_production_user_name'] ?? '').toString().trim();
                          final prodPlace = (o['production_place'] ?? '').toString().trim();
                          final orderDateText = UiKit.formatDate(o['created_at']);
                          final imageUrl = (o['ai_output_image_url'] ?? '').toString().trim();

                          return InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _openTimeline(o['id'] as int),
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
                                  if (hasRedAlert)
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
                                          const Icon(Icons.notification_important_rounded, color: Colors.white, size: 15),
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
                                  // Header + Chips on Left, Carved Door Thumbnail Preview on Right
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 5,
                                              crossAxisAlignment: WrapCrossAlignment.center,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFF27272A),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Text(
                                                    '${o['job_id']}',
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.w800,
                                                      fontSize: 11.5,
                                                      color: Color(0xFFFDE68A),
                                                    ),
                                                  ),
                                                ),
                                                _softPill(
                                                  text: 'Delivery: ${o['expected_delivery_date'] ?? '-'}',
                                                  bg: isDelayed ? const Color(0xFFFEE2E2) : const Color(0xFFEAF0F6),
                                                  fg: isDelayed ? const Color(0xFFB91C1C) : const Color(0xFF334155),
                                                ),
                                                if (isDelayed)
                                                  _softPill(
                                                    icon: Icons.warning_amber_rounded,
                                                    text: 'Delivery Reached',
                                                    bg: const Color(0xFFFEE2E2),
                                                    fg: const Color(0xFFB91C1C),
                                                  ),
                                                if (hasBlocker)
                                                  _softPill(
                                                    icon: Icons.warning_rounded,
                                                    text: 'Blocker',
                                                    bg: const Color(0xFFFEF3C7),
                                                    fg: const Color(0xFFB45309),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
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
                                                _softPill(
                                                  icon: Icons.door_front_door_rounded,
                                                  text: '${o['woodwork_category']}',
                                                  bg: const Color(0xFFF1EFEA),
                                                  fg: const Color(0xFF44403C),
                                                ),
                                                _softPill(
                                                  icon: Icons.forest_rounded,
                                                  text: '${o['wood_species']}',
                                                  bg: const Color(0xFFF1EFEA),
                                                  fg: const Color(0xFF44403C),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 5,
                                              children: [
                                                _softPill(
                                                  icon: Icons.calendar_today_rounded,
                                                  text: 'Order Date: $orderDateText',
                                                  bg: const Color(0xFFEAF0F6),
                                                  fg: const Color(0xFF334155),
                                                ),
                                                if (prodMember.isNotEmpty)
                                                  _softPill(
                                                    icon: Icons.engineering_rounded,
                                                    text: prodMember,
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
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          width: 58,
                                          height: 82,
                                          padding: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF8FAFC),
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(color: AppTheme.border),
                                          ),
                                          child: imageUrl.isNotEmpty
                                              ? Image.network(
                                                  ApiService.instance.mediaUrl(imageUrl),
                                                  fit: BoxFit.contain,
                                                  errorBuilder: (_, __, ___) => const Icon(
                                                    Icons.door_front_door_rounded,
                                                    size: 28,
                                                    color: AppTheme.woodPrimary,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.door_front_door_rounded,
                                                  size: 28,
                                                  color: AppTheme.woodPrimary,
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  // High-Contrast Blue Progress Bar on Clean Surface
                                  Container(
                                    padding: const EdgeInsets.all(11),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppTheme.border.withValues(alpha: 0.7)),
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              UiKit.stageIcon(stage),
                                              size: 17,
                                              color: isDone ? AppTheme.success : const Color(0xFF475569),
                                            ),
                                            const SizedBox(width: 7),
                                            Expanded(
                                              child: Text(
                                                'Process $doneSteps/$totalSteps • ${o['current_stage_name']}',
                                                style: TextStyle(
                                                  fontSize: 12.2,
                                                  fontWeight: FontWeight.w700,
                                                  color: isDone ? AppTheme.success : AppTheme.textDark,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${(progressRatio * 100).round()}%',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: isDone ? AppTheme.success : AppTheme.info,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: LinearProgressIndicator(
                                            value: progressRatio,
                                            minHeight: 7,
                                            color: isDone ? AppTheme.success : AppTheme.info,
                                            backgroundColor: const Color(0xFFE2E8F0),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  JobWiseStatusTable(order: o),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton.icon(
                                        style: TextButton.styleFrom(
                                          foregroundColor: const Color(0xFF334155),
                                        ),
                                        onPressed: () => _shareWhatsApp(o),
                                        icon: const Icon(Icons.share_rounded, size: 16),
                                        label: const Text(
                                          'Notify Customer',
                                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                        ),
                                      ),
                                    ],
                                  ),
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
