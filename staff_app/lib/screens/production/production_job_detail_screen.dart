import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/pdf_service.dart';
import '../../widgets/door_pictorial_guide.dart';
import '../../widgets/process_steps_table.dart';
import '../../widgets/ui_kit.dart';
import '../sales/order_form_helpers.dart';

class ProductionJobDetailScreen extends StatefulWidget {
  final int jobId;
  const ProductionJobDetailScreen({super.key, required this.jobId});

  @override
  State<ProductionJobDetailScreen> createState() => _ProductionJobDetailScreenState();
}

class _ProductionJobDetailScreenState extends State<ProductionJobDetailScreen> {
  Map<String, dynamic>? _job;
  bool _loading = true;
  bool _updating = false;
  int? _busyProcessSno;
  final GlobalKey _specsSectionKey = GlobalKey();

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

  bool _isStepDone(Map<String, dynamic> row) {
    final a = (row['actual_date'] ?? '').toString().trim();
    return row['is_done'] == true || (a.isNotEmpty && a != '-' && a != 'null');
  }

  bool _isStepRedAlert(Map<String, dynamic> row) {
    if (_isStepDone(row)) return false;
    if (row['is_red_alert'] == true) return true;
    final d = _parseStepDate(row);
    if (d == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return d.isBefore(today) || (d == today && now.hour >= 21);
  }

  bool _isStepDueToday(Map<String, dynamic> row) {
    if (_isStepDone(row) || _isStepRedAlert(row)) return false;
    if (row['is_due_today'] == true) return true;
    final d = _parseStepDate(row);
    if (d == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return d == today && now.hour < 21;
  }

  void _scrollToSpecs() {
    final ctx = _specsSectionKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.get('/production/jobs/${widget.jobId}');
      setState(() => _job = Map<String, dynamic>.from(res['job'] as Map));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateProcessStep(int sNo, {String? planningDate, String? actualDate}) async {
    setState(() => _busyProcessSno = sNo);
    try {
      final body = <String, dynamic>{'s_no': sNo};
      if (planningDate != null) body['planning_date'] = planningDate;
      if (actualDate != null) body['actual_date'] = actualDate;

      final res = await ApiService.instance.post('/production/jobs/${widget.jobId}/process', body);
      setState(() => _job = Map<String, dynamic>.from(res['job'] as Map));
      if (mounted) {
        final savedVal = (actualDate ?? planningDate ?? '').trim();
        final msg = savedVal.isEmpty
            ? 'Row $sNo cleared • Status: ${_job?['current_stage_name'] ?? ''}'
            : 'Row $sNo saved ($savedVal) • Status: ${_job?['current_stage_name'] ?? ''}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.success,
            content: Text(msg),
          ),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busyProcessSno = null);
    }
  }

  Future<void> _reportBlocker() async {
    final ctrl = TextEditingController();
    final hasBlocker = _job?['has_blocker'] == 1;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(hasBlocker ? 'Resolve Workshop Blocker?' : 'Report Issue / Hold'),
        content: hasBlocker
            ? Text('Current blocker: ${_job?['blocker_note']}\nMark as resolved?')
            : TextField(
                controller: ctrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Describe issue (e.g., timber shortage, missing hardware)',
                ),
              ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: hasBlocker ? AppTheme.success : AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(hasBlocker ? 'Resolve Blocker' : 'Notify Owner'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      final res = await ApiService.instance.post('/production/jobs/${widget.jobId}/blocker', {
        'resolved': hasBlocker,
        'blocker_note': ctrl.text.trim(),
      });
      setState(() => _job = Map<String, dynamic>.from(res['job'] as Map));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _uploadProgressPhoto(ImageSource source) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: source, imageQuality: 80);
    if (file == null) return;

    final captionCtrl = TextEditingController(text: 'Completed ${_job?['current_stage_name'] ?? ''}');
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Upload Workshop Progress Photo'),
        content: TextField(controller: captionCtrl, decoration: const InputDecoration(labelText: 'Caption')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Upload')),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _updating = true);
    try {
      final bytes = await file.readAsBytes();
      await ApiService.instance.uploadMultipart(
        endpoint: '/production/jobs/${widget.jobId}/photos',
        fileField: 'photo',
        fileBytes: bytes,
        filename: file.name,
        fields: {
          'stage_number': '${_job?['current_stage'] ?? 1}',
          'caption': captionCtrl.text.trim(),
        },
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Workshop progress photo uploaded!')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  void _openZoomViewer(String imageUrl) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.5,
              child: Center(child: Image.network(imageUrl, fit: BoxFit.contain)),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _job == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Job Specs')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final job = _job!;
    final refDesigns = (job['reference_designs'] as List?) ?? [];
    final photos = (job['progress_photos'] as List?) ?? [];
    final processSteps = ((job['process_steps'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final trackableSteps = processSteps.where((s) => (int.tryParse('${s['s_no']}') ?? 0) >= 6).toList();
    final redAlertSteps = trackableSteps.where(_isStepRedAlert).toList();
    final dueTodaySteps = trackableSteps.where(_isStepDueToday).toList();
    final aiUrl = ApiService.instance.mediaUrl(job['ai_output_image_url']?.toString());

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.handyman_rounded, color: AppTheme.brass, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Job ${job['job_id']}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Jump to Door Design & Specs',
            onPressed: _scrollToSpecs,
            icon: const Icon(Icons.architecture_rounded),
          ),
          IconButton(
            tooltip: 'Reprint Technical Job Sheet',
            onPressed: () => PdfService.printWorkshopJobSheet(job, context: context),
            icon: const Icon(Icons.print_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            // Target Date & Privacy Header
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppTheme.woodDark, AppTheme.woodPrimary]),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.brass.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.event_available_rounded, color: AppTheme.brass, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Target Delivery: ${job['expected_delivery_date']}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                        const Text('Technical Workshop View • Door Specs Only',
                            style: TextStyle(color: Colors.white70, fontSize: 11.5)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: UiKit.priorityColor(job['priority']?.toString()),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('${job['priority']}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Persistent RED ALERT Card — stays visible until overdue process(es) are marked Done
            if (redAlertSteps.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.danger, width: 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.danger.withValues(alpha: 0.14),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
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
                                'RED ALERT • ${redAlertSteps.length} Process(es) Overdue (Past 9:00 PM)',
                                style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w900, fontSize: 13.5),
                              ),
                              const Text(
                                'Alert stays active in Production & Sales Apps until marked Done.',
                                style: TextStyle(fontSize: 11, color: Color(0xFF7F1D1D)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...redAlertSteps.map((rs) {
                      final sNo = int.tryParse('${rs['s_no']}') ?? 0;
                      final isBusy = _busyProcessSno == sNo;
                      final planDisp = (rs['planning_date'] ?? rs['planned_date_iso'] ?? '-').toString();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: AppTheme.danger.withValues(alpha: 0.45)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '#$sNo. ${rs['process_name']}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                      color: Color(0xFF991B1B),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Set Date: $planDisp • Missed 9:00 PM deadline',
                                    style: const TextStyle(fontSize: 11, color: AppTheme.danger, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.success,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: isBusy ? null : () => _updateProcessStep(sNo, actualDate: _todayShort()),
                              icon: isBusy
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.check_circle_rounded, size: 16),
                              label: const Text('Done', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),

            // Today's Scheduled Processes (Before 9:00 PM)
            if (dueTodaySteps.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E6),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.warning.withValues(alpha: 0.65), width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.schedule_rounded, color: AppTheme.warning, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Due Today (${dueTodaySteps.length}) — Complete before 9:00 PM',
                            style: const TextStyle(color: AppTheme.woodDark, fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...dueTodaySteps.map((ds) {
                      final sNo = int.tryParse('${ds['s_no']}') ?? 0;
                      final isBusy = _busyProcessSno == sNo;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.warning.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '#$sNo. ${ds['process_name']} (${ds['planning_date'] ?? 'Today'})',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.success,
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: isBusy ? null : () => _updateProcessStep(sNo, actualDate: _todayShort()),
                              icon: isBusy
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.check_rounded, size: 16),
                              label: const Text('Done', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),

            if (job['has_blocker'] == 1)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.danger.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: AppTheme.danger),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('ACTIVE BLOCKER: ${job['blocker_note']}',
                          style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),

            // 36-Row Process List with Set Dates & One-Tap Done (placed right up front!)
            UiKit.cardContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UiKit.sectionHeader(
                    Icons.playlist_add_check_rounded,
                    'Process List & Set Dates',
                    trailing: TextButton.icon(
                      onPressed: _reportBlocker,
                      icon: Icon(
                        job['has_blocker'] == 1 ? Icons.check_circle_rounded : Icons.report_problem_rounded,
                        size: 16,
                        color: job['has_blocker'] == 1 ? AppTheme.success : AppTheme.danger,
                      ),
                      label: Text(
                        job['has_blocker'] == 1 ? 'Resolve' : 'Flag Issue',
                        style: TextStyle(color: job['has_blocker'] == 1 ? AppTheme.success : AppTheme.danger),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ProcessStepsTable(
                    steps: processSteps,
                    editable: true,
                    busySno: _busyProcessSno,
                    onUpdateStep: _updateProcessStep,
                  ),
                ],
              ),
            ),

            // Zoomable Final AI Output Design
            KeyedSubtree(
              key: _specsSectionKey,
              child: aiUrl.isNotEmpty
                  ? UiKit.cardContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiKit.sectionHeader(
                            Icons.door_front_door_rounded,
                            'Final AI Output Design',
                            trailing: UiKit.iconChip(Icons.zoom_in_rounded, 'Tap to Zoom', color: AppTheme.info),
                          ),
                          const SizedBox(height: 10),
                          GestureDetector(
                            onTap: () => _openZoomViewer(aiUrl),
                            child: Center(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  width: double.infinity,
                                  color: Colors.white,
                                  padding: const EdgeInsets.all(10),
                                  child: Image.network(
                                    aiUrl,
                                    height: 320,
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.high,
                                    errorBuilder: (_, __, ___) =>
                                        const SizedBox(height: 120, child: Icon(Icons.door_front_door_rounded, size: 54)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),

            // Icon-Referenced Measurements & Technical Specs ONLY (Multi-Job Aware)
            ...(() {
              final jobsList = OrderFormHelpers.normalizeOrderJobs(job);
              final orderCustomFields = OrderFormHelpers.extractCustomFieldsList(job['custom_fields'])
                  .where((cf) => cf['show_in_workshop'] != false)
                  .toList();
              final branchName = (job['branch_name'] ?? '').toString().trim();

              return [
                UiKit.cardContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiKit.sectionHeader(
                        Icons.architecture_rounded,
                        jobsList.length > 1
                            ? 'Measurements & Door Specs (${jobsList.length} Jobs)'
                            : 'Measurements & Door Specs',
                        trailing: branchName.isNotEmpty
                            ? UiKit.iconChip(Icons.store_mall_directory_rounded, branchName, color: AppTheme.woodDark)
                            : null,
                      ),
                      const SizedBox(height: 12),
                      if (jobsList.length <= 1) ...[
                        LayoutBuilder(
                          builder: (ctx, constraints) {
                            final cols = constraints.maxWidth > 720 ? 4 : 2;
                            return GridView(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                mainAxisExtent: 82,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                              ),
                              children: [
                                UiKit.specTile(Icons.door_front_door_rounded, 'Woodwork Type', '${job['woodwork_category']}'),
                                UiKit.specTile(Icons.straighten_rounded, 'Dimensions', '${job['width_inches']}" W × ${job['height_inches']}" H'),
                                UiKit.specTile(Icons.crop_square_rounded, 'Frame Section', '${job['frame_section']}'),
                                UiKit.specTile(Icons.layers_rounded, 'Thickness', '${job['door_thickness']}'),
                                UiKit.specTile(Icons.view_column_rounded, 'Leaf Type', '${job['leaf_type']}'),
                                UiKit.specTile(Icons.forest_rounded, 'Wood Species', '${job['wood_species']}'),
                                UiKit.specTile(Icons.palette_rounded, 'Polish Shade', '${job['polish_shade']}'),
                                UiKit.specTile(Icons.inventory_2_rounded, 'Quantity', '${job['quantity']} Unit(s)'),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        UiKit.specTile(Icons.auto_awesome_rounded, 'Carving Pattern', '${job['carving_pattern'] ?? '-'}'),
                        const SizedBox(height: 8),
                        UiKit.specTile(Icons.vpn_key_rounded, 'Hardware Cutouts', '${job['hardware'] ?? '-'}'),
                        ...OrderFormHelpers.extractCustomFieldsList(jobsList.first['custom_fields'])
                            .where((cf) => cf['show_in_workshop'] != false)
                            .map((cf) => Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: UiKit.specTile(Icons.tune_rounded, '${cf['label']}', '${cf['value']}'),
                                )),
                      ] else ...[
                        ...jobsList.asMap().entries.map((entry) {
                          final idx = entry.key + 1;
                          final j = entry.value;
                          final jCustom = OrderFormHelpers.extractCustomFieldsList(j['custom_fields'])
                              .where((cf) => cf['show_in_workshop'] != false)
                              .toList();
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAF6EE),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Job #$idx • ${j['woodwork_category']} (${j['width_inches']}" × ${j['height_inches']}") • Qty ${j['quantity'] ?? 1}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppTheme.woodDark),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    UiKit.iconChip(Icons.forest_rounded, '${j['wood_species']}'),
                                    UiKit.iconChip(Icons.crop_square_rounded, '${j['frame_section']}'),
                                    UiKit.iconChip(Icons.layers_rounded, '${j['door_thickness']}'),
                                    UiKit.iconChip(Icons.view_column_rounded, '${j['leaf_type']}'),
                                    UiKit.iconChip(Icons.palette_rounded, '${j['polish_shade']}'),
                                  ],
                                ),
                                if ((j['carving_pattern'] ?? '').toString().trim().isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text('Carving: ${j['carving_pattern']}', style: const TextStyle(fontSize: 12)),
                                  ),
                                if ((j['hardware'] ?? '').toString().trim().isNotEmpty)
                                  Text('Hardware: ${j['hardware']}', style: const TextStyle(fontSize: 12)),
                                if ((j['workshop_notes'] ?? j['custom_notes'] ?? '').toString().trim().isNotEmpty)
                                  Text('Notes: ${j['workshop_notes'] ?? j['custom_notes']}',
                                      style: const TextStyle(fontSize: 12, color: AppTheme.woodPrimary)),
                                if (jCustom.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: jCustom
                                          .map((cf) => UiKit.iconChip(Icons.tune_rounded, '${cf['label']}: ${cf['value']}'))
                                          .toList(),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }),
                      ],
                      ...orderCustomFields.map((cf) => Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: UiKit.specTile(Icons.tune_rounded, '${cf['label']}', '${cf['value']}'),
                          )),
                      if ((job['production_place'] ?? '').toString().trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        UiKit.specTile(Icons.location_city_rounded, 'Production Place', '${job['production_place']}',
                            iconColor: AppTheme.info),
                      ],
                      if ((job['assigned_production_user_name'] ?? '').toString().trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        UiKit.specTile(Icons.engineering_rounded, 'Assigned To', '${job['assigned_production_user_name']}',
                            iconColor: AppTheme.woodPrimary),
                      ],
                      if ((job['workshop_notes'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        UiKit.specTile(Icons.sticky_note_2_rounded, 'Workshop Notes', '${job['workshop_notes']}',
                            iconColor: AppTheme.warning),
                      ],
                    ],
                  ),
                ),
              ];
            })(),

            // Reference Designs with assigned Combine Element badges (up to 5)
            if (refDesigns.isNotEmpty)
              UiKit.cardContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiKit.sectionHeader(Icons.collections_rounded, 'Source Reference Designs & Style Mapping'),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 158,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: refDesigns.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final r = refDesigns[i];
                          final rId = int.tryParse('${r['id']}') ?? -1;
                          final rUrl = ApiService.instance.mediaUrl(r['image_url']?.toString());
                          final refEls = (job['reference_elements'] as List?) ?? [];
                          String? assignedEl;
                          for (final el in refEls) {
                            if (el is Map && int.tryParse('${el['design_id']}') == rId) {
                              assignedEl = el['element']?.toString();
                              break;
                            }
                          }
                          final meta = assignedEl != null ? CombineElementMeta.forLabel(assignedEl) : null;
                          return GestureDetector(
                            onTap: () => _openZoomViewer(rUrl),
                            child: Container(
                              width: 108,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: meta != null ? meta.color.withValues(alpha: 0.55) : AppTheme.border,
                                  width: meta != null ? 1.6 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        Image.network(rUrl, fit: BoxFit.contain),
                                        if (meta != null)
                                          Positioned(
                                            top: 0,
                                            right: 0,
                                            child: Container(
                                              width: 20,
                                              height: 20,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(color: meta.color, shape: BoxShape.circle),
                                              child: Text(
                                                '${meta.number}',
                                                style: const TextStyle(
                                                    color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  if (meta != null)
                                    Text(
                                      meta.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: meta.color),
                                    ),
                                  Text(
                                    '${r['title']}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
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

            // Workshop Progress Photo Upload
            UiKit.cardContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UiKit.sectionHeader(Icons.photo_camera_rounded, 'Workshop Progress Photos'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _updating ? null : () => _uploadProgressPhoto(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_rounded, size: 18),
                          label: const Text('Capture'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _updating ? null : () => _uploadProgressPhoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_rounded, size: 18),
                          label: const Text('Gallery'),
                        ),
                      ),
                    ],
                  ),
                  if (photos.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 125,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: photos.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final p = photos[i];
                          final pUrl = ApiService.instance.mediaUrl(p['photo_url']?.toString());
                          return GestureDetector(
                            onTap: () => _openZoomViewer(pUrl),
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.network(pUrl, width: 112, height: 95, fit: BoxFit.cover),
                                ),
                                const SizedBox(height: 4),
                                Text('${p['stage_name']}', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
