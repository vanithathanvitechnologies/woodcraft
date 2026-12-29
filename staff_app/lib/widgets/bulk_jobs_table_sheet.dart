import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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
  List<Map<String, dynamic>> orderFormFields = const [],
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
      orderFormFields: orderFormFields,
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
  bool otherCategoryMode;
  final TextEditingController otherCategoryCtrl;
  final TextEditingController heightCtrl;
  final TextEditingController widthCtrl;
  final TextEditingController qtyCtrl;
  final TextEditingController noteCtrl;
  OrderJobDraft? sourceDraft;

  _RowEntry({
    required this.category,
    this.otherCategoryMode = false,
    String otherCategory = '',
    String height = '',
    String width = '',
    String qty = '1',
    String note = '',
    this.sourceDraft,
  })  : otherCategoryCtrl = TextEditingController(text: otherCategory),
        heightCtrl = TextEditingController(text: height),
        widthCtrl = TextEditingController(text: width),
        qtyCtrl = TextEditingController(text: qty),
        noteCtrl = TextEditingController(text: note);

  void dispose() {
    otherCategoryCtrl.dispose();
    heightCtrl.dispose();
    widthCtrl.dispose();
    qtyCtrl.dispose();
    noteCtrl.dispose();
  }
}

class _BulkJobsTableSheet extends StatefulWidget {
  final List<String> categories;
  final Map<String, List<String>> selectMasters;
  final List<Map<String, dynamic>> orderFormFields;
  final List<OrderJobDraft> existingDrafts;
  final String initialWoodSpecies;
  final String initialFrameSection;
  final String initialPolishShade;
  final String initialDoorThickness;
  final String initialGrillModel;

  const _BulkJobsTableSheet({
    required this.categories,
    required this.selectMasters,
    required this.orderFormFields,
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
  late List<String> _leafOptions;

  late String _defaultCategory;
  late String _commonWood;
  late String _commonFrame;
  late String _commonPolish;
  late String _commonThickness;
  late String _commonLeaf;
  late TextEditingController _commonGrillCtrl;

  final Map<String, String> _commonCustomValues = {};
  final Map<String, TextEditingController> _commonCustomCtrls = {};
  final Set<String> _otherModeKeys = {};
  final Map<String, TextEditingController> _otherTextCtrls = {};

  final List<_RowEntry> _rows = [];
  String? _error;

  TextEditingController _otherCtrlFor(String key) =>
      _otherTextCtrls.putIfAbsent(key, () => TextEditingController());

  bool _isEnabled(String key) => OrderFormHelpers.isFieldEnabled(widget.orderFormFields, key);
  String _label(String key, String fallback) => OrderFormHelpers.fieldLabel(widget.orderFormFields, key, fallback);

  List<Map<String, dynamic>> get _enabledCustomJobFields => widget.orderFormFields
      .where((f) => f['enabled'] != false && (f['section'] ?? 'job').toString() == 'job' && f['is_custom'] == true)
      .toList();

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
    _leafOptions = List<String>.from(widget.selectMasters['leaf_types'] ?? const ['Single Leaf', 'Double Leaf']);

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
    _commonLeaf = _isEnabled('leaf_type')
        ? _pickOption(
            firstExisting?.leafType ?? '',
            _leafOptions,
            fallback: _leafOptions.isNotEmpty ? _leafOptions.first : 'Single Leaf',
          )
        : '';
    _commonGrillCtrl = TextEditingController(
      text: widget.initialGrillModel.isNotEmpty ? widget.initialGrillModel : (firstExisting?.hardware ?? ''),
    );

    for (final cf in _enabledCustomJobFields) {
      final key = (cf['field_key'] ?? '').toString();
      final existingVal = firstExisting?.customFieldValues[key] ?? '';
      final defVal = (cf['field_type'] ?? 'text').toString() != 'select'
          ? (cf['default_value'] ?? '').toString().trim()
          : '';
      final initial = existingVal.isNotEmpty ? existingVal : defVal;
      _commonCustomValues[key] = initial;
      _commonCustomCtrls[key] = TextEditingController(text: initial);
    }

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
    for (final c in _commonCustomCtrls.values) {
      c.dispose();
    }
    for (final c in _otherTextCtrls.values) {
      c.dispose();
    }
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
    final useOther = last != null ? last.otherCategoryMode : _otherModeKeys.contains('default_category');
    final catText = last != null
        ? (last.otherCategoryMode ? last.otherCategoryCtrl.text.trim() : last.category)
        : _defaultCategory;
    setState(() {
      _rows.add(
        _RowEntry(
          category: catText.isNotEmpty ? catText : (_catOptions.isNotEmpty ? _catOptions.first : 'Window'),
          otherCategoryMode: useOther,
          otherCategory: useOther ? catText : '',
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
          otherCategoryMode: last.otherCategoryMode,
          otherCategory: last.otherCategoryCtrl.text.trim(),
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
    // Validate any active "Other" common dropdowns first
    final commonOtherLabels = <String, String>{
      'wood_species': _label('wood_species', 'Wood'),
      'frame_section': _label('frame_section', 'Frame'),
      'door_thickness': _label('door_thickness', 'Door Thickness'),
      'leaf_type': _label('leaf_type', 'Leaf Type'),
      'polish_shade': _label('polish_shade', 'Sealer / Polish'),
      'default_category': _label('woodwork_category', 'Type'),
    };
    for (final cf in _enabledCustomJobFields) {
      final k = (cf['field_key'] ?? '').toString();
      if (k.isNotEmpty) {
        commonOtherLabels['cf::$k'] = (cf['label'] ?? k).toString();
      }
    }
    for (final otherKey in _otherModeKeys) {
      final typed = (_otherTextCtrls[otherKey]?.text ?? '').trim();
      if (!OrderFormHelpers.isValidCustomOption(typed)) {
        final lbl = commonOtherLabels[otherKey] ?? otherKey;
        setState(() => _error = 'Please enter a valid value for $lbl (Other).');
        return;
      }
    }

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
      final rowCategory = r.otherCategoryMode ? r.otherCategoryCtrl.text.trim() : r.category.trim();
      if (!OrderFormHelpers.isValidCustomOption(rowCategory)) {
        setState(() => _error = 'Please enter a valid ${_label('woodwork_category', 'Type')} (Other) for every filled row.');
        return;
      }
      final q = int.tryParse(r.qtyCtrl.text.trim()) ?? 1;
      final src = r.sourceDraft;
      final mergedCustom = Map<String, String>.from(src?.customFieldValues ?? const {});
      _commonCustomValues.forEach((k, v) {
        if (v.trim().isNotEmpty) {
          mergedCustom[k] = v.trim();
        }
      });
      drafts.add(
        OrderJobDraft(
          woodworkCategory: rowCategory,
          widthInches: wStr,
          heightInches: hStr,
          frameSection: _isEnabled('frame_section') ? _commonFrame : '',
          doorThickness: _isEnabled('door_thickness') ? _commonThickness : '',
          leafType: _isEnabled('leaf_type')
              ? (_commonLeaf.isNotEmpty
                  ? _commonLeaf
                  : (src?.leafType.isNotEmpty == true ? src!.leafType : (r.category == 'Window' ? 'Double Leaf' : 'Single Leaf')))
              : '',
          woodSpecies: _isEnabled('wood_species') ? _commonWood : '',
          polishShade: _isEnabled('polish_shade') ? _commonPolish : '',
          carvingPattern: _isEnabled('carving_pattern') ? (src?.carvingPattern ?? '') : '',
          hardware: _isEnabled('hardware')
              ? (commonGrill.isNotEmpty ? commonGrill : (src?.hardware ?? ''))
              : '',
          quantity: q > 0 ? q : 1,
          customNotes: _isEnabled('custom_notes') ? r.noteCtrl.text.trim() : '',
          customFieldValues: mergedCustom,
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
    required String otherKey,
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
    bool allowEmpty = false,
  }) {
    final isOther = _otherModeKeys.contains(otherKey);
    final safeItems = <String>[];
    for (final raw in items) {
      final s = raw.trim();
      if (s.isEmpty ||
          s == OrderFormHelpers.otherOptionValue ||
          s.toLowerCase() == OrderFormHelpers.otherOptionLabel.toLowerCase()) {
        continue;
      }
      if (!safeItems.contains(s)) safeItems.add(s);
    }
    if (!isOther && value.isNotEmpty && !safeItems.contains(value)) {
      safeItems.add(value);
    }
    final dropdownVal = isOther
        ? OrderFormHelpers.otherOptionValue
        : (value.isNotEmpty ? value : (allowEmpty ? null : (safeItems.isNotEmpty ? safeItems.first : null)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('bulk_${otherKey}_${dropdownVal ?? ''}_${safeItems.length}'),
          initialValue: dropdownVal,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: label,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          ),
          hint: allowEmpty ? const Text('Select') : null,
          style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: AppTheme.textDark),
          items: [
            ...safeItems.map((e) => DropdownMenuItem<String>(
                  value: e,
                  child: Text(e, maxLines: 1, overflow: TextOverflow.ellipsis),
                )),
            const DropdownMenuItem<String>(
              value: OrderFormHelpers.otherOptionValue,
              child: Row(
                children: [
                  Icon(Icons.add_circle_outline_rounded, size: 14, color: AppTheme.woodPrimary),
                  SizedBox(width: 4),
                  Text(
                    OrderFormHelpers.otherOptionLabel,
                    style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: AppTheme.woodPrimary),
                  ),
                ],
              ),
            ),
          ],
          onChanged: (v) {
            if (v == OrderFormHelpers.otherOptionValue) {
              setState(() {
                _otherModeKeys.add(otherKey);
                _otherCtrlFor(otherKey).clear();
                _error = null;
              });
              onChanged('');
            } else if (v != null) {
              setState(() {
                _otherModeKeys.remove(otherKey);
                _otherTextCtrls[otherKey]?.clear();
                _error = null;
              });
              onChanged(v);
            }
          },
        ),
        if (isOther) ...[
          const SizedBox(height: 6),
          TextField(
            controller: _otherCtrlFor(otherKey),
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            onChanged: (txt) {
              setState(() => _error = null);
              onChanged(txt.trim());
            },
            decoration: InputDecoration(
              labelText: 'Enter $label',
              hintText: 'New value (adds to Master)',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
            ),
          ),
        ],
      ],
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
                        LayoutBuilder(
                          builder: (ctx, box) {
                            final tileW = (box.maxWidth - 8) / 2;
                            return Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (_isEnabled('wood_species'))
                                  SizedBox(
                                    width: tileW,
                                    child: _compactDropdown(
                                      otherKey: 'wood_species',
                                      label: _label('wood_species', 'Wood (மரம்)'),
                                      value: _commonWood,
                                      items: _woodOptions,
                                      onChanged: (v) => setState(() => _commonWood = v),
                                    ),
                                  ),
                                if (_isEnabled('frame_section'))
                                  SizedBox(
                                    width: tileW,
                                    child: _compactDropdown(
                                      otherKey: 'frame_section',
                                      label: _label('frame_section', 'Frame (நிலை)'),
                                      value: _commonFrame,
                                      items: _frameOptions,
                                      onChanged: (v) => setState(() => _commonFrame = v),
                                    ),
                                  ),
                                if (_isEnabled('door_thickness'))
                                  SizedBox(
                                    width: tileW,
                                    child: _compactDropdown(
                                      otherKey: 'door_thickness',
                                      label: _label('door_thickness', 'Door Thickness'),
                                      value: _commonThickness,
                                      items: _thickOptions,
                                      onChanged: (v) => setState(() => _commonThickness = v),
                                    ),
                                  ),
                                if (_isEnabled('leaf_type'))
                                  SizedBox(
                                    width: tileW,
                                    child: _compactDropdown(
                                      otherKey: 'leaf_type',
                                      label: _label('leaf_type', 'Leaf Type'),
                                      value: _commonLeaf,
                                      items: _leafOptions,
                                      onChanged: (v) => setState(() => _commonLeaf = v),
                                    ),
                                  ),
                                if (_isEnabled('polish_shade'))
                                  SizedBox(
                                    width: tileW,
                                    child: _compactDropdown(
                                      otherKey: 'polish_shade',
                                      label: _label('polish_shade', 'Sealer / Polish'),
                                      value: _commonPolish,
                                      items: _polishOptions,
                                      onChanged: (v) => setState(() => _commonPolish = v),
                                    ),
                                  ),
                                SizedBox(
                                  width: tileW,
                                  child: _compactDropdown(
                                    otherKey: 'default_category',
                                    label: 'Default ${_label('woodwork_category', 'Type')}',
                                    value: _defaultCategory,
                                    items: _catOptions,
                                    onChanged: (v) => setState(() => _defaultCategory = v),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        if (_isEnabled('hardware')) ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: _commonGrillCtrl,
                            style: const TextStyle(fontSize: 12.5),
                            decoration: InputDecoration(
                              labelText: _label('hardware', 'Common Grill / Hardware'),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            ),
                          ),
                        ],
                        for (final cf in _enabledCustomJobFields) ...[
                          const SizedBox(height: 8),
                          Builder(builder: (context) {
                            final key = (cf['field_key'] ?? '').toString();
                            final lbl = (cf['label'] ?? key).toString();
                            final fType = (cf['field_type'] ?? 'text').toString();
                            final curVal = _commonCustomValues[key] ?? '';
                            if (fType == 'select') {
                              final opts = OrderFormHelpers.resolveSelectOptions(cf, widget.selectMasters, _catOptions);
                              return _compactDropdown(
                                otherKey: 'cf::$key',
                                label: lbl,
                                value: curVal,
                                items: opts,
                                allowEmpty: true,
                                onChanged: (v) => setState(() => _commonCustomValues[key] = v),
                              );
                            }
                            final ctrl = _commonCustomCtrls.putIfAbsent(key, () => TextEditingController(text: curVal));
                            if (fType == 'date') {
                              return TextField(
                                controller: ctrl,
                                readOnly: true,
                                style: const TextStyle(fontSize: 12.5),
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: DateTime.tryParse(curVal) ?? DateTime.now(),
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime(2035),
                                  );
                                  if (picked != null && mounted) {
                                    final formatted = DateFormat('yyyy-MM-dd').format(picked);
                                    setState(() {
                                      _commonCustomValues[key] = formatted;
                                      ctrl.text = formatted;
                                    });
                                  }
                                },
                                decoration: InputDecoration(
                                  labelText: lbl,
                                  isDense: true,
                                  suffixIcon: const Icon(Icons.calendar_today_rounded, size: 16),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                ),
                              );
                            }
                            return TextField(
                              controller: ctrl,
                              keyboardType: fType == 'number'
                                  ? const TextInputType.numberWithOptions(decimal: true)
                                  : TextInputType.text,
                              maxLines: fType == 'textarea' ? 2 : 1,
                              style: const TextStyle(fontSize: 12.5),
                              onChanged: (v) => _commonCustomValues[key] = v,
                              decoration: InputDecoration(
                                labelText: lbl,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              ),
                            );
                          }),
                        ],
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
                                        key: ValueKey('row_${i}_${r.otherCategoryMode ? 'other' : r.category}_${_catOptions.length}'),
                                        initialValue: r.otherCategoryMode
                                            ? OrderFormHelpers.otherOptionValue
                                            : (_catOptions.contains(r.category) ? r.category : (_catOptions.isNotEmpty ? _catOptions.first : null)),
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                                        ),
                                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.textDark),
                                        items: [
                                          ..._catOptions.map((c) => DropdownMenuItem<String>(
                                                value: c,
                                                child: Text(c, maxLines: 1, overflow: TextOverflow.ellipsis),
                                              )),
                                          const DropdownMenuItem<String>(
                                            value: OrderFormHelpers.otherOptionValue,
                                            child: Text(
                                              OrderFormHelpers.otherOptionLabel,
                                              style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.woodPrimary),
                                            ),
                                          ),
                                        ],
                                        onChanged: (v) {
                                          if (v == OrderFormHelpers.otherOptionValue) {
                                            setState(() {
                                              r.otherCategoryMode = true;
                                              r.otherCategoryCtrl.clear();
                                              _error = null;
                                            });
                                          } else if (v != null) {
                                            setState(() {
                                              r.otherCategoryMode = false;
                                              r.otherCategoryCtrl.clear();
                                              r.category = v;
                                              _error = null;
                                            });
                                          }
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
                                if (r.otherCategoryMode) ...[
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: r.otherCategoryCtrl,
                                    textCapitalization: TextCapitalization.words,
                                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                                    onChanged: (txt) => setState(() {
                                      r.category = txt.trim();
                                      _error = null;
                                    }),
                                    decoration: InputDecoration(
                                      labelText: 'Enter new ${_label('woodwork_category', 'Type')}',
                                      hintText: 'Type new category (adds to Master)',
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                                    ),
                                  ),
                                ],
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
