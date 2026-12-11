import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../core/app_theme.dart';
import '../services/api_service.dart';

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
  });

  final String jobSheetUrl;
  final String extractionMethod;
  final String confidenceNote;
  final String rawText;
  final Map<String, dynamic> customer;
  final Map<String, dynamic> order;
  final List<Map<String, dynamic>> jobs;
  final bool placeOrderImmediately;
}

Future<JobSheetParseResult?> showJobSheetUploadSheet(BuildContext context) {
  return showModalBottomSheet<JobSheetParseResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => const _JobSheetUploadSheet(),
  );
}

class _JobSheetUploadSheet extends StatefulWidget {
  const _JobSheetUploadSheet();

  @override
  State<_JobSheetUploadSheet> createState() => _JobSheetUploadSheetState();
}

class _JobSheetUploadSheetState extends State<_JobSheetUploadSheet> {
  final _rawTextCtrl = TextEditingController();
  bool _parsing = false;
  bool _showTextBox = false;
  String? _error;
  String? _selectedFileName;

  String? _jobSheetUrl;
  String _method = '';
  String _confidenceNote = '';
  String _rawText = '';
  Map<String, dynamic> _customer = {};
  Map<String, dynamic> _order = {};
  List<Map<String, dynamic>> _jobs = [];

  @override
  void dispose() {
    _rawTextCtrl.dispose();
    super.dispose();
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

    setState(() {
      _jobSheetUrl = (res['job_sheet_url'] ?? '').toString();
      _method = (res['extraction_method'] ?? 'heuristic').toString();
      _confidenceNote = (res['confidence_note'] ?? '').toString();
      _rawText = (res['raw_text'] ?? '').toString();
      if (_rawText.isNotEmpty && _rawTextCtrl.text.trim().isEmpty) {
        _rawTextCtrl.text = _rawText;
      }
      _customer = cust;
      _order = ord;
      _jobs = jobs;
    });
  }

  void _complete({required bool placeNow}) {
    Navigator.pop(
      context,
      JobSheetParseResult(
        jobSheetUrl: _jobSheetUrl ?? '',
        extractionMethod: _method,
        confidenceNote: _confidenceNote,
        rawText: _rawText,
        customer: _customer,
        order: _order,
        jobs: _jobs,
        placeOrderImmediately: placeNow,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final hasExtracted = _jobs.isNotEmpty || _customer.isNotEmpty || (_jobSheetUrl ?? '').isNotEmpty;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.woodPrimary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.document_scanner_rounded, color: AppTheme.woodPrimary),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Upload Job Sheet (PDF / Image)',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.woodDark),
                      ),
                      Text(
                        'Extracts Customer, Dimensions, Wood & Multiple Jobs automatically',
                        style: TextStyle(fontSize: 11.5, color: Colors.black54),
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
            const SizedBox(height: 12),

            // Upload triggers
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _parsing ? null : _pickPdf,
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                  label: const Text('Pick PDF'),
                ),
                OutlinedButton.icon(
                  onPressed: _parsing ? null : () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded, size: 18),
                  label: const Text('Camera'),
                ),
                OutlinedButton.icon(
                  onPressed: _parsing ? null : () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded, size: 18),
                  label: const Text('Gallery'),
                ),
                TextButton.icon(
                  onPressed: _parsing ? null : () => setState(() => _showTextBox = !_showTextBox),
                  icon: const Icon(Icons.text_snippet_outlined, size: 18),
                  label: Text(_showTextBox ? 'Hide Text' : 'Paste Text'),
                ),
              ],
            ),

            if (_showTextBox) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _rawTextCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Paste Job Sheet Details / WhatsApp Text',
                  hintText: 'Customer: Ramesh 9876543210\n1. Main Door 42x84 Teak Qty 1\n2. Window 48x48 Teak Qty 4',
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _parsing ? null : _parsePastedText,
                  icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                  label: const Text('Extract Details from Text'),
                ),
              ),
            ],

            if (_parsing) ...[
              const SizedBox(height: 16),
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 8),
                    Text('Reading Job Sheet & extracting order specs...',
                        style: TextStyle(fontSize: 12, color: Colors.black54)),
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
                  color: AppTheme.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.danger.withValues(alpha: 0.35)),
                ),
                child: Text(_error!, style: const TextStyle(color: AppTheme.danger, fontSize: 12)),
              ),
            ],

            if (hasExtracted && !_parsing) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6EE),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.brass.withValues(alpha: 0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Parsed ${_selectedFileName ?? 'Job Sheet'} (${_method.toUpperCase()})',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    if (_confidenceNote.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(_confidenceNote, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                    ],
                    const Divider(height: 14),
                    Text(
                      'Customer: ${(_customer['name'] ?? '').toString().isNotEmpty ? _customer['name'] : 'Not detected'}'
                      '${(_customer['mobile'] ?? '').toString().isNotEmpty ? ' (${_customer['mobile']})' : ''}',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                    if ((_customer['delivery_address'] ?? '').toString().isNotEmpty)
                      Text('Address: ${_customer['delivery_address']}', style: const TextStyle(fontSize: 11.5)),
                    if ((_order['expected_delivery_date'] ?? '').toString().isNotEmpty ||
                        (_order['priority'] ?? '').toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Order: Priority ${_order['priority'] ?? 'Normal'}'
                          '${(_order['expected_delivery_date'] ?? '').toString().isNotEmpty ? ' • Delivery ${_order['expected_delivery_date']}' : ''}',
                          style: const TextStyle(fontSize: 11.5, color: AppTheme.woodPrimary),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text('Detected Jobs (${_jobs.length}):',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.woodDark)),
                    const SizedBox(height: 6),
                    ..._jobs.asMap().entries.map((entry) {
                      final i = entry.key + 1;
                      final j = entry.value;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Text(
                          'Job $i: ${j['woodwork_category'] ?? 'Door'} • ${j['width_inches'] ?? 36}" × ${j['height_inches'] ?? 84}" • '
                          '${j['wood_species'] ?? 'Teak Wood'} • ${j['leaf_type'] ?? 'Single Leaf'} • Qty ${j['quantity'] ?? 1}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 12),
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
                      label: const Text('Place Order Now'),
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
