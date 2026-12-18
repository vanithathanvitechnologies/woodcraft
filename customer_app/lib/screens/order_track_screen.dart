import 'package:flutter/material.dart';
import '../services/customer_api_service.dart';

class OrderTrackScreen extends StatefulWidget {
  final int orderId;
  const OrderTrackScreen({super.key, required this.orderId});

  @override
  State<OrderTrackScreen> createState() => _OrderTrackScreenState();
}

class _OrderTrackScreenState extends State<OrderTrackScreen> {
  static const _woodDark = Color(0xFF2D180A);
  static const _woodPrimary = Color(0xFF6B3E1D);
  static const _brass = Color(0xFFD4A037);
  static const _bg = Color(0xFFF7F4EF);
  static const _border = Color(0xFFEBE4DA);
  static const _success = Color(0xFF1B8A5A);

  Map<String, dynamic>? _order;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await CustomerApiService.instance.getOrderDetail(widget.orderId);
      setState(() {
        _order = Map<String, dynamic>.from(res['order'] as Map);
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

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

  String _formatDateOnly(dynamic raw) {
    final s = (raw ?? '').toString().trim();
    if (s.isEmpty || s == 'null') return '-';
    return s.length >= 10 ? s.substring(0, 10) : s;
  }

  Widget _statusChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
            ),
          ),
        ],
      ),
    );
  }

  void _openFullImagePopup(String imageUrl, {String? title}) {
    if (imageUrl.isEmpty) return;
    final size = MediaQuery.sizeOf(context);
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.86),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: (size.width * 0.94).clamp(280.0, 960.0),
            maxHeight: (size.height * 0.90).clamp(320.0, 920.0),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        color: Colors.white,
                        padding: const EdgeInsets.all(14),
                        child: InteractiveViewer(
                          minScale: 0.8,
                          maxScale: 5.0,
                          child: Center(
                            child: Image.network(
                              imageUrl,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, size: 54),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black.withValues(alpha: 0.65),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, size: 22),
                        ),
                      ),
                    ],
                  ),
                ),
                if (title != null && title.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(
                      color: _bg,
                      border: Border(top: BorderSide(color: _border)),
                    ),
                    child: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: _woodDark),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _order == null) {
      return Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(backgroundColor: _woodDark, foregroundColor: Colors.white, title: const Text('Order Tracking')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final o = _order!;
    final processSteps = (o['process_steps'] as List?) ?? [];
    final photos = (o['progress_photos'] as List?) ?? [];
    final imgUrl = CustomerApiService.instance.mediaUrl(o['ai_output_image_url']?.toString());

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _woodDark,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const Icon(Icons.local_shipping_rounded, color: _brass, size: 20),
            const SizedBox(width: 8),
            Text('Track ${o['job_id']}', style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Hero Door Design Showcase Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _border),
                boxShadow: [
                  BoxShadow(color: _woodDark.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6)),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: _woodPrimary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.door_front_door_rounded, size: 18, color: _woodPrimary),
                          ),
                          const SizedBox(width: 8),
                          const Text('Your Finalized Door',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _woodDark)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _woodDark,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.event_available_rounded, size: 13, color: _brass),
                            const SizedBox(width: 5),
                            Text('${o['expected_delivery_date']}',
                                style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (imgUrl.isNotEmpty)
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => _openFullImagePopup(
                          imgUrl,
                          title: '${o['job_id']} • ${o['woodwork_category']} (${o['wood_species']})',
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _border),
                            ),
                            padding: const EdgeInsets.all(10),
                            child: Image.network(
                              imgUrl,
                              height: 300,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (_, __, ___) => const SizedBox(
                                height: 140,
                                child: Center(child: Icon(Icons.door_front_door_rounded, size: 60, color: _woodPrimary)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Latest Process Status Summary (Final updated step only)
            Builder(
              builder: (_) {
                final parsed = processSteps.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
                final trackable = parsed.where((r) => (int.tryParse('${r['s_no']}') ?? 0) >= 6).toList();
                final totalSteps = trackable.isNotEmpty ? trackable.length : 31;
                final doneCount = trackable.where((r) {
                  final a = (r['actual_date'] ?? '').toString().trim();
                  return a.isNotEmpty && a != '-';
                }).length;
                final latest = _pickLatestStep(trackable);
                final stage = int.tryParse('${o['current_stage']}') ?? 1;
                final isComplete = stage == 8 || (doneCount >= totalSteps && totalSteps > 0);
                final ratio = isComplete ? 1.0 : (doneCount / totalSteps).clamp(0.0, 1.0);
                final pct = (ratio * 100).round();

                final latestTitle = latest != null
                    ? '${latest['s_no']}. ${latest['process_name'] ?? ''}'
                    : (o['current_stage_name'] ?? 'Pending / New Job').toString();
                final planDate = (latest?['planning_date'] ?? '').toString().trim();
                final actualDate = (latest?['actual_date'] ?? '').toString().trim();
                final updatedAt = (latest?['updated_at'] ?? o['updated_at'] ?? '').toString().trim();
                final accent = isComplete
                    ? _success
                    : (actualDate.isNotEmpty && actualDate != '-' ? _woodPrimary : const Color(0xFF2563EB));

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle(Icons.update_rounded, 'Latest Process Status'),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: accent.withValues(alpha: 0.25)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '$doneCount / $totalSteps Processes Done',
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: accent),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '$pct%',
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: accent),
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
                                  color: accent,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    latestTitle,
                                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _woodDark),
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
                                color: accent,
                                backgroundColor: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (latest == null)
                              const Text(
                                'Your order is queued. Workshop updates will appear here as crafting progresses.',
                                style: TextStyle(fontSize: 12, color: Colors.black54),
                              )
                            else
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if (planDate.isNotEmpty && planDate != '-')
                                    _statusChip(Icons.event_note_rounded, 'Planned: $planDate', _woodPrimary),
                                  if (actualDate.isNotEmpty && actualDate != '-')
                                    _statusChip(Icons.task_alt_rounded, 'Actual: $actualDate', _success),
                                  if (updatedAt.isNotEmpty && updatedAt != 'null')
                                    _statusChip(
                                      Icons.update_rounded,
                                      'Updated: ${_formatDateOnly(updatedAt)}',
                                      Colors.black54,
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 14),

            // Icon-Referenced Specification Grid (Multi-Job Aware)
            ...(() {
              final rawJobs = o['jobs'];
              final jobsList = (rawJobs is List && rawJobs.isNotEmpty)
                  ? rawJobs.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
                  : [o];
              final branchName = (o['branch_name'] ?? '').toString().trim();
              final customFieldsRaw = o['custom_fields'];
              final orderCustomFields = (customFieldsRaw is List)
                  ? customFieldsRaw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
                  : <Map<String, dynamic>>[];

              return [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle(
                        Icons.architecture_rounded,
                        jobsList.length > 1 ? 'Woodwork Specs (${jobsList.length} Jobs)' : 'Door & Woodwork Specs',
                      ),
                      if (branchName.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _statusChip(Icons.store_mall_directory_rounded, 'Branch: $branchName', _woodPrimary),
                      ],
                      const SizedBox(height: 12),
                      if (jobsList.length <= 1) ...[
                        Builder(
                          builder: (ctx) {
                            bool hasVal(dynamic v) {
                              final s = (v ?? '').toString().trim();
                              return s.isNotEmpty && s != 'null' && s != '-';
                            }

                            final tiles = <Widget>[
                              if (hasVal(o['woodwork_category']))
                                _specTile(Icons.door_front_door_rounded, 'Category', '${o['woodwork_category']}'),
                              _specTile(Icons.straighten_rounded, 'Dimensions', '${o['width_inches']}" × ${o['height_inches']}"'),
                              if (hasVal(o['wood_species']))
                                _specTile(Icons.forest_rounded, 'Wood Species', '${o['wood_species']}'),
                              if (hasVal(o['polish_shade']))
                                _specTile(Icons.palette_rounded, 'Polish Shade', '${o['polish_shade']}'),
                              if (hasVal(o['frame_section']))
                                _specTile(Icons.crop_square_rounded, 'Frame Section', '${o['frame_section']}'),
                              if (hasVal(o['door_thickness']))
                                _specTile(Icons.layers_rounded, 'Thickness', '${o['door_thickness']}'),
                              if (hasVal(o['leaf_type']))
                                _specTile(Icons.view_column_rounded, 'Leaf Type', '${o['leaf_type']}'),
                              _specTile(Icons.inventory_2_rounded, 'Quantity', '${o['quantity']} Unit(s)'),
                            ];

                            return LayoutBuilder(
                              builder: (ctx, constraints) {
                                final cols = constraints.maxWidth > 720 ? 4 : 2;
                                return GridView(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: cols,
                                    mainAxisExtent: 80,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 10,
                                  ),
                                  children: tiles,
                                );
                              },
                            );
                          },
                        ),
                        if ((o['carving_pattern'] ?? '').toString().trim().isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _specTile(Icons.auto_awesome_rounded, 'Carving Pattern', '${o['carving_pattern']}'),
                        ],
                        if ((o['hardware'] ?? '').toString().trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _specTile(Icons.vpn_key_rounded, 'Hardware & Locks', '${o['hardware']}'),
                        ],
                        if (jobsList.isNotEmpty && jobsList.first['custom_fields'] is List)
                          ...(jobsList.first['custom_fields'] as List).whereType<Map>().map((cf) {
                            final lbl = (cf['label'] ?? cf['field_key'] ?? '').toString().trim();
                            final val = (cf['value'] ?? '').toString().trim();
                            if (lbl.isEmpty || val.isEmpty) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: _specTile(Icons.tune_rounded, lbl, val),
                            );
                          }),
                      ] else ...[
                        ...jobsList.asMap().entries.map((entry) {
                          final idx = entry.key + 1;
                          final j = entry.value;
                          final specLine = [
                            j['wood_species'],
                            j['frame_section'],
                            j['door_thickness'],
                            j['leaf_type'],
                            j['polish_shade'],
                          ]
                              .map((e) => (e ?? '').toString().trim())
                              .where((s) => s.isNotEmpty && s != 'null' && s != '-')
                              .join(' • ');
                          final jCustom = (j['custom_fields'] is List)
                              ? (j['custom_fields'] as List)
                                  .whereType<Map>()
                                  .where((cf) =>
                                      (cf['label'] ?? cf['field_key'] ?? '').toString().trim().isNotEmpty &&
                                      (cf['value'] ?? '').toString().trim().isNotEmpty)
                                  .toList()
                              : const <Map>[];
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAF6EE),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Job #$idx • ${j['woodwork_category']} (${j['width_inches']}" × ${j['height_inches']}") • Qty ${j['quantity'] ?? 1}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: _woodDark),
                                ),
                                if (specLine.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    specLine,
                                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                                  ),
                                ],
                                if ((j['carving_pattern'] ?? '').toString().trim().isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text('Carving: ${j['carving_pattern']}', style: const TextStyle(fontSize: 12)),
                                  ),
                                for (final cf in jCustom)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 3),
                                    child: Text('${cf['label'] ?? cf['field_key']}: ${cf['value']}',
                                        style: const TextStyle(fontSize: 12)),
                                  ),
                              ],
                            ),
                          );
                        }),
                      ],
                      ...orderCustomFields.map((cf) {
                        final lbl = (cf['label'] ?? cf['field_key'] ?? '').toString().trim();
                        final val = (cf['value'] ?? '').toString().trim();
                        if (lbl.isEmpty || val.isEmpty) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: _specTile(Icons.tune_rounded, lbl, val),
                        );
                      }),
                    ],
                  ),
                ),
              ];
            })(),

            if (photos.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(Icons.photo_camera_rounded, 'Workshop Progress Photos'),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 135,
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
                                  CustomerApiService.instance.mediaUrl(p['photo_url']?.toString()),
                                  width: 120,
                                  height: 100,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 120,
                                    height: 100,
                                    color: _bg,
                                    child: const Icon(Icons.image_not_supported_rounded),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text('${p['stage_name']}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                            ],
                          );
                        },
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

  Widget _sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: _woodPrimary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: _woodPrimary),
        ),
        const SizedBox(width: 10),
        Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: _woodDark)),
      ],
    );
  }

  Widget _specTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: _woodPrimary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: _woodPrimary),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, style: const TextStyle(fontSize: 10, color: Colors.black54, fontWeight: FontWeight.w600)),
                Text(value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _woodDark)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
