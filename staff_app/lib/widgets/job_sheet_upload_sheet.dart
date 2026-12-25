import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:url_launcher/url_launcher.dart';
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
  static const _geminiKeyPref = 'wd_gemini_api_key';

  final _rawTextCtrl = TextEditingController();
  final _geminiKeyCtrl = TextEditingController();
  final _custNameCtrl = TextEditingController();
  final _custMobileCtrl = TextEditingController();
  final _custAddrCtrl = TextEditingController();
  final _paperOrderNoCtrl = TextEditingController();
  final _prodPlaceCtrl = TextEditingController();
  final _grillCtrl = TextEditingController();
  final _orderNotesCtrl = TextEditingController();

  bool _parsing = false;
  bool _showTextBox = false;
  bool _showKeyEditor = false;
  String? _error;
  String? _selectedFileName;
  String _savedGeminiKey = '';

  Uint8List? _lastFileBytes;
  String? _lastFileMime;

  String? _jobSheetUrl;
  String _method = '';
  String _confidenceNote = '';
  String _rawText = '';
  Map<String, dynamic> _order = {};
  final List<_EditableJobRow> _jobRows = [];

  int? _selectedProdUserId;
  int? _selectedBranchId;
  late List<Map<String, dynamic>> _productionMembers;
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

    _productionMembers = List<Map<String, dynamic>>.from(widget.productionMembers);
    _selectedBranchId = widget.defaultBranchId ??
        (widget.branches.isNotEmpty ? int.tryParse('${widget.branches.first['id']}') : null);
    _selectedProdUserId = widget.defaultProductionUserId ??
        (_productionMembers.isNotEmpty ? int.tryParse('${_productionMembers.first['id']}') : null);
    _loadSavedGeminiKey();
    if (_productionMembers.isEmpty) {
      _loadProductionMembersFallback();
    }
  }

  Future<void> _loadProductionMembersFallback() async {
    try {
      final res = await ApiService.instance.get('/production/team');
      final raw = (res['members'] as List?) ?? [];
      final list = raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
      if (mounted && list.isNotEmpty) {
        setState(() {
          _productionMembers = list;
          _selectedProdUserId ??= int.tryParse('${list.first['id']}');
        });
      }
    } catch (_) {}
  }

  Future<void> _loadSavedGeminiKey() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final k = (prefs.getString(_geminiKeyPref) ?? '').trim();
      if (mounted && k.isNotEmpty) {
        setState(() {
          _savedGeminiKey = k;
          _geminiKeyCtrl.text = k;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveGeminiKeyAndRescan() async {
    final key = _geminiKeyCtrl.text.trim();
    if (key.isEmpty) {
      setState(() => _error = 'Please paste a valid Google Gemini API Key (starts with AIza...).');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_geminiKeyPref, key);
    if (!mounted) return;
    setState(() {
      _savedGeminiKey = key;
      _showKeyEditor = false;
      _error = null;
    });

    // Also try saving silently to server Master Settings if supported (admin/owner)
    try {
      await ApiService.instance.updateMasterSettings({'gemini_api_key': key});
    } catch (_) {}

    // Immediately re-scan the already uploaded photo/PDF bytes!
    if (_lastFileBytes != null && _lastFileMime != null) {
      setState(() => _parsing = true);
      try {
        final aiExtracted = await _scanWithGeminiDirect(_lastFileBytes!, _lastFileMime!, key);
        if (!mounted) return;
        _applyResponse({
          'job_sheet_url': _jobSheetUrl ?? '',
          'extraction_method': 'gemini_vision',
          'confidence_note': 'Extracted customer & all jobs automatically using Gemini Vision OCR!',
          'raw_text': (aiExtracted['raw_text'] ?? '').toString(),
          'extracted': aiExtracted,
        });
      } catch (e) {
        if (mounted) {
          setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
        }
      } finally {
        if (mounted) setState(() => _parsing = false);
      }
    }
  }

  Future<Map<String, dynamic>> _scanWithGeminiDirect(
    Uint8List bytes,
    String mimeType,
    String apiKey,
  ) async {
    final branchNames = widget.branches.map((b) => '${b['name']} (prefix ${b['order_prefix']})').toList();
    final prompt = '''
You are extracting a woodwork / wooden door, frame & window order from an uploaded Suresh Timbers Job Sheet (handwritten or printed, Tamil and/or English photo or PDF).
Return ONLY valid JSON matching this exact schema:
{
  "customer": { "name": "", "mobile": "", "delivery_address": "" },
  "order": { "branch_name": "", "paper_order_no": "", "expected_delivery_date": "YYYY-MM-DD or empty", "priority": "Normal", "production_place": "", "grill_model": "", "order_notes": "" },
  "jobs": [
    {
      "woodwork_category": "Window",
      "width_inches": 60,
      "height_inches": 72,
      "frame_section": "4 x 3 inch",
      "door_thickness": "1.75 inch (45mm)",
      "leaf_type": "Double Leaf",
      "wood_species": "Burma Teak",
      "polish_shade": "Sealer",
      "carving_pattern": "",
      "hardware": "",
      "quantity": 1,
      "custom_notes": ""
    }
  ],
  "raw_text": "brief plain text summary"
}

CRITICAL RULES FOR TAMIL / SURESH TIMBERS HANDWRITTEN JOB SHEETS:
1. Tamil Headers:
   - 'பெயர்' -> customer.name
   - 'செல் நம்பர்' -> customer.mobile (10 digits only)
   - 'ஊர்' -> customer.delivery_address
   - 'ஆர்டர் எண்' -> order.paper_order_no (e.g. 'CHR1-107')
   - 'தயாரிக்கும் இடம்' -> order.production_place (e.g. 'ஏழுமலை')
   - 'டெலிவரி தேதி' -> order.expected_delivery_date (convert DD.MM.YYYY to YYYY-MM-DD)
   - IGNORE price/amount/advance/balance columns ('விலை', 'தொகை', 'முன்பணம்', 'பாக்கி தொகை').
2. Multi-Row Table Extraction (DO NOT MERGE ROWS!):
   - Every single dimension row in the table (e.g. 72"x60" (1), 72"x66" (1), 70"x48" (2), 48"x60" (1), 48"x36" (1), 72"x60" (2), 70"x42" (2), 70"x24" (1), 72"x60" (1), 74"x54" (1)) MUST be output as its own separate entry in jobs[].
   - Note: In Suresh Timbers window sheets written like 72" x 60", the vertical side number (72") is height_inches and the horizontal top number (60") is width_inches!
   - A circled number before an arrow like '(1) ->' or '(2) ->' is that row's quantity.
   - Ditto marks like '(")' repeat the item type from the previous row (e.g. 'Window + Shutter' -> woodwork_category='Window', custom_notes='Window + Shutter').
   - Note vertical bar sketches in custom_notes (e.g. 'Window + Shutter (4-part)', '(3-part)', '(2-part)').
   - Tamil categories: 'ஜன்னல்' / 'ஜன்னல் தட்டி' / 'லூவர்' / 'Window + Shutter' -> 'Window'; 'மெயின் நிலை' / 'உள்நிலை' -> 'Wood Frames' (unless row explicitly says Window+Shutter or Door); 'டோர்' -> 'Door'.
3. Sheet-Wide Common Specs (Propagate to ALL jobs unless overridden):
   - 'மரம்' written once (e.g. 'தேக்கு' -> 'Burma Teak', '4x3' -> frame_section '4 x 3 inch') applies to ALL rows.
   - 'சீலர் / பாலிஷ்' written once (e.g. 'அனைத்திற்கும் சீலர்' -> polish_shade 'Sealer') applies to ALL rows.
   - Bottom/margin bullet notes ('*', 'குறிப்பு'): put grill model (e.g. '12mm Grill ஏணிப்படி மாடல்') in order.grill_model & job hardware, knot/nail notes ('அனைத்திற்கும் நாட் வேண்டும் (1 1/4 ஆணி)') in job hardware/custom_notes, and general notes ('ஜன்னல் முதலில் கொடுக்கவும்', site instructions) in order.order_notes.
4. Configured options:
   - Branches: ${jsonEncode(branchNames)}
   - Categories: ${jsonEncode(_catOptions)}
   - Wood Species: ${jsonEncode(_woodOptions)}
   - Frame Sections: ${jsonEncode(_frameOptions)}
   - Polish Shades: ${jsonEncode(_polishOptions)}
''';

    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {
              'inline_data': {
                'mime_type': mimeType,
                'data': base64Encode(bytes),
              },
            },
            {'text': prompt},
          ],
        }
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'temperature': 0.1,
      },
    });

    http.Response? lastRes;
    String lastErr = '';
    for (final model in const ['gemini-2.5-flash', 'gemini-2.0-flash']) {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${Uri.encodeQueryComponent(apiKey)}',
      );
      final res = await http
          .post(uri, headers: const {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 60));
      lastRes = res;
      if (res.statusCode == 200) break;
      try {
        final errJson = jsonDecode(res.body);
        lastErr = (errJson['error']?['message'] ?? 'HTTP ${res.statusCode}').toString();
      } catch (_) {
        lastErr = 'HTTP ${res.statusCode}';
      }
    }

    if (lastRes == null || lastRes.statusCode != 200) {
      throw Exception('Gemini AI OCR failed ($lastErr). Check your Gemini API Key.');
    }

    final decoded = jsonDecode(lastRes.body);
    final parts = (decoded['candidates'] is List && (decoded['candidates'] as List).isNotEmpty)
        ? (decoded['candidates'][0]['content']?['parts'] as List? ?? const [])
        : const [];
    final buf = StringBuffer();
    for (final p in parts) {
      if (p is Map && p['thought'] == true) continue;
      if (p is Map && p['text'] != null) buf.write(p['text'].toString());
    }
    var rawJson = buf.toString().trim();
    final fence = RegExp(r'```(?:json)?\s*(\{[\s\S]*\})\s*```').firstMatch(rawJson);
    if (fence != null) {
      rawJson = fence.group(1)!.trim();
    } else {
      final start = rawJson.indexOf('{');
      final end = rawJson.lastIndexOf('}');
      if (start >= 0 && end > start) {
        rawJson = rawJson.substring(start, end + 1);
      }
    }

    final parsed = jsonDecode(rawJson);
    if (parsed is! Map || parsed['jobs'] is! List || (parsed['jobs'] as List).isEmpty) {
      throw Exception('AI could not detect job rows in this image. Please try a clearer photo.');
    }
    return Map<String, dynamic>.from(parsed);
  }

  @override
  void dispose() {
    _rawTextCtrl.dispose();
    _geminiKeyCtrl.dispose();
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
    final partial = opts.where((o) => o.toLowerCase().contains(trimmed.toLowerCase()) || trimmed.toLowerCase().contains(o.toLowerCase()));
    if (partial.isNotEmpty) return partial.first;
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

  String _mimeFromFilename(String name, {String fallback = 'image/jpeg'}) {
    final low = name.toLowerCase();
    if (low.endsWith('.pdf')) return 'application/pdf';
    if (low.endsWith('.png')) return 'image/png';
    if (low.endsWith('.webp')) return 'image/webp';
    return fallback;
  }

  Future<void> _uploadAndScan({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
    String localPdfText = '',
  }) async {
    _selectedFileName = filename;
    _lastFileBytes = bytes;
    _lastFileMime = mimeType;

    // 1. Upload to backend so the original Job Sheet file is stored & attached to the order
    final res = await ApiService.instance.uploadMultipart(
      endpoint: '/orders/parse-job-sheet',
      fileField: 'file',
      fileBytes: bytes,
      filename: filename,
      fields: {
        if (localPdfText.isNotEmpty) 'extracted_text': localPdfText,
      },
    );

    final serverMethod = (res['extraction_method'] ?? '').toString();
    if (_savedGeminiKey.isEmpty) {
      await _loadSavedGeminiKey();
    }
    // 2. If server returned attachment_only (no Gemini key on server) and we have a saved Gemini key in app, scan directly!
    if (serverMethod == 'attachment_only' && _savedGeminiKey.isNotEmpty) {
      try {
        final aiExtracted = await _scanWithGeminiDirect(bytes, mimeType, _savedGeminiKey);
        if (!mounted) return;
        _applyResponse({
          'job_sheet_url': (res['job_sheet_url'] ?? '').toString(),
          'extraction_method': 'gemini_vision',
          'confidence_note': 'Extracted customer & all jobs automatically using Gemini Vision OCR!',
          'raw_text': (aiExtracted['raw_text'] ?? '').toString(),
          'extracted': aiExtracted,
        });
        return;
      } catch (e) {
        if (mounted) {
          _error = e.toString().replaceFirst('Exception: ', '');
        }
      }
    }

    _applyResponse(res);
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
      final localText = _extractPdfTextLocally(bytes);
      await _uploadAndScan(
        bytes: bytes,
        filename: file.name,
        mimeType: 'application/pdf',
        localPdfText: localText,
      );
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
      final fname = xfile.name.isNotEmpty ? xfile.name : 'job_sheet.jpg';
      await _uploadAndScan(
        bytes: bytes,
        filename: fname,
        mimeType: _mimeFromFilename(fname),
      );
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

  DateTime? _parseFlexibleDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final iso = DateTime.tryParse(s);
    if (iso != null) return iso;
    final m = RegExp(r'^(\d{1,2})[./-](\d{1,2})[./-](\d{2,4})$').firstMatch(s);
    if (m != null) {
      final d = int.tryParse(m.group(1)!) ?? 0;
      final mo = int.tryParse(m.group(2)!) ?? 0;
      var y = int.tryParse(m.group(3)!) ?? 0;
      if (y < 100) y += 2000;
      if (d >= 1 && d <= 31 && mo >= 1 && mo <= 12 && y >= 2000) {
        return DateTime(y, mo, d);
      }
    }
    return null;
  }

  Future<void> _openGeminiKeyPage() async {
    final uri = Uri.parse('https://aistudio.google.com/apikey');
    try {
      await launchUrl(
        uri,
        mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
    } catch (_) {}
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
    var extBranchId = int.tryParse('${ord['branch_id'] ?? ''}');
    if (extBranchId == null && widget.branches.isNotEmpty) {
      final bName = (ord['branch_name'] ?? '').toString().trim().toLowerCase();
      final paperNo = (ord['paper_order_no'] ?? '').toString().trim().toLowerCase();
      for (final b in widget.branches) {
        final name = (b['name'] ?? '').toString().trim().toLowerCase();
        final pfx = (b['order_prefix'] ?? '').toString().trim().toLowerCase();
        if ((bName.isNotEmpty && (name.contains(bName) || bName.contains(name) || pfx == bName)) ||
            (paperNo.isNotEmpty && pfx.isNotEmpty && paperNo.startsWith(pfx))) {
          extBranchId = int.tryParse('${b['id']}');
          break;
        }
      }
    }
    final extDate = _parseFlexibleDate((ord['expected_delivery_date'] ?? '').toString());
    final method = (res['extraction_method'] ?? 'heuristic').toString();

    setState(() {
      final newSheetUrl = (res['job_sheet_url'] ?? '').toString().trim();
      if (newSheetUrl.isNotEmpty) {
        _jobSheetUrl = newSheetUrl;
      }
      _method = method;
      _confidenceNote = (res['confidence_note'] ?? '').toString();
      _rawText = (res['raw_text'] ?? '').toString();
      if (_rawText.isNotEmpty && _rawTextCtrl.text.trim().isEmpty) {
        _rawTextCtrl.text = _rawText;
      }
      _order = ord;
      _custNameCtrl.text = (cust['name'] ?? '').toString();
      _custMobileCtrl.text = (cust['mobile'] ?? '').toString().replaceAll(RegExp(r'\D'), '');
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
      final rawPolish = (firstJob['polish_shade'] ?? '').toString();
      _commonPolish = rawPolish.toLowerCase().contains('sealer') || rawPolish.contains('சீலர்')
          ? 'Sealer'
          : _pickOption(rawPolish, _polishOptions, fallback: _commonPolish);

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

  void _duplicateLastJobRow() {
    if (_jobRows.isEmpty) {
      _addJobRow();
      return;
    }
    final last = _jobRows.last;
    setState(() {
      _jobRows.add(
        _EditableJobRow(
          category: last.category,
          height: last.heightCtrl.text.trim(),
          width: last.widthCtrl.text.trim(),
          qty: last.qtyCtrl.text.trim().isNotEmpty ? last.qtyCtrl.text.trim() : '1',
          note: last.noteCtrl.text.trim(),
          extra: Map<String, dynamic>.from(last.extra),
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
      if (_productionMembers.isNotEmpty && _selectedProdUserId == null) {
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

    final rawPri = (_order['priority'] ?? '').toString().trim();
    final orderPayload = <String, dynamic>{
      ..._order,
      if (_selectedBranchId != null) 'branch_id': _selectedBranchId,
      'priority': rawPri.isNotEmpty ? rawPri : 'Normal',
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
    final isAttachmentOnly = _method == 'attachment_only';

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
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => setState(() => _showKeyEditor = !_showKeyEditor),
                  icon: Icon(
                    Icons.vpn_key_rounded,
                    size: 15,
                    color: _savedGeminiKey.isNotEmpty ? AppTheme.success : AppTheme.warning,
                  ),
                  label: Text(
                    _savedGeminiKey.isNotEmpty ? 'AI Ready' : 'AI Key',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: _savedGeminiKey.isNotEmpty ? AppTheme.success : AppTheme.warning,
                    ),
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
                      if (!kIsWeb)
                        ElevatedButton.icon(
                          onPressed: _parsing ? null : () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_rounded, size: 17),
                          label: const Text('Camera'),
                        ),
                      OutlinedButton.icon(
                        onPressed: _parsing ? null : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_rounded, size: 17),
                        label: Text(kIsWeb ? 'Upload Image' : 'Gallery'),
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

                  if (_showKeyEditor) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Google Gemini API Key (For Tamil/English Handwritten Photo OCR)',
                                  style: TextStyle(fontSize: 11.6, fontWeight: FontWeight.w800, color: Color(0xFF1E3A8A)),
                                ),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: _openGeminiKeyPage,
                                child: const Text(
                                  'Get Free Key ↗',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.info),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _geminiKeyCtrl,
                                  obscureText: true,
                                  style: const TextStyle(fontSize: 12),
                                  decoration: const InputDecoration(
                                    hintText: 'Paste Gemini API Key (AIza...)',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: _parsing ? null : _saveGeminiKeyAndRescan,
                                child: Text(_lastFileBytes != null ? 'Save & Scan' : 'Save Key'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_showTextBox) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _rawTextCtrl,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Paste Job Sheet / Tamil / WhatsApp Text',
                        hintText:
                            'பெயர்: திருமதி. திவ்யா\nசெல் நம்பர்: 9176259003\nஊர்: படப்பாக்கம்\nஆர்டர் எண்: CHR1-107\nமரம்: தேக்கு 4x3 சீலர்\n72"x60" Window (1)\n70"x48" Window (2)',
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
                                isAttachmentOnly ? Icons.auto_fix_high_rounded : Icons.check_circle_rounded,
                                color: isAttachmentOnly ? AppTheme.info : AppTheme.success,
                                size: 19,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  isAttachmentOnly
                                      ? 'Sheet Attached — Enable AI OCR or Add Rows Below'
                                      : 'Auto-Extracted ${_selectedFileName ?? 'Job Sheet'} (${_method.toUpperCase()})',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.8),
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
                          // Inline 1-time Gemini API Key setup right inside the card when AI OCR isn't configured yet
                          if (isAttachmentOnly && _lastFileBytes != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFBFDBFE)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'Auto-extract ALL jobs from handwritten sheet (1-time free setup):',
                                          style: TextStyle(fontSize: 11.4, fontWeight: FontWeight.w800, color: Color(0xFF1E3A8A)),
                                        ),
                                      ),
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          minimumSize: Size.zero,
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: _openGeminiKeyPage,
                                        child: const Text(
                                          'Get Free Key ↗',
                                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.info),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _geminiKeyCtrl,
                                          obscureText: true,
                                          style: const TextStyle(fontSize: 12),
                                          decoration: const InputDecoration(
                                            hintText: 'Paste free Gemini API Key (AIza...)',
                                            isDense: true,
                                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                        ),
                                        onPressed: _saveGeminiKeyAndRescan,
                                        icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                                        label: const Text('Auto-Scan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  const Text(
                                    'Or tap Copy / + Add Row below to enter multiple jobs into this single order.',
                                    style: TextStyle(fontSize: 10.6, color: Color(0xFF334155)),
                                  ),
                                ],
                              ),
                            ),
                          ] else if (_confidenceNote.isNotEmpty && !isAttachmentOnly) ...[
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: const Color(0xFFBBF7D0)),
                              ),
                              child: Text(
                                _confidenceNote,
                                style: const TextStyle(fontSize: 11.2, fontWeight: FontWeight.w600, color: Color(0xFF166534)),
                              ),
                            ),
                          ],
                          if ((_jobSheetUrl ?? '').isNotEmpty && !_jobSheetUrl!.toLowerCase().endsWith('.pdf')) ...[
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
                          // Editable Customer & Order Details right in sheet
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
                          if (_productionMembers.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              key: ValueKey('js_prod_$_selectedProdUserId'),
                              initialValue: _productionMembers.any((m) => int.tryParse('${m['id']}') == _selectedProdUserId)
                                  ? _selectedProdUserId
                                  : null,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Assign Production Team Member *',
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                              ),
                              style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: AppTheme.textDark),
                              items: _productionMembers.map((m) {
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
                                  'Order Jobs (${_jobRows.length}) — Editable Table:',
                                  style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                                ),
                              ),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: _duplicateLastJobRow,
                                icon: const Icon(Icons.copy_rounded, size: 14),
                                label: const Text('Copy', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                              ),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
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
                                          key: ValueKey('js_row_h_$idx'),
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
                                          key: ValueKey('js_row_w_$idx'),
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
                                          key: ValueKey('js_row_qty_$idx'),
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
                                  const SizedBox(height: 4),
                                  TextField(
                                    key: ValueKey('js_row_note_$idx'),
                                    controller: r.noteCtrl,
                                    style: const TextStyle(fontSize: 11),
                                    decoration: const InputDecoration(
                                      hintText: 'Item note / model (e.g. Window + Shutter 4-part)',
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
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
                      label: Text('Place Order (${_jobRows.length} Jobs • $_totalNos Nos)'),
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
