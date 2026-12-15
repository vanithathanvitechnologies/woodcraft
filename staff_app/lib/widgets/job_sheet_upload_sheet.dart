import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../services/api_service.dart';
import 'ui_kit.dart';

class JobSheetParseResult {
  JobSheetParseResult({
    required this.jobSheetUrl,
    required this.extractionMethod,
    required this.confidenceNote,
    required this.rawText,
    required this.customer,
    required this.order,
    required this.jobs,
    required this.placeOrderImmediately,
    this.selectedProductionUserId,
  });

  final String jobSheetUrl;
  final String extractionMethod;
  final String confidenceNote;
  final String rawText;
  final Map<String, dynamic> customer;
  final Map<String, dynamic> order;
  final List<Map<String, dynamic>> jobs;
  final bool placeOrderImmediately;
  final int? selectedProductionUserId;
}

Future<JobSheetParseResult?> showJobSheetUploadSheet(
  BuildContext context, {
  List<Map<String, dynamic>> productionMembers = const [],
  List<Map<String, dynamic>> branches = const [],
  Map<String, List<String>> selectMasters = const {},
  List<String> categories = const [],
  int? defaultProductionUserId,
  int? defaultBranchId,
}) {
  return showModalBottomSheet<JobSheetParseResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _JobSheetUploadSheet(
      productionMembers: productionMembers,
      branches: branches,
      selectMasters: selectMasters,
      categories: categories,
      defaultProductionUserId: defaultProductionUserId,
      defaultBranchId: defaultBranchId,
    ),
  );
}

class _EditableJobRow {
  String category;
  final TextEditingController heightCtrl;
  final TextEditingController widthCtrl;
  final TextEditingController qtyCtrl;
  final TextEditingController noteCtrl;
  final Map<String, dynamic> extra;

  _EditableJobRow({
    required this.category,
    required String height,
    required String width,
    required String qty,
    required String note,
    required this.extra,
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

class _JobSheetUploadSheet extends StatefulWidget {
  final List<Map<String, dynamic>> productionMembers;
  final List<Map<String, dynamic>> branches;
  final Map<String, List<String>> selectMasters;
  final List<String> categories;
  final int? defaultProductionUserId;
  final int? defaultBranchId;

  const _JobSheetUploadSheet({
    required this.productionMembers,
    required this.branches,
    required this.selectMasters,
    required this.categories,
    this.defaultProductionUserId,
    this.defaultBranchId,
  });

  @override
  State<_JobSheetUploadSheet> createState() => _JobSheetUploadSheetState();
}

class _JobSheetUploadSheetState extends State<_JobSheetUploadSheet> {
  final _rawTextCtrl = TextEditingController();
  final _custNameCtrl = TextEditingController();
  final _custMobileCtrl = TextEditingController();
  final _custAddrCtrl = TextEditingController();
  final _paperOrderNoCtrl = TextEditingController();
  final _prodPlaceCtrl = TextEditingController();
  final _grillCtrl = TextEditingController();
  final _orderNotesCtrl = TextEditingController();

  bool _parsing = false;
  bool _showTextBox = false;
  String? _error;
  String? _selectedFileName;

  String? _jobSheetUrl;
  String _method = '';
  String _confidenceNote = '';
  String _rawText = '';
  Map<String, dynamic> _order = {};
  final List<_EditableJobRow> _jobRows = [];

  int? _selectedProdUserId;
  int? _selectedBranchId;
  DateTime? _deliveryDate;
  String _commonWood = 'Burma Teak';
  String _commonFrame = '4 x 3 inch';
  String _commonPolish = 'Sealer';

  late List<String> _catOptions;
  late List<String> _woodOptions;
  late List<String> _frameOptions;
  late List<String> _polishOptions;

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
    _commonWood = _woodOptions.isNotEmpty ? _woodOptions.first : 'Burma Teak';
    _commonFrame = _frameOptions.isNotEmpty ? _frameOptions.first : '4 x 3 inch';
    _commonPolish = 'Sealer';

    _selectedBranchId = widget.defaultBranchId ??
        (widget.branches.isNotEmpty ? int.tryParse('${widget.branches.first['id']}') : null);
    _selectedProdUserId = widget.defaultProductionUserId ??
        (widget.productionMembers.isNotEmpty ? int.tryParse('${widget.productionMembers.first['id']}') : null);
  }

  @override
  void dispose() {
    _rawTextCtrl.dispose();
    _custNameCtrl.dispose();
    _custMobileCtrl.dispose();
    _custAddrCtrl.dispose();
    _paperOrderNoCtrl.dispose();
    _prodPlaceCtrl.dispose();
    _grillCtrl.dispose();
    _orderNotesCtrl.dispose();
    for (final r in _jobRows) {
      r.dispose();
    }
    super.dispose();
  }

  String _pickOption(String raw, List<String> opts, {required String fallback}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return fallback;
    final exact = opts.where((o) => o.toLowerCase() == trimmed.toLowerCase());
    if (exact.isNotEmpty) return exact.first;
    if (!opts.contains(trimmed)) opts.insert(0, trimmed);
    return trimmed;
  }

  String _cleanDim(dynamic v) {
    final numVal = double.tryParse('${v ?? ''}');
    if (numVal == null || numVal <= 0) return '';
    return numVal == numVal.roundToDouble() ? '${numVal.round()}' : numVal.toStringAsFixed(1);
  }

  String _extractPdfTextLocally(Uint8List bytes) {
    try {
      final document = PdfDocument(inputBytes: bytes);
      final extractor = PdfTextExtractor(document);
      final text = extractor.extractText();
      document.dispose();
      return text.trim();
    } catch (_) {
      return '';
    }
  }

  Future<void> _pickPdf() async {
    setState(() {
      _error = null;
      _parsing = true;
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (file == null) {
        if (mounted) setState(() => _parsing = false);
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        throw Exception('Could not read the selected PDF file.');
      }
      _selectedFileName = file.name;
      final localText = _extractPdfTextLocally(bytes);
      final res = await ApiService.instance.uploadMultipart(
        endpoint: '/orders/parse-job-sheet',
        fileField: 'file',
        fileBytes: bytes,
        filename: file.name,
        fields: {
          if (localText.isNotEmpty) 'extracted_text': localText,
        },
      );
      _applyResponse(res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() {
      _error = null;
      _parsing = true;
    });
    try {
      final picker = ImagePicker();
      final xfile = await picker.pickImage(source: source, imageQuality: 88, maxWidth: 2048);
      if (xfile == null) {
        if (mounted) setState(() => _parsing = false);
        return;
      }
      final bytes = await xfile.readAsBytes();
      _selectedFileName = xfile.name;
      final res = await ApiService.instance.uploadMultipart(
        endpoint: '/orders/parse-job-sheet',
        fileField: 'file',
        fileBytes: bytes,
        filename: xfile.name.isNotEmpty ? xfile.name : 'job_sheet.jpg',
      );
      _applyResponse(res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  Future<void> _parsePastedText() async {
    final txt = _rawTextCtrl.text.trim();
    if (txt.isEmpty) {
      setState(() => _error = 'Paste or type Job Sheet text first.');
      return;
    }
    setState(() {
      _error = null;
      _parsing = true;
    });
    try {
      final res = await ApiService.instance.post('/orders/parse-job-sheet', {'raw_text': txt});
      _selectedFileName = 'Pasted Text';
      _applyResponse(res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  void _applyResponse(Map<String, dynamic> res) {
    final extracted = (res['extracted'] is Map)
        ? Map<String, dynamic>.from(res['extracted'] as Map)
        : <String, dynamic>{};
    final cust = (extracted['customer'] is Map)
        ? Map<String, dynamic>.from(extracted['customer'] as Map)
        : <String, dynamic>{};
    final ord = (extracted['order'] is Map)
        ? Map<String, dynamic>.from(extracted['order'] as Map)
        : <String, dynamic>{};
    final rawJobs = (extracted['jobs'] is List) ? (extracted['jobs'] as List) : const [];
    final jobs = rawJobs.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

    for (final r in _jobRows) {
      r.dispose();
    }
    _jobRows.clear();

    final firstJob = jobs.isNotEmpty ? jobs.first : const <String, dynamic>{};
    final extBranchId = int.tryParse('${ord['branch_id'] ?? ''}');
    final extDate = DateTime.tryParse((ord['expected_delivery_date'] ?? '').toString());

    setState(() {
      _jobSheetUrl = (res['job_sheet_url'] ?? '').toString();
      _method = (res['extraction_method'] ?? 'heuristic').toString();
      _confidenceNote = (res['confidence_note'] ?? '').toString();
      _rawText = (res['raw_text'] ?? '').toString();
      if (_rawText.isNotEmpty && _rawTextCtrl.text.trim().isEmpty) {
        _rawTextCtrl.text = _rawText;
      }
      _order = ord;
      _custNameCtrl.text = (cust['name'] ?? '').toString();
      _custMobileCtrl.text = (cust['mobile'] ?? '').toString();
      _custAddrCtrl.text = (cust['delivery_address'] ?? '').toString();
      _paperOrderNoCtrl.text = (ord['paper_order_no'] ?? '').toString();
      _prodPlaceCtrl.text = (ord['production_place'] ?? '').toString();
      _grillCtrl.text = (ord['grill_model'] ?? firstJob['hardware'] ?? '').toString();
      _orderNotesCtrl.text = (ord['order_notes'] ?? '').toString();

      if (extBranchId != null && widget.branches.any((b) => int.tryParse('${b['id']}') == extBranchId)) {
        _selectedBranchId = extBranchId;
      }
      if (extDate != null) {
        _deliveryDate = extDate;
      }

      _commonWood = _pickOption((firstJob['wood_species'] ?? '').toString(), _woodOptions, fallback: _commonWood);
      _commonFrame = _pickOption((firstJob['frame_section'] ?? '').toString(), _frameOptions, fallback: _commonFrame);
      _commonPolish = _pickOption((firstJob['polish_shade'] ?? '').toString(), _polishOptions, fallback: _commonPolish);

      for (final j in jobs) {
        _jobRows.add(
          _EditableJobRow(
            category: _pickOption((j['woodwork_category'] ?? 'Window').toString(), _catOptions, fallback: _catOptions.first),
            height: _cleanDim(j['height_inches']),
            width: _cleanDim(j['width_inches']),
            qty: '${int.tryParse('${j['quantity'] ?? 1}') ?? 1}',
            note: (j['custom_notes'] ?? '').toString(),
            extra: j,
          ),
        );
      }
      if (_jobRows.isEmpty) {
        _jobRows.add(
          _EditableJobRow(
            category: _catOptions.first,
            height: '72',
            width: '60',
            qty: '1',
            note: '',
            extra: const {},
          ),
        );
      }
    });
  }

  int get _totalNos => _jobRows.fold<int>(0, (sum, r) {
        final q = int.tryParse(r.qtyCtrl.text.trim()) ?? 1;
        return sum + (q > 0 ? q : 1);
      });

  void _addJobRow() {
    final last = _jobRows.isNotEmpty ? _jobRows.last : null;
    setState(() {
      _jobRows.add(
        _EditableJobRow(
          category: last?.category ?? _catOptions.first,
          height: '',
          width: '',
          qty: '1',
          note: last?.noteCtrl.text.trim() ?? '',
          extra: const {},
        ),
      );
    });
  }

  void _removeJobRow(int idx) {
    if (_jobRows.length <= 1) return;
    setState(() {
      final removed = _jobRows.removeAt(idx);
      removed.dispose();
    });
  }

  void _complete({required bool placeNow}) {
    final builtJobs = <Map<String, dynamic>>[];
    final grillVal = _grillCtrl.text.trim();

    for (final r in _jobRows) {
      final w = double.tryParse(r.widthCtrl.text.trim()) ?? 0;
      final h = double.tryParse(r.heightCtrl.text.trim()) ?? 0;
      if (w <= 0 || h <= 0) {
        if (placeNow) {
          setState(() => _error = 'Every job row needs valid Height and Width before placing the order.');
          return;
        }
        continue;
      }
      final q = int.tryParse(r.qtyCtrl.text.trim()) ?? 1;
      builtJobs.add({
        ...r.extra,
        'woodwork_category': r.category,
        'width_inches': w,
        'height_inches': h,
        'frame_section': _commonFrame,
        'wood_species': _commonWood,
        'polish_shade': _commonPolish,
        'hardware': grillVal.isNotEmpty ? grillVal : (r.extra['hardware'] ?? ''),
        'quantity': q > 0 ? q : 1,
        'custom_notes': r.noteCtrl.text.trim(),
      });
    }

    if (placeNow) {
      final custName = _custNameCtrl.text.trim();
      final mobDigits = _custMobileCtrl.text.replaceAll(RegExp(r'\D'), '');
      if (custName.isEmpty || mobDigits.length < 10) {
        setState(() => _error = 'Enter Customer Name and valid 10-digit Mobile Number to place order now.');
        return;
      }
      if (widget.productionMembers.isNotEmpty && _selectedProdUserId == null) {
        setState(() => _error = 'Select a Production Team Member before placing the order.');
        return;
      }
      if (builtJobs.isEmpty) {
        setState(() => _error = 'Add at least one job item with Height & Width.');
        return;
      }
    }

    final customFields = <Map<String, dynamic>>[];
    if (_order['custom_fields'] is List) {
      for (final item in (_order['custom_fields'] as List)) {
        if (item is Map) {
          final k = (item['field_key'] ?? '').toString();
          if (k != 'paper_order_no' && k != 'grill_model' && k != 'order_notes') {
            customFields.add(Map<String, dynamic>.from(item));
          }
        }
      }
    }
    if (_paperOrderNoCtrl.text.trim().isNotEmpty) {
      customFields.add({
        'field_key': 'paper_order_no',
        'label': 'Paper Order No',
        'value': _paperOrderNoCtrl.text.trim(),
        'show_in_workshop': true,
      });
    }
    if (grillVal.isNotEmpty) {
      customFields.add({
        'field_key': 'grill_model',
        'label': 'Grill Model',
        'value': grillVal,
        'show_in_workshop': true,
      });
    }
    if (_orderNotesCtrl.text.trim().isNotEmpty) {
      customFields.add({
        'field_key': 'order_notes',
        'label': 'Order Notes',
        'value': _orderNotesCtrl.text.trim(),
        'show_in_workshop': true,
      });
    }

    final orderPayload = <String, dynamic>{
      ..._order,
      if (_selectedBranchId != null) 'branch_id': _selectedBranchId,
      'paper_order_no': _paperOrderNoCtrl.text.trim(),
      'production_place': _prodPlaceCtrl.text.trim(),
      'grill_model': grillVal,
      'order_notes': _orderNotesCtrl.text.trim(),
      if (_deliveryDate != null) 'expected_delivery_date': DateFormat('yyyy-MM-dd').format(_deliveryDate!),
      'custom_fields': customFields,
    };

    final custPayload = <String, dynamic>{
      'name': _custNameCtrl.text.trim(),
      'mobile': _custMobileCtrl.text.replaceAll(RegExp(r'\D'), ''),
      'delivery_address': _custAddrCtrl.text.trim(),
    };

    Navigator.pop(
      context,
      JobSheetParseResult(
        jobSheetUrl: _jobSheetUrl ?? '',
        extractionMethod: _method,
        confidenceNote: _confidenceNote,
        rawText: _rawText,
        customer: custPayload,
        order: orderPayload,
        jobs: builtJobs,
        placeOrderImmediately: placeNow,
        selectedProductionUserId: _selectedProdUserId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.sizeOf(context).height * 0.92;
    final hasExtracted = _jobRows.isNotEmpty || (_jobSheetUrl ?? '').isNotEmpty;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 14 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(10)),
            ),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.softBlueBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.document_scanner_rounded, color: AppTheme.info),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Import Job Sheet (Photo / PDF)',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                      ),
                      Text(
                        'Reads Tamil/English sheets & places all jobs as 1 Order',
                        style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                children: [
                  // Upload triggers
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _parsing ? null : () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_rounded, size: 17),
                        label: const Text('Camera'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _parsing ? null : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_rounded, size: 17),
                        label: const Text('Gallery'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _parsing ? null : _pickPdf,
                        icon: const Icon(Icons.picture_as_pdf_rounded, size: 17),
                        label: const Text('Pick PDF'),
                      ),
                      TextButton.icon(
                        onPressed: _parsing ? null : () => setState(() => _showTextBox = !_showTextBox),
                        icon: const Icon(Icons.text_snippet_outlined, size: 17),
                        label: Text(_showTextBox ? 'Hide Text' : 'Paste Text'),
                      ),
                    ],
                  ),

                  if (_showTextBox) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _rawTextCtrl,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Paste Job Sheet / Tamil / WhatsApp Text',
                        hintText: 'பெயர்: திருமதி. திவ்யா\nசெல் நம்பர்: 9176259003\nஊர்: படப்பாக்கம்\nஆர்டர் எண்: CHR1-107\nமரம்: தேக்கு 4x3 சீலர்\n72"x60" Window (1)\n70"x48" Window (2)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _parsing ? null : _parsePastedText,
                        icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                        label: const Text('Extract All Jobs from Text'),
                      ),
                    ),
                  ],

                  if (_parsing) ...[
                    const SizedBox(height: 20),
                    const Center(
                      child: Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 10),
                          Text(
                            'Reading Tamil/English Job Sheet & extracting all jobs...',
                            style: TextStyle(fontSize: 12.2, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Text(_error!, style: const TextStyle(color: AppTheme.danger, fontSize: 12)),
                    ),
                  ],

                  if (hasExtracted && !_parsing) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _method == 'attachment_only'
                                    ? Icons.warning_amber_rounded
                                    : Icons.check_circle_rounded,
                                color: _method == 'attachment_only' ? AppTheme.warning : AppTheme.success,
                                size: 19,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _method == 'attachment_only'
                                      ? 'Attached ${_selectedFileName ?? 'Job Sheet'} (AI OCR Not Configured)'
                                      : 'Parsed ${_selectedFileName ?? 'Job Sheet'} (${_method.toUpperCase()})',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.softBlueBg,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${_jobRows.length} Jobs • $_totalNos Nos',
                                  style: const TextStyle(fontSize: 10.8, fontWeight: FontWeight.w800, color: AppTheme.info),
                                ),
                              ),
                            ],
                          ),
                          if (_confidenceNote.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                              decoration: BoxDecoration(
                                color: _method == 'attachment_only'
                                    ? const Color(0xFFFEF3C7)
                                    : const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: _method == 'attachment_only'
                                      ? const Color(0xFFFDE68A)
                                      : const Color(0xFFBBF7D0),
                                ),
                              ),
                              child: Text(
                                _confidenceNote,
                                style: TextStyle(
                                  fontSize: 11.2,
                                  fontWeight: FontWeight.w600,
                                  color: _method == 'attachment_only'
                                      ? const Color(0xFF92400E)
                                      : const Color(0xFF166534),
                                ),
                              ),
                            ),
                          ],
                          if ((_jobSheetUrl ?? '').isNotEmpty &&
                              !_jobSheetUrl!.toLowerCase().endsWith('.pdf')) ...[
                            const SizedBox(height: 8),
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => UiKit.showFullImagePopup(
                                context,
                                imageUrl: ApiService.instance.mediaUrl(_jobSheetUrl!),
                                title: _selectedFileName ?? 'Uploaded Job Sheet',
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppTheme.border),
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: Image.network(
                                        ApiService.instance.mediaUrl(_jobSheetUrl!),
                                        width: 44,
                                        height: 54,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(Icons.image_outlined, size: 28, color: AppTheme.textMuted),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Uploaded Job Sheet Attached',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                                          ),
                                          Text(
                                            'Tap to zoom & view original handwritten sheet',
                                            style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.zoom_in_rounded, color: AppTheme.info, size: 20),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          // Editable Customer & Order Details right in sheet!
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _custNameCtrl,
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                  decoration: const InputDecoration(
                                    labelText: 'Customer Name *',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _custMobileCtrl,
                                  keyboardType: TextInputType.phone,
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                  decoration: const InputDecoration(
                                    labelText: 'Mobile (10 digits) *',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _custAddrCtrl,
                                  style: const TextStyle(fontSize: 12.2),
                                  decoration: const InputDecoration(
                                    labelText: 'Place / Address (ஊர்)',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _paperOrderNoCtrl,
                                  style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700),
                                  decoration: const InputDecoration(
                                    labelText: 'Paper Order No (CHR1-107)',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _prodPlaceCtrl,
                                  style: const TextStyle(fontSize: 12.2),
                                  decoration: const InputDecoration(
                                    labelText: 'Production Place',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                  ),
                                  onPressed: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _deliveryDate ?? DateTime.now().add(const Duration(days: 10)),
                                      firstDate: DateTime(2024),
                                      lastDate: DateTime(2030),
                                    );
                                    if (picked != null) setState(() => _deliveryDate = picked);
                                  },
                                  icon: const Icon(Icons.calendar_today_rounded, size: 14),
                                  label: Text(
                                    _deliveryDate != null
                                        ? 'Del: ${DateFormat('yyyy-MM-dd').format(_deliveryDate!)}'
                                        : 'Delivery Date',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (widget.productionMembers.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              key: ValueKey('js_prod_$_selectedProdUserId'),
                              initialValue: widget.productionMembers.any((m) => int.tryParse('${m['id']}') == _selectedProdUserId)
                                  ? _selectedProdUserId
                                  : null,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Assign Production Team Member *',
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                              ),
                              style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: AppTheme.textDark),
                              items: widget.productionMembers.map((m) {
                                final id = int.tryParse('${m['id']}') ?? 0;
                                return DropdownMenuItem<int>(value: id, child: Text('${m['name']}'));
                              }).toList(),
                              onChanged: (v) => setState(() => _selectedProdUserId = v),
                            ),
                          ],
                          const SizedBox(height: 8),
                          // Common Wood, Frame & Sealer row
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  key: ValueKey('js_wood_$_commonWood'),
                                  initialValue: _commonWood,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Wood',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                  ),
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.textDark),
                                  items: {..._woodOptions, _commonWood}
                                      .map((w) => DropdownMenuItem(value: w, child: Text(w, overflow: TextOverflow.ellipsis)))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) setState(() => _commonWood = v);
                                  },
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  key: ValueKey('js_frame_$_commonFrame'),
                                  initialValue: _commonFrame,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Frame',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                  ),
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.textDark),
                                  items: {..._frameOptions, _commonFrame}
                                      .map((f) => DropdownMenuItem(value: f, child: Text(f, overflow: TextOverflow.ellipsis)))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) setState(() => _commonFrame = v);
                                  },
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  key: ValueKey('js_polish_$_commonPolish'),
                                  initialValue: _commonPolish,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Sealer/Polish',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                  ),
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.textDark),
                                  items: {..._polishOptions, _commonPolish}
                                      .map((p) => DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis)))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) setState(() => _commonPolish = v);
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _grillCtrl,
                                  style: const TextStyle(fontSize: 12),
                                  decoration: const InputDecoration(
                                    labelText: 'Grill / Hardware Model',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _orderNotesCtrl,
                                  style: const TextStyle(fontSize: 12),
                                  decoration: const InputDecoration(
                                    labelText: 'Order Notes (குறிப்பு)',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Extracted Jobs (${_jobRows.length}) — Editable Table:',
                                  style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                                ),
                              ),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: _addJobRow,
                                icon: const Icon(Icons.add_rounded, size: 15),
                                label: const Text('Add Row', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ..._jobRows.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final r = entry.value;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 7),
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.border),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 10,
                                        backgroundColor: AppTheme.info,
                                        child: Text(
                                          '${idx + 1}',
                                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Expanded(
                                        flex: 3,
                                        child: DropdownButtonFormField<String>(
                                          key: ValueKey('js_row_${idx}_${r.category}'),
                                          initialValue: r.category,
                                          isExpanded: true,
                                          decoration: const InputDecoration(
                                            isDense: true,
                                            contentPadding: EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                                          ),
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.textDark),
                                          items: _catOptions
                                              .map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis)))
                                              .toList(),
                                          onChanged: (v) {
                                            if (v != null) setState(() => r.category = v);
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        flex: 2,
                                        child: TextField(
                                          controller: r.heightCtrl,
                                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                          decoration: const InputDecoration(
                                            labelText: 'H"',
                                            isDense: true,
                                            contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                                          ),
                                        ),
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 2),
                                        child: Text('×', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: TextField(
                                          controller: r.widthCtrl,
                                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                          decoration: const InputDecoration(
                                            labelText: 'W"',
                                            isDense: true,
                                            contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      SizedBox(
                                        width: 44,
                                        child: TextField(
                                          controller: r.qtyCtrl,
                                          keyboardType: TextInputType.number,
                                          onChanged: (_) => setState(() {}),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                                          decoration: const InputDecoration(
                                            labelText: 'Qty',
                                            isDense: true,
                                            contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 7),
                                          ),
                                        ),
                                      ),
                                      if (_jobRows.length > 1)
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                          padding: EdgeInsets.zero,
                                          onPressed: () => _removeJobRow(idx),
                                          icon: const Icon(Icons.close_rounded, size: 16, color: AppTheme.danger),
                                        ),
                                    ],
                                  ),
                                  if (r.noteCtrl.text.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    TextField(
                                      controller: r.noteCtrl,
                                      style: const TextStyle(fontSize: 11),
                                      decoration: const InputDecoration(
                                        hintText: 'Item note / model',
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (hasExtracted && !_parsing) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _complete(placeNow: false),
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: const Text('Fill Order Form'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
                      onPressed: () => _complete(placeNow: true),
                      icon: const Icon(Icons.flash_on_rounded, size: 18),
                      label: Text('Place Order (${_jobRows.length})'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
