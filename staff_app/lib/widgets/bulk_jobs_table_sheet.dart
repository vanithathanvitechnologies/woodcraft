import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../screens/sales/order_form_helpers.dart';

class BulkJobsTableResult {
  final List<OrderJobDraft> drafts;
  final String grillModel;

  const BulkJobsTableResult({
    required this.drafts,
    this.grillModel = '',
  });
}

Future<BulkJobsTableResult?> showBulkJobsTableSheet(
  BuildContext context, {
  required List<String> categories,
  required Map<String, List<String>> selectMasters,
  List<OrderJobDraft> existingDrafts = const [],
  String initialWoodSpecies = '',
  String initialFrameSection = '',
  String initialPolishShade = '',
  String initialDoorThickness = '',
  String initialGrillModel = '',
}) {
  return showModalBottomSheet<BulkJobsTableResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _BulkJobsTableSheet(
      categories: categories,
      selectMasters: selectMasters,
      existingDrafts: existingDrafts,
      initialWoodSpecies: initialWoodSpecies,
      initialFrameSection: initialFrameSection,
      initialPolishShade: initialPolishShade,
      initialDoorThickness: initialDoorThickness,
      initialGrillModel: initialGrillModel,
    ),
  );
}

class _RowEntry {
  String category;
  final TextEditingController heightCtrl;
  final TextEditingController widthCtrl;
  final TextEditingController qtyCtrl;
  final TextEditingController noteCtrl;
  OrderJobDraft? sourceDraft;

  _RowEntry({
    required this.category,
    String height = '',
    String width = '',
    String qty = '1',
    String note = '',
    this.sourceDraft,
  })  : heightCtrl = TextEditingController(text: height),
        widthCtrl = TextEditingController(text: width),
        qtyCtrl = TextEditingController(text: qty),
        noteCtrl = TextEditingController(text: note);

  void dispose() {
    heightCtrl.dispose();
    widthCtrl.dispose();
    qtyCtrl.dispose();
    noteCtrl.dispose();
  }
}

class _BulkJobsTableSheet extends StatefulWidget {
  final List<String> categories;
  final Map<String, List<String>> selectMasters;
  final List<OrderJobDraft> existingDrafts;
  final String initialWoodSpecies;
  final String initialFrameSection;
  final String initialPolishShade;
  final String initialDoorThickness;
  final String initialGrillModel;

  const _BulkJobsTableSheet({
    required this.categories,
    required this.selectMasters,
    required this.existingDrafts,
    required this.initialWoodSpecies,
    required this.initialFrameSection,
    required this.initialPolishShade,
    required this.initialDoorThickness,
    required this.initialGrillModel,
  });

  @override
  State<_BulkJobsTableSheet> createState() => _BulkJobsTableSheetState();
}

class _BulkJobsTableSheetState extends State<_BulkJobsTableSheet> {
  late List<String> _catOptions;
  late List<String> _woodOptions;
  late List<String> _frameOptions;
  late List<String> _polishOptions;
  late List<String> _thickOptions;

  late String _defaultCategory;
  late String _commonWood;
  late String _commonFrame;
  late String _commonPolish;
  late String _commonThickness;
  late TextEditingController _commonGrillCtrl;

  final List<_RowEntry> _rows = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _catOptions = {
      ...widget.categories,
      if (!widget.categories.any((c) => c.toLowerCase() == 'window')) 'Window',
      if (widget.categories.isEmpty) ...AppConstants.woodworkCategories,
    }.toList();
    _woodOptions = List<String>.from(widget.selectMasters['wood_species'] ?? AppConstants.woodSpecies);
    _frameOptions = List<String>.from(widget.selectMasters['frame_sections'] ?? AppConstants.frameSections);
    _polishOptions = {
      'Sealer',
      ...(widget.selectMasters['polish_shades'] ?? AppConstants.polishShades),
    }.toList();
    _thickOptions = List<String>.from(widget.selectMasters['door_thicknesses'] ?? AppConstants.doorThicknesses);

    final firstExisting = widget.existingDrafts.isNotEmpty ? widget.existingDrafts.first : null;

    _defaultCategory = _pickOption(
      firstExisting?.woodworkCategory ?? 'Window',
      _catOptions,
      fallback: _catOptions.firstWhere((c) => c.toLowerCase() == 'window', orElse: () => _catOptions.first),
    );
    _commonWood = _pickOption(
      widget.initialWoodSpecies.isNotEmpty ? widget.initialWoodSpecies : (firstExisting?.woodSpecies ?? ''),
      _woodOptions,
      fallback: _woodOptions.first,
    );
    _commonFrame = _pickOption(
      widget.initialFrameSection.isNotEmpty ? widget.initialFrameSection : (firstExisting?.frameSection ?? ''),
      _frameOptions,
      fallback: _frameOptions.first,
    );
    _commonPolish = _pickOption(
      widget.initialPolishShade.isNotEmpty ? widget.initialPolishShade : (firstExisting?.polishShade ?? 'Sealer'),
      _polishOptions,
      fallback: 'Sealer',
    );
    _commonThickness = _pickOption(
      widget.initialDoorThickness.isNotEmpty ? widget.initialDoorThickness : (firstExisting?.doorThickness ?? ''),
      _thickOptions,
      fallback: _thickOptions.isNotEmpty ? _thickOptions.first : '1.75 inch (45mm)',
    );
    _commonGrillCtrl = TextEditingController(
      text: widget.initialGrillModel.isNotEmpty ? widget.initialGrillModel : (firstExisting?.hardware ?? ''),
    );

    if (widget.existingDrafts.isNotEmpty) {
      for (final d in widget.existingDrafts) {
        _rows.add(
          _RowEntry(
            category: _pickOption(d.woodworkCategory, _catOptions, fallback: _defaultCategory),
            height: d.heightInches,
            width: d.widthInches,
            qty: '${d.quantity}',
            note: d.customNotes,
            sourceDraft: d,
          ),
        );
      }
    } else {
      // Start with 3 ready-to-fill rows for fast multi-item entry
      for (var i = 0; i < 3; i++) {
        _rows.add(_RowEntry(category: _defaultCategory, qty: '1', note: _defaultCategory == 'Window' ? 'Window + Shutter' : ''));
      }
    }
  }

  String _pickOption(String raw, List<String> opts, {required String fallback}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return fallback;
    final exact = opts.where((o) => o.toLowerCase() == trimmed.toLowerCase());
    if (exact.isNotEmpty) return exact.first;
    if (!opts.contains(trimmed)) {
      opts.insert(0, trimmed);
    }
    return trimmed;
  }

  @override
  void dispose() {
    _commonGrillCtrl.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  int get _validRowCount => _rows.where((r) {
        final w = double.tryParse(r.widthCtrl.text.trim()) ?? 0;
        final h = double.tryParse(r.heightCtrl.text.trim()) ?? 0;
        return w > 0 && h > 0;
      }).length;

  int get _totalNos => _rows.fold<int>(0, (sum, r) {
        final w = double.tryParse(r.widthCtrl.text.trim()) ?? 0;
        final h = double.tryParse(r.heightCtrl.text.trim()) ?? 0;
        if (w <= 0 || h <= 0) return sum;
        final q = int.tryParse(r.qtyCtrl.text.trim()) ?? 1;
        return sum + (q > 0 ? q : 1);
      });

  void _addEmptyRow() {
    final last = _rows.isNotEmpty ? _rows.last : null;
    setState(() {
      _rows.add(
        _RowEntry(
          category: last?.category ?? _defaultCategory,
          qty: '1',
          note: last?.noteCtrl.text.trim() ?? '',
        ),
      );
      _error = null;
    });
  }

  void _duplicateLastRow() {
    if (_rows.isEmpty) {
      _addEmptyRow();
      return;
    }
    final last = _rows.last;
    setState(() {
      _rows.add(
        _RowEntry(
          category: last.category,
          height: last.heightCtrl.text.trim(),
          width: last.widthCtrl.text.trim(),
          qty: last.qtyCtrl.text.trim().isNotEmpty ? last.qtyCtrl.text.trim() : '1',
          note: last.noteCtrl.text.trim(),
        ),
      );
      _error = null;
    });
  }

  void _removeRow(int idx) {
    if (_rows.length <= 1) return;
    setState(() {
      final removed = _rows.removeAt(idx);
      removed.dispose();
    });
  }

  void _applyAndClose() {
    final drafts = <OrderJobDraft>[];
    final commonGrill = _commonGrillCtrl.text.trim();
    for (final r in _rows) {
      final wStr = r.widthCtrl.text.trim();
      final hStr = r.heightCtrl.text.trim();
      final w = double.tryParse(wStr) ?? 0;
      final h = double.tryParse(hStr) ?? 0;
      if (w <= 0 && h <= 0) continue; // skip completely blank trailing rows
      if (w <= 0 || h <= 0) {
        setState(() => _error = 'Please enter valid Height and Width (in inches) for every filled row.');
        return;
      }
      final q = int.tryParse(r.qtyCtrl.text.trim()) ?? 1;
      final src = r.sourceDraft;
      drafts.add(
        OrderJobDraft(
          woodworkCategory: r.category,
          widthInches: wStr,
          heightInches: hStr,
          frameSection: _commonFrame,
          doorThickness: _commonThickness,
          leafType: src?.leafType.isNotEmpty == true ? src!.leafType : (r.category == 'Window' ? 'Double Leaf' : 'Single Leaf'),
          woodSpecies: _commonWood,
          polishShade: _commonPolish,
          carvingPattern: src?.carvingPattern ?? '',
          hardware: commonGrill.isNotEmpty ? commonGrill : (src?.hardware ?? ''),
          quantity: q > 0 ? q : 1,
          customNotes: r.noteCtrl.text.trim(),
          customFieldValues: Map<String, String>.from(src?.customFieldValues ?? const {}),
          referenceElements: Map<int, String>.from(src?.referenceElements ?? const {}),
          aiOutputImageUrl: src?.aiOutputImageUrl,
          aiGuideImageUrl: src?.aiGuideImageUrl,
          aiPromptUsed: src?.aiPromptUsed,
          elementRegions: src?.elementRegions,
          elementBreakdown: src?.elementBreakdown ?? const [],
          outputAspect: src?.outputAspect ?? 0.75,
        ),
      );
    }

    if (drafts.isEmpty) {
      setState(() => _error = 'Enter at least one item row with Height and Width.');
      return;
    }

    Navigator.pop(
      context,
      BulkJobsTableResult(
        drafts: drafts,
        grillModel: commonGrill,
      ),
    );
  }

  Widget _compactDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
  }) {
    final safeItems = {...items, value}.toList();
    return DropdownButtonFormField<String>(
      key: ValueKey('bulk_${label}_$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      ),
      style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: AppTheme.textDark),
      items: safeItems
          .map((e) => DropdownMenuItem<String>(
                value: e,
                child: Text(e, maxLines: 1, overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.sizeOf(context).height * 0.92;
    final validCount = _validRowCount;
    final totalNos = _totalNos;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 12, 14, 14 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 42,
              height: 4,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(10)),
            ),
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.softBlueBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.table_rows_rounded, color: AppTheme.info, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Quick Multi-Item Table Entry',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                      ),
                      Text(
                        'Set common Wood/Frame/Sealer once, then enter all sizes fast',
                        style: TextStyle(fontSize: 11.2, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.softBlueBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$validCount Jobs • $totalNos Nos',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.info),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  // Section 1: Common Specs (applies to every row)
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '1. Common Specs (Applies to All Rows)',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                        ),
                        const SizedBox(height: 9),
                        Row(
                          children: [
                            Expanded(
                              child: _compactDropdown(
                                label: 'Wood (மரம்)',
                                value: _commonWood,
                                items: _woodOptions,
                                onChanged: (v) => setState(() => _commonWood = v),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _compactDropdown(
                                label: 'Frame (நிலை)',
                                value: _commonFrame,
                                items: _frameOptions,
                                onChanged: (v) => setState(() => _commonFrame = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _compactDropdown(
                                label: 'Sealer / Polish',
                                value: _commonPolish,
                                items: _polishOptions,
                                onChanged: (v) => setState(() => _commonPolish = v),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _compactDropdown(
                                label: 'Default Type',
                                value: _defaultCategory,
                                items: _catOptions,
                                onChanged: (v) => setState(() => _defaultCategory = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _commonGrillCtrl,
                          style: const TextStyle(fontSize: 12.5),
                          decoration: const InputDecoration(
                            labelText: 'Common Grill / Hardware (e.g. 12mm Grill ஏணிப்படி, 1¼" ஆணி நாட்)',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Section 2: Multi-Item Size Rows
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                '2. Item Sizes & Quantities',
                                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                              ),
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: _duplicateLastRow,
                              icon: const Icon(Icons.copy_rounded, size: 15),
                              label: const Text('Copy Last', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ..._rows.asMap().entries.map((entry) {
                          final i = entry.key;
                          final r = entry.value;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 11,
                                      backgroundColor: AppTheme.info,
                                      child: Text(
                                        '${i + 1}',
                                        style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      flex: 3,
                                      child: DropdownButtonFormField<String>(
                                        key: ValueKey('row_${i}_${r.category}'),
                                        initialValue: r.category,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                                        ),
                                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.textDark),
                                        items: _catOptions
                                            .map((c) => DropdownMenuItem(
                                                  value: c,
                                                  child: Text(c, maxLines: 1, overflow: TextOverflow.ellipsis),
                                                ))
                                            .toList(),
                                        onChanged: (v) {
                                          if (v != null) setState(() => r.category = v);
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      flex: 2,
                                      child: TextField(
                                        controller: r.heightCtrl,
                                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                        onChanged: (_) => setState(() {}),
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                        decoration: const InputDecoration(
                                          labelText: 'H"',
                                          hintText: '72',
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(horizontal: 7, vertical: 8),
                                        ),
                                      ),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 3),
                                      child: Text('×', style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.textMuted)),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: TextField(
                                        controller: r.widthCtrl,
                                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                        onChanged: (_) => setState(() {}),
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                        decoration: const InputDecoration(
                                          labelText: 'W"',
                                          hintText: '60',
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(horizontal: 7, vertical: 8),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    SizedBox(
                                      width: 48,
                                      child: TextField(
                                        controller: r.qtyCtrl,
                                        keyboardType: TextInputType.number,
                                        onChanged: (_) => setState(() {}),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                        decoration: const InputDecoration(
                                          labelText: 'Qty',
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                                        ),
                                      ),
                                    ),
                                    if (_rows.length > 1)
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                        padding: EdgeInsets.zero,
                                        tooltip: 'Delete row',
                                        onPressed: () => _removeRow(i),
                                        icon: const Icon(Icons.close_rounded, size: 17, color: AppTheme.danger),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: r.noteCtrl,
                                  style: const TextStyle(fontSize: 11.5),
                                  decoration: const InputDecoration(
                                    hintText: 'Model / Note (e.g. Window + Shutter 4-part, Plain / Square)',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.info,
                              side: const BorderSide(color: Color(0xFFBFDBFE)),
                              backgroundColor: AppTheme.softBlueBg.withValues(alpha: 0.4),
                            ),
                            onPressed: _addEmptyRow,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('+ Add Size Row', style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Text(_error!, style: const TextStyle(color: AppTheme.danger, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.info,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _applyAndClose,
                icon: const Icon(Icons.check_circle_rounded, size: 19),
                label: Text(
                  validCount > 0
                      ? 'Apply $validCount Job${validCount > 1 ? 's' : ''} ($totalNos Nos) to Order'
                      : 'Apply Jobs to Order',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
