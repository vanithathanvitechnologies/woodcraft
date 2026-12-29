import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../services/api_service.dart';
import '../../services/pdf_service.dart';
import '../../widgets/bulk_jobs_table_sheet.dart';
import '../../widgets/door_pictorial_guide.dart';
import '../../widgets/ui_kit.dart';
import 'order_form_helpers.dart';

class AiCombinerTab extends StatefulWidget {
  final Map<String, dynamic>? initialDesign;
  final int initialDesignNonce;
  const AiCombinerTab({
    super.key,
    this.initialDesign,
    this.initialDesignNonce = 0,
  });

  @override
  State<AiCombinerTab> createState() => _AiCombinerTabState();
}

class _AiCombinerTabState extends State<AiCombinerTab> with WidgetsBindingObserver {
  List<dynamic> _catalog = [];
  List<Map<String, dynamic>> _productionMembers = [];
  List<String> _categories = List<String>.from(AppConstants.woodworkCategories);
  bool _loadingCatalog = true;
  bool _settingsLoaded = false;

  // Master Settings: Branches, Select Masters & Admin Order Form Fields
  List<Map<String, dynamic>> _branches = [];
  int? _selectedBranchId;
  Map<String, List<String>> _selectMasters = OrderFormHelpers.defaultSelectMasters();
  List<Map<String, dynamic>> _orderFormFields =
      OrderFormHelpers.parseOrderFormFields(null);

  // Existing Customers + Mode Toggle
  List<Map<String, dynamic>> _customers = [];
  bool _useExistingCustomer = false;
  int? _selectedCustomerId;
  bool _savingCustomer = false;

  // Multi-Job Builder
  final List<OrderJobDraft> _savedJobs = [];
  int? _editingJobIndex;
  bool _activeFormPristineAfterAdd = false;

  // Dynamic Custom Field Controllers & Values
  final Map<String, TextEditingController> _customFieldCtrls = {};
  final Map<String, String> _jobCustomValues = {};
  final Map<String, String> _orderCustomValues = {};

  // "Other" option mode & textbox controllers for every Order Form Select Box
  final Set<String> _otherModeFields = {};
  final Map<String, TextEditingController> _otherTextCtrls = {};
  bool _branchOtherMode = false;
  final _otherBranchNameCtrl = TextEditingController();
  final _otherBranchPrefixCtrl = TextEditingController();

  // Selected catalog designs + element per design (any 1+ designs allowed)
  final Map<int, String> _selectedElements = {};

  // Specifications (active job)
  String _category = AppConstants.woodworkCategories.first;
  String _formWoodworkCategory = '';
  final _widthCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  String _frameSection = '';
  String _doorThickness = '';
  String _leafType = '';
  String _woodSpecies = '';
  String _polishShade = '';
  final _carvingCtrl = TextEditingController();
  final _hardwareCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  // AI Output
  bool _generating = false;
  String? _aiImageUrl;
  String? _aiGuideImageUrl;
  String? _aiPromptUsed;
  Map<String, Rect>? _aiElementRegions;
  List<PictorialElementItem> _aiBreakdownItems = [];
  double _aiOutputAspect = 0.75;

  // Customer & Production Assignment (Zero amount fields)
  final _custNameCtrl = TextEditingController();
  final _custMobileCtrl = TextEditingController();
  final _custAddressCtrl = TextEditingController();
  final _productionPlaceCtrl = TextEditingController();
  int? _selectedProductionUserId;
  String _priority = '';
  DateTime _deliveryDate = DateTime.now().add(const Duration(days: 14));
  bool _savingOrder = false;
  Map<String, dynamic>? _lastSavedOrder;

  int _appliedInitialDesignNonce = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final cached = ApiService.instance.cachedMasterSettings;
    if (cached != null) {
      _selectMasters = OrderFormHelpers.parseSelectMasters(cached['select_masters']);
      _orderFormFields = OrderFormHelpers.parseOrderFormFields(cached['order_form_fields']);
      _settingsLoaded = true;
      _applyCustomFieldDefaults();
    }
    _loadCatalog();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshMasterSettingsOnly();
    }
  }

  @override
  void didUpdateWidget(covariant AiCombinerTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDesignNonce != _appliedInitialDesignNonce && !_loadingCatalog) {
      _applyInitialDesignIfNeeded();
    }
  }

  void _applyInitialDesignIfNeeded() {
    final design = widget.initialDesign;
    if (design == null || widget.initialDesignNonce == _appliedInitialDesignNonce) return;
    _appliedInitialDesignNonce = widget.initialDesignNonce;

    final id = int.tryParse('${design['id']}');
    if (id == null) return;
    final designCat = (design['category'] ?? '').toString().trim();

    setState(() {
      if (designCat.isNotEmpty && _categories.isNotEmpty) {
        final matchedIdx = _categories.indexWhere((c) => c.toLowerCase() == designCat.toLowerCase());
        if (matchedIdx >= 0 && _categories[matchedIdx] != _category) {
          _category = _categories[matchedIdx];
          _selectedElements.clear();
        }
      }
      if (!_selectedElements.containsKey(id)) {
        final used = _selectedElements.values.toSet();
        final defaultEl = AppConstants.combineElements.firstWhere(
          (el) => !used.contains(el),
          orElse: () => AppConstants.combineElements[_selectedElements.length % AppConstants.combineElements.length],
        );
        _selectedElements[id] = defaultEl;
      }
      _markActiveEdited();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widthCtrl.dispose();
    _heightCtrl.dispose();
    _carvingCtrl.dispose();
    _hardwareCtrl.dispose();
    _qtyCtrl.dispose();
    _notesCtrl.dispose();
    _custNameCtrl.dispose();
    _custMobileCtrl.dispose();
    _custAddressCtrl.dispose();
    _productionPlaceCtrl.dispose();
    for (final c in _customFieldCtrls.values) {
      c.dispose();
    }
    for (final c in _otherTextCtrls.values) {
      c.dispose();
    }
    _otherBranchNameCtrl.dispose();
    _otherBranchPrefixCtrl.dispose();
    super.dispose();
  }

  TextEditingController _otherCtrlFor(String otherKey) {
    return _otherTextCtrls.putIfAbsent(otherKey, () => TextEditingController());
  }

  void _clearOtherModeForPrefix(String prefix) {
    _otherModeFields.removeWhere((k) => k.startsWith(prefix));
    _otherTextCtrls.removeWhere((k, c) {
      if (k.startsWith(prefix)) {
        c.dispose();
        return true;
      }
      return false;
    });
  }

  String _computedAutoBranchPrefix() {
    final typed = _otherBranchPrefixCtrl.text
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9_-]'), '');
    if (typed.isNotEmpty) return typed.length > 20 ? typed.substring(0, 20) : typed;
    final cleanName = _otherBranchNameCtrl.text
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (cleanName.length >= 3) return cleanName.substring(0, 3);
    if (cleanName.length >= 2) return cleanName;
    return 'BR';
  }

  TextEditingController _customCtrlFor(String section, String key) {
    final mapKey = '$section::$key';
    return _customFieldCtrls.putIfAbsent(mapKey, () {
      final initial = section == 'order' ? (_orderCustomValues[key] ?? '') : (_jobCustomValues[key] ?? '');
      return TextEditingController(text: initial);
    });
  }

  void _markActiveEdited() {
    if (_activeFormPristineAfterAdd) {
      _activeFormPristineAfterAdd = false;
    }
  }

  void _applyCustomFieldDefaults() {
    for (final f in _orderFormFields) {
      if (f['enabled'] == false || f['is_custom'] != true) continue;
      final key = (f['field_key'] ?? '').toString().trim();
      final section = (f['section'] ?? 'job').toString();
      final fieldType = (f['field_type'] ?? 'text').toString();
      final defVal = (f['default_value'] ?? '').toString().trim();
      if (key.isEmpty || defVal.isEmpty || fieldType == 'select') continue;
      final valMap = section == 'order' ? _orderCustomValues : _jobCustomValues;
      if ((valMap[key] ?? '').trim().isEmpty) {
        valMap[key] = defVal;
        final ctrlKey = '$section::$key';
        if (_customFieldCtrls.containsKey(ctrlKey) && _customFieldCtrls[ctrlKey]!.text.trim().isEmpty) {
          _customFieldCtrls[ctrlKey]!.text = defVal;
        }
      }
    }
  }

  void _syncDisabledAndMasterValues() {
    String syncMaster(String current, String masterKey, String fieldKey, {String section = 'job'}) {
      if (!OrderFormHelpers.isFieldEnabled(_orderFormFields, fieldKey)) return '';
      if (_otherModeFields.contains('$section::$fieldKey')) return current;
      final opts = _selectMasters[masterKey] ?? const <String>[];
      return opts.contains(current) ? current : '';
    }

    _frameSection = syncMaster(_frameSection, 'frame_sections', 'frame_section');
    _doorThickness = syncMaster(_doorThickness, 'door_thicknesses', 'door_thickness');
    _leafType = syncMaster(_leafType, 'leaf_types', 'leaf_type');
    _woodSpecies = syncMaster(_woodSpecies, 'wood_species', 'wood_species');
    _polishShade = syncMaster(_polishShade, 'polish_shades', 'polish_shade');
    _priority = syncMaster(_priority, 'priorities', 'priority', section: 'order');

    if (!OrderFormHelpers.isFieldEnabled(_orderFormFields, 'carving_pattern')) _carvingCtrl.clear();
    if (!OrderFormHelpers.isFieldEnabled(_orderFormFields, 'hardware')) _hardwareCtrl.clear();
    if (!OrderFormHelpers.isFieldEnabled(_orderFormFields, 'custom_notes')) _notesCtrl.clear();
    if (!OrderFormHelpers.isFieldEnabled(_orderFormFields, 'production_place')) _productionPlaceCtrl.clear();

    _applyCustomFieldDefaults();
  }

  Future<void> _refreshMasterSettingsOnly() async {
    try {
      final settingsRes = await ApiService.instance.getMasterSettings();
      if (!mounted) return;
      final settings = (settingsRes['settings'] is Map)
          ? Map<String, dynamic>.from(settingsRes['settings'] as Map)
          : <String, dynamic>{};
      if (settings.isEmpty) return;

      var rawBranches = (settings['branches'] as List?) ?? [];
      if (rawBranches.isEmpty) {
        final branchFallback = await ApiService.instance.getBranches();
        rawBranches = (branchFallback['branches'] as List?) ?? [];
      }
      final activeBranches = rawBranches
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .where((b) => b['is_active'] == null || b['is_active'] == 1 || b['is_active'] == true || '${b['is_active']}' == '1')
          .toList();

      final parsedMasters = OrderFormHelpers.parseSelectMasters(settings['select_masters']);
      final parsedFields = OrderFormHelpers.parseOrderFormFields(settings['order_form_fields']);

      setState(() {
        if (activeBranches.isNotEmpty) {
          _branches = activeBranches;
          final stillExists = _selectedBranchId != null &&
              _branches.any((b) => int.tryParse('${b['id']}') == _selectedBranchId);
          if (!stillExists) {
            final def = _branches.firstWhere(
              (b) => b['is_default'] == 1 || b['is_default'] == true || '${b['is_default']}' == '1',
              orElse: () => _branches.first,
            );
            _selectedBranchId = int.tryParse('${def['id']}');
          }
        }
        _selectMasters = parsedMasters;
        _orderFormFields = parsedFields;
        _settingsLoaded = true;
        _syncDisabledAndMasterValues();
      });
    } catch (_) {}
  }

  Future<void> _loadCatalog() async {
    setState(() => _loadingCatalog = true);
    try {
      final catalogFuture = ApiService.instance
          .get('/catalog')
          .catchError((_) => <String, dynamic>{});
      final categoriesFuture = ApiService.instance
          .get('/categories')
          .catchError((_) => <String, dynamic>{});
      final teamFuture = ApiService.instance
          .get('/production/team')
          .catchError((_) => <String, dynamic>{});
      final settingsFuture = ApiService.instance
          .getMasterSettings()
          .catchError((_) => <String, dynamic>{});
      final customersFuture = ApiService.instance
          .get('/customers?limit=250')
          .catchError((_) => <String, dynamic>{});

      final results = await Future.wait([
        catalogFuture,
        categoriesFuture,
        teamFuture,
        settingsFuture,
        customersFuture,
      ]);
      if (!mounted) return;

      final designs = (results[0]['designs'] as List?) ?? [];
      final rawCats = (results[1]['categories'] as List?) ?? [];
      final rawTeam = (results[2]['members'] as List?) ?? [];
      final settings = (results[3]['settings'] is Map)
          ? Map<String, dynamic>.from(results[3]['settings'] as Map)
          : <String, dynamic>{};
      final rawCustomers = (results[4]['customers'] as List?) ?? [];

      final teamList = rawTeam.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
      final custList = rawCustomers.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();

      var rawBranches = (settings['branches'] as List?) ?? [];
      if (rawBranches.isEmpty) {
        final branchFallback = await ApiService.instance
            .getBranches()
            .catchError((_) => <String, dynamic>{});
        rawBranches = (branchFallback['branches'] as List?) ?? [];
      }
      var activeBranches = rawBranches
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .where((b) => b['is_active'] == null || b['is_active'] == 1 || b['is_active'] == true || '${b['is_active']}' == '1')
          .toList();
      if (activeBranches.isEmpty) {
        activeBranches = [
          {
            'id': 1,
            'name': 'Main Branch',
            'branch_code': 'MAIN',
            'order_prefix': 'SUW',
            'city': '',
            'address': '',
            'phone': '',
            'manager_name': '',
            'is_active': 1,
          },
        ];
      }

      final parsedMasters = OrderFormHelpers.parseSelectMasters(settings['select_masters']);
      final parsedFields = OrderFormHelpers.parseOrderFormFields(settings['order_form_fields']);

      final dynamicCats = rawCats
          .map((c) => (c is Map ? (c['name'] ?? '') : c).toString().trim())
          .where((name) => name.isNotEmpty)
          .toList();

      List<String> mergedCats;
      if (dynamicCats.isNotEmpty) {
        mergedCats = dynamicCats;
      } else {
        final settingsCats = ((settings['categories'] as List?) ?? [])
            .map((c) => c.toString().trim())
            .where((name) => name.isNotEmpty)
            .toList();
        if (settingsCats.isNotEmpty) {
          mergedCats = settingsCats;
        } else {
          mergedCats = List<String>.from(AppConstants.woodworkCategories);
          for (final raw in designs) {
            final cat = ((raw as Map)['category'] ?? '').toString().trim();
            if (cat.isNotEmpty && !mergedCats.any((e) => e.toLowerCase() == cat.toLowerCase())) {
              mergedCats.add(cat);
            }
          }
        }
      }
      if (!mergedCats.any((c) => c.toLowerCase() == 'window')) {
        mergedCats.add('Window');
      }

      setState(() {
        if (designs.isNotEmpty || _catalog.isEmpty) {
          _catalog = designs;
        }
        if (teamList.isNotEmpty || _productionMembers.isEmpty) {
          _productionMembers = teamList;
        }
        if (custList.isNotEmpty || _customers.isEmpty) {
          _customers = custList;
        }
        _branches = activeBranches;
        _selectMasters = parsedMasters;
        _orderFormFields = parsedFields;
        _settingsLoaded = true;

        if (_branches.isNotEmpty) {
          final stillExists = _selectedBranchId != null &&
              _branches.any((b) => int.tryParse('${b['id']}') == _selectedBranchId);
          if (!stillExists) {
            final def = _branches.firstWhere(
              (b) => b['is_default'] == 1 || b['is_default'] == true || '${b['is_default']}' == '1',
              orElse: () => _branches.first,
            );
            _selectedBranchId = int.tryParse('${def['id']}');
          }
        }

        if (_selectedProductionUserId != null &&
            !_productionMembers.any((m) => int.tryParse('${m['id']}') == _selectedProductionUserId)) {
          _selectedProductionUserId = null;
        }
        _categories = mergedCats;
        if (_categories.isNotEmpty) {
          final matchedIdx = _categories.indexWhere((c) => c.toLowerCase() == _category.toLowerCase());
          if (matchedIdx >= 0) {
            _category = _categories[matchedIdx];
          } else {
            _category = _categories.first;
            _selectedElements.clear();
          }
        }

        _syncDisabledAndMasterValues();
      });
      _applyInitialDesignIfNeeded();
    } catch (_) {} finally {
      if (mounted) {
        setState(() {
          _loadingCatalog = false;
          _settingsLoaded = true;
        });
      }
    }
  }

  List<dynamic> get _filteredCatalog {
    final target = _category.trim().toLowerCase();
    return _catalog.where((raw) {
      final cat = (raw['category'] ?? '').toString().trim().toLowerCase();
      return cat == target;
    }).toList();
  }

  int _categoryCount(String cat) {
    final target = cat.trim().toLowerCase();
    return _catalog.where((raw) => (raw['category'] ?? '').toString().trim().toLowerCase() == target).length;
  }

  IconData _categoryIcon(String cat) {
    switch (cat.toLowerCase()) {
      case 'door':
        return Icons.door_front_door_rounded;
      case 'window':
        return Icons.window_rounded;
      case 'wood frames':
        return Icons.crop_portrait_rounded;
      case 'hard wood':
        return Icons.forest_rounded;
      default:
        return Icons.carpenter_rounded;
    }
  }

  void _selectCategory(String newCategory) {
    if (_category == newCategory && _formWoodworkCategory == newCategory) return;
    setState(() {
      _markActiveEdited();
      _category = newCategory;
      _formWoodworkCategory = newCategory;
      _selectedElements.clear();
      _aiImageUrl = null;
      _aiGuideImageUrl = null;
      _aiPromptUsed = null;
      _aiElementRegions = null;
      _aiBreakdownItems = [];
    });
  }

  void _applyCategoryDefaultsOnly(String cat) {
    _category = cat;
    _formWoodworkCategory = '';
    _selectedElements.clear();
    _aiImageUrl = null;
    _aiGuideImageUrl = null;
    _aiPromptUsed = null;
    _aiElementRegions = null;
    _aiBreakdownItems = [];
    _widthCtrl.clear();
    _heightCtrl.clear();
    _frameSection = '';
    _doorThickness = '';
    _leafType = '';
    _woodSpecies = '';
    _polishShade = '';
    _carvingCtrl.clear();
    _hardwareCtrl.clear();
    _qtyCtrl.clear();
    _notesCtrl.clear();
    _jobCustomValues.clear();
    _customFieldCtrls.removeWhere((k, c) {
      if (k.startsWith('job::')) {
        c.dispose();
        return true;
      }
      return false;
    });
    _clearOtherModeForPrefix('job::');
    _applyCustomFieldDefaults();
  }

  OrderJobDraft _buildCurrentJobDraft() {
    return OrderJobDraft(
      woodworkCategory: _formWoodworkCategory,
      widthInches: _widthCtrl.text.trim(),
      heightInches: _heightCtrl.text.trim(),
      frameSection: _frameSection,
      doorThickness: _doorThickness,
      leafType: _leafType,
      woodSpecies: _woodSpecies,
      polishShade: _polishShade,
      carvingPattern: _carvingCtrl.text.trim(),
      hardware: _hardwareCtrl.text.trim(),
      quantity: int.tryParse(_qtyCtrl.text.trim()) ?? 1,
      customNotes: _notesCtrl.text.trim(),
      referenceElements: Map<int, String>.from(_selectedElements),
      aiOutputImageUrl: _aiImageUrl,
      aiGuideImageUrl: _aiGuideImageUrl,
      aiPromptUsed: _aiPromptUsed,
      elementRegions: _aiElementRegions,
      elementBreakdown: List<PictorialElementItem>.from(_aiBreakdownItems),
      outputAspect: _aiOutputAspect,
      customFieldValues: Map<String, String>.from(_jobCustomValues),
    );
  }

  void _loadDraftIntoEditor(OrderJobDraft draft) {
    _category = _categories.contains(draft.woodworkCategory)
        ? draft.woodworkCategory
        : (_categories.isNotEmpty ? _categories.first : draft.woodworkCategory);
    _formWoodworkCategory = draft.woodworkCategory;
    _widthCtrl.text = draft.widthInches;
    _heightCtrl.text = draft.heightInches;
    _frameSection = draft.frameSection;
    _doorThickness = draft.doorThickness;
    _leafType = draft.leafType;
    _woodSpecies = draft.woodSpecies;
    _polishShade = draft.polishShade;
    _carvingCtrl.text = draft.carvingPattern;
    _hardwareCtrl.text = draft.hardware;
    _qtyCtrl.text = draft.quantity > 0 ? '${draft.quantity}' : '';
    _notesCtrl.text = draft.customNotes;
    _selectedElements
      ..clear()
      ..addAll(draft.referenceElements);
    _aiImageUrl = draft.aiOutputImageUrl;
    _aiGuideImageUrl = draft.aiGuideImageUrl;
    _aiPromptUsed = draft.aiPromptUsed;
    _aiElementRegions = draft.elementRegions;
    _aiBreakdownItems = List<PictorialElementItem>.from(draft.elementBreakdown);
    _aiOutputAspect = draft.outputAspect;
    _jobCustomValues
      ..clear()
      ..addAll(draft.customFieldValues);
    for (final e in draft.customFieldValues.entries) {
      _customCtrlFor('job', e.key).text = e.value;
    }
    _clearOtherModeForPrefix('job::');
    _activeFormPristineAfterAdd = false;
  }

  void _addOrSaveJobDraft() {
    final err = _validateRequiredFieldsForSection('job');
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    final draft = _buildCurrentJobDraft();
    setState(() {
      OrderFormHelpers.absorbDraftIntoMasters(
        draft,
        selectMasters: _selectMasters,
        categories: _categories,
        orderFormFields: _orderFormFields,
      );
      if (_editingJobIndex != null && _editingJobIndex! >= 0 && _editingJobIndex! < _savedJobs.length) {
        _savedJobs[_editingJobIndex!] = draft;
        _editingJobIndex = null;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Updated Job (${draft.woodworkCategory} × ${draft.quantity})')),
        );
      } else {
        _savedJobs.add(draft);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Job ${_savedJobs.length} added (${draft.woodworkCategory} × ${draft.quantity}). Add another or submit below!')),
        );
      }
      _applyCategoryDefaultsOnly(_category);
      _activeFormPristineAfterAdd = true;
    });
  }

  void _editSavedJob(int index) {
    setState(() {
      _editingJobIndex = index;
      _loadDraftIntoEditor(_savedJobs[index]);
    });
  }

  void _duplicateSavedJob(int index) {
    final src = _savedJobs[index];
    setState(() {
      _savedJobs.add(
        OrderJobDraft(
          woodworkCategory: src.woodworkCategory,
          widthInches: src.widthInches,
          heightInches: src.heightInches,
          frameSection: src.frameSection,
          doorThickness: src.doorThickness,
          leafType: src.leafType,
          woodSpecies: src.woodSpecies,
          polishShade: src.polishShade,
          carvingPattern: src.carvingPattern,
          hardware: src.hardware,
          quantity: src.quantity,
          customNotes: src.customNotes,
          referenceElements: Map<int, String>.from(src.referenceElements),
          aiOutputImageUrl: src.aiOutputImageUrl,
          aiGuideImageUrl: src.aiGuideImageUrl,
          aiPromptUsed: src.aiPromptUsed,
          elementRegions: src.elementRegions,
          elementBreakdown: List<PictorialElementItem>.from(src.elementBreakdown),
          outputAspect: src.outputAspect,
          customFieldValues: Map<String, String>.from(src.customFieldValues),
        ),
      );
    });
  }

  void _removeSavedJob(int index) {
    setState(() {
      if (_editingJobIndex == index) {
        _editingJobIndex = null;
      } else if (_editingJobIndex != null && _editingJobIndex! > index) {
        _editingJobIndex = _editingJobIndex! - 1;
      }
      _savedJobs.removeAt(index);
      if (_savedJobs.isEmpty) {
        _activeFormPristineAfterAdd = false;
      }
    });
  }

  List<OrderJobDraft> _collectAllJobsForSubmission() {
    final list = List<OrderJobDraft>.from(_savedJobs);
    if (_editingJobIndex != null && _editingJobIndex! >= 0 && _editingJobIndex! < list.length) {
      list[_editingJobIndex!] = _buildCurrentJobDraft();
      return list;
    }
    if (list.isEmpty || !_activeFormPristineAfterAdd) {
      list.add(_buildCurrentJobDraft());
    }
    return list;
  }

  String? _validateRequiredFieldsForSection(String section) {
    if (section == 'order' && _branchOtherMode) {
      final newBranch = _otherBranchNameCtrl.text.trim();
      if (!OrderFormHelpers.isValidCustomOption(newBranch)) {
        final bLabel = OrderFormHelpers.fieldLabel(_orderFormFields, 'branch_id', 'Branch');
        return 'Please enter a valid new $bLabel name';
      }
    }

    for (final f in _orderFormFields) {
      if (f['enabled'] == false) continue;
      if ((f['section'] ?? 'job').toString() != section) continue;
      final key = (f['field_key'] ?? '').toString();
      final label = (f['label'] ?? key).toString();
      final otherKey = '$section::$key';
      if (_otherModeFields.contains(otherKey)) {
        final typed = (_otherTextCtrls[otherKey]?.text ?? '').trim();
        if (!OrderFormHelpers.isValidCustomOption(typed)) {
          return 'Please enter a valid value for $label (Other)';
        }
      }
      if (f['required'] != true) continue;
      String val = '';
      switch (key) {
        case 'woodwork_category':
          val = _formWoodworkCategory;
          break;
        case 'width_inches':
          val = (double.tryParse(_widthCtrl.text.trim()) ?? 0) > 0 ? _widthCtrl.text.trim() : '';
          break;
        case 'height_inches':
          val = (double.tryParse(_heightCtrl.text.trim()) ?? 0) > 0 ? _heightCtrl.text.trim() : '';
          break;
        case 'quantity':
          val = (int.tryParse(_qtyCtrl.text.trim()) ?? 0) > 0 ? _qtyCtrl.text.trim() : '';
          break;
        case 'frame_section':
          val = _frameSection;
          break;
        case 'door_thickness':
          val = _doorThickness;
          break;
        case 'leaf_type':
          val = _leafType;
          break;
        case 'wood_species':
          val = _woodSpecies;
          break;
        case 'polish_shade':
          val = _polishShade;
          break;
        case 'carving_pattern':
          val = _carvingCtrl.text.trim();
          break;
        case 'hardware':
          val = _hardwareCtrl.text.trim();
          break;
        case 'custom_notes':
          val = _notesCtrl.text.trim();
          break;
        case 'branch_id':
          val = _branchOtherMode
              ? _otherBranchNameCtrl.text.trim()
              : (_selectedBranchId != null
                  ? '$_selectedBranchId'
                  : (_branches.isNotEmpty ? '${_branches.first['id']}' : ''));
          break;
        case 'production_place':
          val = _productionPlaceCtrl.text.trim();
          break;
        case 'priority':
          val = _priority;
          break;
        default:
          val = section == 'order' ? (_orderCustomValues[key] ?? '') : (_jobCustomValues[key] ?? '');
          break;
      }
      if (val.trim().isEmpty) {
        return 'Please fill required field: $label';
      }
    }
    return null;
  }

  Future<void> _openBulkJobsTable() async {
    final existing = _savedJobs.isNotEmpty ? List<OrderJobDraft>.from(_savedJobs) : const <OrderJobDraft>[];
    final result = await showBulkJobsTableSheet(
      context,
      categories: _categories,
      selectMasters: _selectMasters,
      orderFormFields: _orderFormFields,
      existingDrafts: existing,
      initialWoodSpecies: _woodSpecies,
      initialFrameSection: _frameSection,
      initialPolishShade: _polishShade,
      initialDoorThickness: _doorThickness,
      initialGrillModel: _orderCustomValues['grill_model'] ?? '',
    );
    if (result == null || !mounted) return;

    final totalNos = result.drafts.fold<int>(0, (sum, d) => sum + d.quantity);
    setState(() {
      for (final d in result.drafts) {
        OrderFormHelpers.absorbDraftIntoMasters(
          d,
          selectMasters: _selectMasters,
          categories: _categories,
          orderFormFields: _orderFormFields,
        );
      }
      _savedJobs
        ..clear()
        ..addAll(result.drafts);
      _editingJobIndex = null;
      _activeFormPristineAfterAdd = true;
      if (result.drafts.isNotEmpty) {
        _woodSpecies = result.drafts.first.woodSpecies;
        _frameSection = result.drafts.first.frameSection;
        _polishShade = result.drafts.first.polishShade;
        _doorThickness = result.drafts.first.doorThickness;
      }
      if (result.grillModel.isNotEmpty) {
        _orderCustomValues['grill_model'] = result.grillModel;
        _customCtrlFor('order', 'grill_model').text = result.grillModel;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.success,
        content: Text(
          'Loaded ${result.drafts.length} job(s) ($totalNos nos) into this single order. Scroll down to Submit!',
        ),
      ),
    );
  }

  Future<void> _openCustomerPicker() async {
    String query = '';
    final selected = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final q = query.trim().toLowerCase();
          final filtered = _customers.where((c) {
            if (q.isEmpty) return true;
            final name = (c['name'] ?? '').toString().toLowerCase();
            final mob = (c['mobile'] ?? '').toString().toLowerCase();
            final addr = (c['delivery_address'] ?? '').toString().toLowerCase();
            return name.contains(q) || mob.contains(q) || addr.contains(q);
          }).toList();

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            minChildSize: 0.45,
            maxChildSize: 0.92,
            builder: (_, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Existing Customer',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.woodDark),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        autofocus: true,
                        decoration: const InputDecoration(
                          hintText: 'Search by customer name, mobile or address...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                        onChanged: (v) => setModalState(() => query = v),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(child: Text('No matching customers found.', style: TextStyle(color: Colors.black54)))
                      : ListView.separated(
                          controller: scrollCtrl,
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, idx) {
                            final c = filtered[idx];
                            final id = int.tryParse('${c['id']}');
                            final isSelected = id != null && id == _selectedCustomerId;
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isSelected ? AppTheme.woodPrimary : const Color(0xFFF3EAE0),
                                child: Text(
                                  ((c['name'] ?? 'C').toString().trim().isNotEmpty
                                          ? (c['name'] ?? 'C').toString().trim()[0]
                                          : 'C')
                                      .toUpperCase(),
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : AppTheme.woodPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              title: Text('${c['name'] ?? 'Customer'}',
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                '${c['mobile'] ?? ''}${(c['delivery_address'] ?? '').toString().isNotEmpty ? ' • ${c['delivery_address']}' : ''}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: isSelected
                                  ? const Icon(Icons.check_circle_rounded, color: AppTheme.success)
                                  : null,
                              onTap: () => Navigator.pop(ctx, c),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (selected != null && mounted) {
      setState(() {
        _useExistingCustomer = true;
        _selectedCustomerId = int.tryParse('${selected['id']}');
        _custNameCtrl.text = (selected['name'] ?? '').toString();
        _custMobileCtrl.text = (selected['mobile'] ?? '').toString();
        _custAddressCtrl.text = (selected['delivery_address'] ?? '').toString();
      });
    }
  }

  Future<void> _saveQuickCustomer() async {
    final name = _custNameCtrl.text.trim();
    final mob = _custMobileCtrl.text.trim();
    if (name.isEmpty || mob.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter Customer Name and valid 10-digit Mobile Number')),
      );
      return;
    }
    setState(() => _savingCustomer = true);
    try {
      final res = await ApiService.instance.post('/customers', {
        'name': name,
        'mobile': mob,
        'delivery_address': _custAddressCtrl.text.trim(),
      });
      final cust = Map<String, dynamic>.from(res['customer'] as Map);
      final cid = int.tryParse('${cust['id']}');
      if (!mounted) return;
      setState(() {
        if (cid != null) {
          _customers.removeWhere((c) => int.tryParse('${c['id']}') == cid);
        }
        _customers.insert(0, cust);
        _selectedCustomerId = cid;
        _useExistingCustomer = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.success,
          content: Text(res['existed'] == true
              ? 'Customer matched existing record (${cust['name']})!'
              : 'New Customer saved (${cust['name']})!'),
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _savingCustomer = false);
    }
  }

  void _toggleDesign(int id) {
    setState(() {
      if (_selectedElements.containsKey(id)) {
        _selectedElements.remove(id);
      } else {
        // Automatically assign the first unused combine element
        final used = _selectedElements.values.toSet();
        final defaultEl = AppConstants.combineElements.firstWhere(
          (el) => !used.contains(el),
          orElse: () => AppConstants.combineElements[_selectedElements.length % AppConstants.combineElements.length],
        );
        _selectedElements[id] = defaultEl;
      }
    });
  }

  /// Assigns [newElement] cleanly to [designId] as the LATEST selection:
  /// removes any earlier design holding the exact same element so designs
  /// never stack or conflict on top of each other.
  void _assignElement(int designId, String newElement) {
    setState(() {
      final duplicateIds = _selectedElements.entries
          .where((e) => e.key != designId && e.value == newElement)
          .map((e) => e.key)
          .toList();
      for (final oldId in duplicateIds) {
        _selectedElements.remove(oldId);
      }
      // Move updated design to the end so backend strictly treats it as the latest choice
      _selectedElements.remove(designId);
      _selectedElements[designId] = newElement;
    });
  }

  void _clearAllSelections() {
    setState(() {
      _selectedElements.clear();
      _aiImageUrl = null;
      _aiGuideImageUrl = null;
      _aiPromptUsed = null;
      _aiElementRegions = null;
      _aiBreakdownItems = [];
    });
  }

  Map<String, Rect>? _parseElementRegions(dynamic raw) {
    if (raw is! Map) return null;
    final out = <String, Rect>{};
    raw.forEach((key, val) {
      if (val is Map) {
        final x = (val['x'] as num?)?.toDouble();
        final y = (val['y'] as num?)?.toDouble();
        final w = (val['w'] as num?)?.toDouble();
        final h = (val['h'] as num?)?.toDouble();
        if (x != null && y != null && w != null && h != null) {
          out[key.toString()] = Rect.fromLTWH(x, y, w, h);
        }
      }
    });
    return out.isEmpty ? null : out;
  }

  List<PictorialElementItem> _buildBreakdownItems(dynamic serverBreakdown) {
    // Index server breakdown entries by key for metadata lookup, but strictly render
    // ONLY the elements explicitly selected by the user (1..5 images -> 1..5 sections).
    final serverByKey = <String, Map<String, dynamic>>{};
    if (serverBreakdown is List) {
      for (final raw in serverBreakdown) {
        if (raw is Map) {
          final m = Map<String, dynamic>.from(raw);
          final k = (m['key'] ?? '').toString();
          if (k.isNotEmpty) serverByKey[k] = m;
        }
      }
    }

    if (_selectedElements.isNotEmpty) {
      final selectedByKey = <String, PictorialElementItem>{};
      for (final e in _selectedElements.entries) {
        final did = e.key;
        final meta = CombineElementMeta.forLabel(e.value);
        final design = _catalog.cast<Map?>().firstWhere(
              (c) => c != null && int.tryParse('${c['id']}') == did,
              orElse: () => null,
            );
        final srv = serverByKey[meta.key];
        final srvMatchesDesign = srv != null && int.tryParse('${srv['design_id']}') == did;

        final defaultDesc = meta.key == 'border'
            ? '$_polishShade wood tone, shine & inner border molding'
            : meta.defaultDescription;

        final rawTitle = design?['title']?.toString() ??
            (srvMatchesDesign ? srv['design_title']?.toString() : null) ??
            'Design #$did';
        final rawImg = design?['image_url']?.toString() ??
            (srvMatchesDesign ? srv['design_image_url']?.toString() : null) ??
            '';
        final desc = srvMatchesDesign
            ? (srv['description']?.toString() ?? defaultDesc)
            : defaultDesc;

        selectedByKey[meta.key] = PictorialElementItem(
          meta: meta,
          designId: did,
          designTitle: rawTitle,
          designImageUrl: ApiService.instance.mediaUrl(rawImg),
          isExplicit: true,
          description: desc,
        );
      }

      final result = selectedByKey.values.toList()
        ..sort((a, b) => a.meta.number.compareTo(b.meta.number));
      return result;
    }

    if (serverBreakdown is List && serverBreakdown.isNotEmpty) {
      final explicitOnly = serverBreakdown
          .whereType<Map>()
          .where((m) => m['is_explicit'] == true)
          .toList();
      final source = explicitOnly.isNotEmpty ? explicitOnly : serverBreakdown.whereType<Map>().toList();
      return source.map((raw) {
        final m = Map<String, dynamic>.from(raw);
        final key = (m['key'] ?? 'frame').toString();
        final meta = CombineElementMeta.forKey(key);
        return PictorialElementItem(
          meta: meta,
          designId: int.tryParse('${m['design_id']}') ?? 0,
          designTitle: (m['design_title'] ?? 'Catalog Design').toString(),
          designImageUrl: ApiService.instance.mediaUrl(m['design_image_url']?.toString()),
          isExplicit: true,
          description: (m['description'] ?? meta.defaultDescription).toString(),
        );
      }).toList()
        ..sort((a, b) => a.meta.number.compareTo(b.meta.number));
    }

    return [];
  }

  Future<void> _generateAiDesign() async {
    if (_selectedElements.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least 1 reference catalog design first.')),
      );
      return;
    }

    setState(() => _generating = true);
    try {
      final refElements = _selectedElements.entries
          .map((e) => {'design_id': e.key, 'element': e.value})
          .toList();

      final res = await ApiService.instance.post('/catalog/ai-combine', {
        'reference_design_ids': _selectedElements.keys.toList(),
        'reference_elements': refElements,
        'woodwork_category': _formWoodworkCategory.isNotEmpty ? _formWoodworkCategory : _category,
        'width_inches': double.tryParse(_widthCtrl.text) ?? 36,
        'height_inches': double.tryParse(_heightCtrl.text) ?? 84,
        'frame_section': OrderFormHelpers.isFieldEnabled(_orderFormFields, 'frame_section')
            ? (_frameSection.isNotEmpty ? _frameSection : '5 x 3 inch')
            : '',
        'door_thickness': OrderFormHelpers.isFieldEnabled(_orderFormFields, 'door_thickness')
            ? (_doorThickness.isNotEmpty ? _doorThickness : '1.75 inch (45mm)')
            : '',
        'leaf_type': OrderFormHelpers.isFieldEnabled(_orderFormFields, 'leaf_type')
            ? (_leafType.isNotEmpty ? _leafType : 'Single Leaf')
            : '',
        'wood_species': OrderFormHelpers.isFieldEnabled(_orderFormFields, 'wood_species')
            ? (_woodSpecies.isNotEmpty ? _woodSpecies : 'Burma Teak')
            : '',
        'carving_pattern': OrderFormHelpers.isFieldEnabled(_orderFormFields, 'carving_pattern')
            ? _carvingCtrl.text.trim()
            : '',
        'polish_shade': OrderFormHelpers.isFieldEnabled(_orderFormFields, 'polish_shade')
            ? (_polishShade.isNotEmpty ? _polishShade : 'Natural Teak Matte')
            : '',
        'hardware': OrderFormHelpers.isFieldEnabled(_orderFormFields, 'hardware')
            ? _hardwareCtrl.text.trim()
            : '',
        'quantity': int.tryParse(_qtyCtrl.text) ?? 1,
        'custom_notes': OrderFormHelpers.isFieldEnabled(_orderFormFields, 'custom_notes')
            ? _notesCtrl.text.trim()
            : '',
      });

      setState(() {
        _aiImageUrl = res['ai_output_image_url']?.toString();
        _aiGuideImageUrl = res['ai_guide_image_url']?.toString();
        _aiPromptUsed = res['prompt_used']?.toString();
        _aiElementRegions = _parseElementRegions(res['element_regions']);
        _aiBreakdownItems = _buildBreakdownItems(res['element_breakdown']);
        _aiOutputAspect = (res['output_aspect'] as num?)?.toDouble() ?? 0.75;
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  String _selectedProductionMemberName() {
    if (_selectedProductionUserId == null) return 'Production Team Workshop';
    final matched = _productionMembers.firstWhere(
      (m) => int.tryParse('${m['id']}') == _selectedProductionUserId,
      orElse: () => <String, dynamic>{},
    );
    return (matched['name'] ?? 'Production Team').toString();
  }

  Map<String, dynamic>? _selectedBranch() {
    if (_branches.isEmpty) return null;
    return _branches.firstWhere(
      (b) => int.tryParse('${b['id']}') == _selectedBranchId,
      orElse: () => _branches.first,
    );
  }

  Future<void> _submitOrderFlow() async {
    final jobErr = (_savedJobs.isEmpty || !_activeFormPristineAfterAdd)
        ? _validateRequiredFieldsForSection('job')
        : null;
    if (jobErr != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(jobErr)));
      return;
    }

    final orderErr = _validateRequiredFieldsForSection('order');
    if (orderErr != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(orderErr)));
      return;
    }

    final custName = _custNameCtrl.text.trim();
    final custMobile = _custMobileCtrl.text.trim();
    if (custName.isEmpty || custMobile.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter Customer Name and valid 10-digit Mobile Number')),
      );
      return;
    }

    if (_productionMembers.isNotEmpty && _selectedProductionUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a Production Team member to send this order to')),
      );
      return;
    }

    final allJobs = _collectAllJobsForSubmission();
    final place = _productionPlaceCtrl.text.trim();
    final memberName = _selectedProductionMemberName();
    final branch = _selectedBranch();
    final branchLabel = _branchOtherMode
        ? '${_otherBranchNameCtrl.text.trim()} (${_computedAutoBranchPrefix()}-${DateTime.now().year}-XXXX • New)'
        : (branch != null
            ? '${branch['name']} (${branch['order_prefix']}-${DateTime.now().year}-XXXX)'
            : 'Main Branch');

    // Step A: Review & click Done to save
    final confirmedDone = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.fact_check_rounded, color: AppTheme.woodPrimary),
            SizedBox(width: 8),
            Expanded(child: Text('Confirm Order Submission', style: TextStyle(fontSize: 16.5))),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Branch: $branchLabel', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
              const SizedBox(height: 4),
              Text('Customer: $custName ($custMobile)', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('Jobs Included (${allJobs.length}):',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.woodDark)),
              const SizedBox(height: 4),
              ...allJobs.asMap().entries.map((entry) {
                final i = entry.key + 1;
                final j = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    '$i. ${j.woodworkCategory} • ${j.woodSpecies} (${j.widthInches}" × ${j.heightInches}") × Qty ${j.quantity}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                );
              }),
              const SizedBox(height: 6),
              Text('Send To (Production): $memberName',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.woodPrimary)),
              const SizedBox(height: 4),
              Text('Production Place: ${place.isNotEmpty ? place : 'Optional — Not specified'}'),
              const SizedBox(height: 4),
              Text('Delivery Date: ${DateFormat('yyyy-MM-dd').format(_deliveryDate)} • $_priority'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Back')),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.check_circle_rounded, size: 18),
            label: const Text('Done'),
          ),
        ],
      ),
    );

    if (confirmedDone == true) {
      await _saveAndNotifyOrder(allJobs);
    }
  }

  Future<void> _saveAndNotifyOrder(List<OrderJobDraft> allJobs) async {
    setState(() => _savingOrder = true);
    try {
      final primary = allJobs.first;
      final place = OrderFormHelpers.isFieldEnabled(_orderFormFields, 'production_place')
          ? _productionPlaceCtrl.text.trim()
          : '';
      final jobPayloads = allJobs.map((j) => j.toPayload(_orderFormFields)).toList();
      final primaryPayload = jobPayloads.first;
      final orderCustomFields = OrderFormHelpers.buildCustomFieldsPayload(
        _orderFormFields,
        _orderCustomValues,
        section: 'order',
      );
      final priorityValue = OrderFormHelpers.isFieldEnabled(_orderFormFields, 'priority')
          ? _priority
          : 'Normal';

      final selectedBranch = _selectedBranch();
      final isNewBranch = _branchOtherMode && _otherBranchNameCtrl.text.trim().isNotEmpty;
      final res = await ApiService.instance.post('/orders', {
        if (!isNewBranch && _selectedBranchId != null) 'branch_id': _selectedBranchId,
        if (isNewBranch) ...{
          'branch_name': _otherBranchNameCtrl.text.trim(),
          if (_otherBranchPrefixCtrl.text.trim().isNotEmpty)
            'branch_order_prefix': _otherBranchPrefixCtrl.text.trim().toUpperCase(),
          'create_branch_if_missing': true,
        } else if ((selectedBranch?['name'] ?? '').toString().trim().isNotEmpty)
          'branch_name': selectedBranch!['name'].toString().trim(),
        if (_selectedCustomerId != null) 'customer_id': _selectedCustomerId,
        'customer_name': _custNameCtrl.text.trim(),
        'customer_mobile': _custMobileCtrl.text.trim(),
        'delivery_address': _custAddressCtrl.text.trim(),
        'woodwork_category': primaryPayload['woodwork_category'],
        'width_inches': primaryPayload['width_inches'],
        'height_inches': primaryPayload['height_inches'],
        'frame_section': primaryPayload['frame_section'],
        'door_thickness': primaryPayload['door_thickness'],
        'leaf_type': primaryPayload['leaf_type'],
        'wood_species': primaryPayload['wood_species'],
        'carving_pattern': primaryPayload['carving_pattern'],
        'polish_shade': primaryPayload['polish_shade'],
        'hardware': primaryPayload['hardware'],
        'quantity': primaryPayload['quantity'],
        'custom_notes': primaryPayload['custom_notes'],
        'workshop_notes': primaryPayload['workshop_notes'],
        'reference_design_ids': primary.referenceElements.keys.toList(),
        'reference_elements': primary.referenceElements.entries
            .map((e) => {'design_id': e.key, 'element': e.value})
            .toList(),
        'ai_output_image_url': primary.aiOutputImageUrl ?? '',
        'assigned_production_user_id': _selectedProductionUserId,
        'production_place': place,
        'expected_delivery_date': DateFormat('yyyy-MM-dd').format(_deliveryDate),
        'priority': priorityValue,
        'is_dispatched': true,
        'custom_fields': orderCustomFields,
        'jobs': jobPayloads,
      });

      final createdOrder = Map<String, dynamic>.from(res['order'] as Map);
      final rawServerJobs = (createdOrder['jobs'] as List?) ?? [];
      final enrichedJobs = <Map<String, dynamic>>[];
      for (int i = 0; i < allJobs.length; i++) {
        final draft = allJobs[i];
        final baseMap = i < rawServerJobs.length && rawServerJobs[i] is Map
            ? Map<String, dynamic>.from(rawServerJobs[i] as Map)
            : Map<String, dynamic>.from(jobPayloads[i]);
        baseMap['job_index'] ??= i + 1;
        final draftBreakdown = draft.elementBreakdown.isNotEmpty
            ? draft.elementBreakdown
            : (i == 0 ? _buildBreakdownItems(null) : const <PictorialElementItem>[]);
        if ((baseMap['element_breakdown'] as List?)?.isNotEmpty != true && draftBreakdown.isNotEmpty) {
          baseMap['element_breakdown'] = draftBreakdown
              .map((it) => {
                    'number': it.meta.number,
                    'key': it.meta.key,
                    'label': it.meta.label,
                    'design_id': it.designId,
                    'design_title': it.designTitle,
                    'design_image_url': it.designImageUrl,
                    'is_explicit': it.isExplicit,
                    'description': it.description,
                  })
              .toList();
        }
        if (baseMap['element_regions'] == null && draft.elementRegions != null && draft.elementRegions!.isNotEmpty) {
          baseMap['element_regions'] = draft.elementRegions!.map(
            (k, r) => MapEntry(k, {'x': r.left, 'y': r.top, 'w': r.width, 'h': r.height}),
          );
        }
        baseMap['output_aspect'] ??= draft.outputAspect;
        if ((baseMap['ai_output_image_url'] ?? '').toString().isEmpty &&
            draft.aiOutputImageUrl != null &&
            draft.aiOutputImageUrl!.isNotEmpty) {
          baseMap['ai_output_image_url'] = draft.aiOutputImageUrl;
        }
        if ((baseMap['ai_guide_image_url'] ?? '').toString().isEmpty &&
            draft.aiGuideImageUrl != null &&
            draft.aiGuideImageUrl!.isNotEmpty) {
          baseMap['ai_guide_image_url'] = draft.aiGuideImageUrl;
        }
        enrichedJobs.add(baseMap);
      }
      if (enrichedJobs.isNotEmpty) {
        createdOrder['jobs'] = enrichedJobs;
        createdOrder['job_count'] = enrichedJobs.length;
      }

      final breakdownItems = primary.elementBreakdown.isNotEmpty ? primary.elementBreakdown : _buildBreakdownItems(null);
      if ((createdOrder['element_breakdown'] as List?)?.isNotEmpty != true && breakdownItems.isNotEmpty) {
        createdOrder['element_breakdown'] = breakdownItems
            .map((it) => {
                  'number': it.meta.number,
                  'key': it.meta.key,
                  'label': it.meta.label,
                  'design_id': it.designId,
                  'design_title': it.designTitle,
                  'design_image_url': it.designImageUrl,
                  'is_explicit': it.isExplicit,
                  'description': it.description,
                })
            .toList();
      }
      if (createdOrder['element_regions'] == null && primary.elementRegions != null && primary.elementRegions!.isNotEmpty) {
        createdOrder['element_regions'] = primary.elementRegions!.map(
          (k, r) => MapEntry(k, {'x': r.left, 'y': r.top, 'w': r.width, 'h': r.height}),
        );
      }
      createdOrder['output_aspect'] ??= primary.outputAspect;
      if ((createdOrder['ai_guide_image_url'] ?? '').toString().isEmpty &&
          primary.aiGuideImageUrl != null &&
          primary.aiGuideImageUrl!.isNotEmpty) {
        createdOrder['ai_guide_image_url'] = primary.aiGuideImageUrl;
      }
      if (!mounted) return;

      final assignedLabel = (createdOrder['assigned_production_user_name'] ?? _selectedProductionMemberName()).toString();
      final savedPlace = (createdOrder['production_place'] ?? place).toString().trim();
      final addedMasterCount = (res['added_master_values'] is List) ? (res['added_master_values'] as List).length : 0;

      // Sync any updated master_settings returned by the server immediately so the next Order Form sees new options right away
      Map<String, dynamic>? updatedSettings;
      if (res['master_settings'] is Map) {
        updatedSettings = Map<String, dynamic>.from(res['master_settings'] as Map);
        await ApiService.instance.cacheMasterSettings(updatedSettings);
      }
      if (!mounted) return;

      setState(() {
        for (final j in allJobs) {
          OrderFormHelpers.absorbDraftIntoMasters(
            j,
            selectMasters: _selectMasters,
            categories: _categories,
            orderFormFields: _orderFormFields,
          );
        }
        OrderFormHelpers.mergeCustomValueIntoMasters(
          fieldKey: 'priority',
          value: priorityValue,
          selectMasters: _selectMasters,
          categories: _categories,
          orderFormFields: _orderFormFields,
        );
        if (place.isNotEmpty) {
          OrderFormHelpers.mergeCustomValueIntoMasters(
            fieldKey: 'production_place',
            value: place,
            selectMasters: _selectMasters,
            categories: _categories,
            orderFormFields: _orderFormFields,
          );
        }
        _orderCustomValues.forEach((k, v) {
          OrderFormHelpers.mergeCustomValueIntoMasters(
            fieldKey: k,
            value: v,
            selectMasters: _selectMasters,
            categories: _categories,
            orderFormFields: _orderFormFields,
          );
        });

        if (updatedSettings != null) {
          final srvBranches = ((updatedSettings['branches'] as List?) ?? [])
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m))
              .where((b) => b['is_active'] == null || b['is_active'] == 1 || b['is_active'] == true || '${b['is_active']}' == '1')
              .toList();
          if (srvBranches.isNotEmpty) {
            _branches = srvBranches;
            final createdBranchId = int.tryParse('${createdOrder['branch_id']}');
            if (createdBranchId != null && _branches.any((b) => int.tryParse('${b['id']}') == createdBranchId)) {
              _selectedBranchId = createdBranchId;
            }
          }
          final srvCats = ((updatedSettings['categories'] as List?) ?? [])
              .map((c) => c.toString().trim())
              .where((c) => c.isNotEmpty)
              .toList();
          if (srvCats.isNotEmpty) {
            _categories = srvCats;
          }
          _selectMasters = OrderFormHelpers.parseSelectMasters(updatedSettings['select_masters']);
          _orderFormFields = OrderFormHelpers.parseOrderFormFields(updatedSettings['order_form_fields']);
        }

        _lastSavedOrder = createdOrder;
        _savedJobs.clear();
        _editingJobIndex = null;
        _activeFormPristineAfterAdd = false;
        _selectedCustomerId = null;
        _useExistingCustomer = false;
        _branchOtherMode = false;
        _otherBranchNameCtrl.clear();
        _otherBranchPrefixCtrl.clear();
        _clearOtherModeForPrefix('order::');
        _custNameCtrl.clear();
        _custMobileCtrl.clear();
        _custAddressCtrl.clear();
        _productionPlaceCtrl.clear();
        _priority = '';
        _orderCustomValues.clear();
        _customFieldCtrls.removeWhere((k, c) {
          if (k.startsWith('order::')) {
            c.dispose();
            return true;
          }
          return false;
        });
        _applyCategoryDefaultsOnly(_category);
      });

      // Refresh customer list & master settings in case a new customer / option / branch was created
      _loadCatalog();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.success,
          content: Text(
            'Order ${createdOrder['job_id']} saved (${allJobs.length} job${allJobs.length > 1 ? 's' : ''}) & sent to $assignedLabel!'
            '${addedMasterCount > 0 ? ' ($addedMasterCount new option${addedMasterCount > 1 ? 's' : ''} added to Master)' : ''}',
          ),
        ),
      );

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppTheme.success),
              const SizedBox(width: 8),
              Expanded(child: Text('Order ${createdOrder['job_id']} Saved!')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Order (${allJobs.length} job${allJobs.length > 1 ? 's' : ''}) saved and dispatched to the Production Team.',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if ((createdOrder['branch_name'] ?? '').toString().isNotEmpty)
                Text('Branch: ${createdOrder['branch_name']}'),
              Text('Assigned Production Member: $assignedLabel'),
              if (savedPlace.isNotEmpty) Text('Production Place: $savedPlace'),
              const SizedBox(height: 8),
              Text('Customer can track live progress in the Customer App using mobile: ${createdOrder['customer_mobile']}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => PdfService.printCustomerCopy(createdOrder, context: ctx),
              child: const Text('Customer Copy'),
            ),
            TextButton(
              onPressed: () => PdfService.printWorkshopJobSheet(createdOrder, context: ctx),
              child: const Text('Workshop Sheet'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _savingOrder = false);
    }
  }

  Widget _buildQuickBulkBannerCard() {
    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppTheme.info.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8.5),
              decoration: BoxDecoration(
                color: AppTheme.softBlueBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.table_rows_rounded, color: AppTheme.info, size: 20),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fast Multi-Job Order Entry',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                  ),
                  Text(
                    'Enter multiple Door / Window sizes together as 1 Order',
                    style: TextStyle(fontSize: 11.3, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.info,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              ),
              onPressed: _openBulkJobsTable,
              icon: const Icon(Icons.table_rows_rounded, size: 16),
              label: Text(
                _savedJobs.isNotEmpty ? 'Bulk (${_savedJobs.length})' : 'Quick Bulk Table',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(String text, {required bool required}) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w700),
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildFieldGrid(List<Map<String, dynamic>> fields) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= 560;
        final fieldWidth = twoColumns ? (constraints.maxWidth - 12) / 2 : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 10,
          children: fields
              .map((field) => SizedBox(width: fieldWidth, child: _buildDynamicFieldWidget(field)))
              .toList(),
        );
      },
    );
  }

  Widget _buildSelectWithOther({
    required String otherKey,
    required String label,
    required bool required,
    required String currentValue,
    required List<String> options,
    required ValueChanged<String> onExistingSelected,
    required ValueChanged<String> onOtherTextChanged,
    IconData? prefixIcon,
    bool markJobEdited = true,
  }) {
    final isOther = _otherModeFields.contains(otherKey);
    final cleanOptions = <String>[];
    for (final raw in options) {
      final s = raw.trim();
      if (s.isEmpty ||
          s == OrderFormHelpers.otherOptionValue ||
          s.toLowerCase() == OrderFormHelpers.otherOptionLabel.toLowerCase()) {
        continue;
      }
      if (!cleanOptions.contains(s)) cleanOptions.add(s);
    }
    if (!isOther && currentValue.isNotEmpty && !cleanOptions.contains(currentValue)) {
      cleanOptions.add(currentValue);
    }
    final dropdownVal = isOther
        ? OrderFormHelpers.otherOptionValue
        : (currentValue.isNotEmpty ? currentValue : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('sel_${otherKey}_${dropdownVal ?? ''}_${cleanOptions.length}'),
          initialValue: dropdownVal,
          isExpanded: true,
          decoration: InputDecoration(
            label: _fieldLabel(label, required: required),
            prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
          ),
          hint: const Text('Select'),
          items: [
            ...cleanOptions.map(
              (opt) => DropdownMenuItem<String>(
                value: opt,
                child: Text(opt, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const DropdownMenuItem<String>(
              value: OrderFormHelpers.otherOptionValue,
              child: Row(
                children: [
                  Icon(Icons.add_circle_outline_rounded, size: 16, color: AppTheme.woodPrimary),
                  SizedBox(width: 6),
                  Text(
                    OrderFormHelpers.otherOptionLabel,
                    style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.woodPrimary),
                  ),
                ],
              ),
            ),
          ],
          onChanged: (v) {
            if (v == OrderFormHelpers.otherOptionValue) {
              setState(() {
                if (markJobEdited) _markActiveEdited();
                _otherModeFields.add(otherKey);
                _otherCtrlFor(otherKey).clear();
                onOtherTextChanged('');
              });
            } else {
              setState(() {
                if (markJobEdited) _markActiveEdited();
                _otherModeFields.remove(otherKey);
                _otherTextCtrls[otherKey]?.clear();
              });
              onExistingSelected(v ?? '');
            }
          },
        ),
        if (isOther) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _otherCtrlFor(otherKey),
            textCapitalization: TextCapitalization.words,
            onChanged: (txt) {
              setState(() {
                if (markJobEdited) _markActiveEdited();
                onOtherTextChanged(txt.trim());
              });
            },
            decoration: InputDecoration(
              label: _fieldLabel('Enter $label', required: required),
              hintText: 'Type new $label (adds to Master)',
              prefixIcon: const Icon(Icons.edit_note_rounded, size: 20, color: AppTheme.woodPrimary),
              isDense: true,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDynamicFieldWidget(Map<String, dynamic> field) {
    final key = (field['field_key'] ?? '').toString();
    final section = (field['section'] ?? 'job').toString();
    final rawLabel = (field['label'] ?? key).toString();
    final isRequired = field['required'] == true;
    final fieldType = (field['field_type'] ?? 'text').toString();
    final placeholder = (field['placeholder'] ?? '').toString();
    final options = OrderFormHelpers.resolveSelectOptions(field, _selectMasters, _categories);

    // Built-in fields bound to existing controllers/state with dynamic labels, options & "Other" support
    switch (key) {
      case 'woodwork_category':
        return _buildSelectWithOther(
          otherKey: 'job::woodwork_category',
          label: rawLabel,
          required: isRequired,
          currentValue: _formWoodworkCategory,
          options: options,
          onExistingSelected: (v) {
            if (v.isNotEmpty) _selectCategory(v);
          },
          onOtherTextChanged: (v) => _formWoodworkCategory = v,
        );
      case 'width_inches':
        return TextField(
          controller: _widthCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => _markActiveEdited(),
          decoration: InputDecoration(label: _fieldLabel(rawLabel, required: isRequired), hintText: placeholder.isNotEmpty ? placeholder : null),
        );
      case 'height_inches':
        return TextField(
          controller: _heightCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => _markActiveEdited(),
          decoration: InputDecoration(label: _fieldLabel(rawLabel, required: isRequired), hintText: placeholder.isNotEmpty ? placeholder : null),
        );
      case 'frame_section':
        return _buildSelectWithOther(
          otherKey: 'job::frame_section',
          label: rawLabel,
          required: isRequired,
          currentValue: _frameSection,
          options: options,
          onExistingSelected: (v) => setState(() => _frameSection = v),
          onOtherTextChanged: (v) => _frameSection = v,
        );
      case 'door_thickness':
        return _buildSelectWithOther(
          otherKey: 'job::door_thickness',
          label: rawLabel,
          required: isRequired,
          currentValue: _doorThickness,
          options: options,
          onExistingSelected: (v) => setState(() => _doorThickness = v),
          onOtherTextChanged: (v) => _doorThickness = v,
        );
      case 'leaf_type':
        return _buildSelectWithOther(
          otherKey: 'job::leaf_type',
          label: rawLabel,
          required: isRequired,
          currentValue: _leafType,
          options: options,
          onExistingSelected: (v) => setState(() => _leafType = v),
          onOtherTextChanged: (v) => _leafType = v,
        );
      case 'wood_species':
        return _buildSelectWithOther(
          otherKey: 'job::wood_species',
          label: rawLabel,
          required: isRequired,
          currentValue: _woodSpecies,
          options: options,
          onExistingSelected: (v) => setState(() => _woodSpecies = v),
          onOtherTextChanged: (v) => _woodSpecies = v,
        );
      case 'polish_shade':
        return _buildSelectWithOther(
          otherKey: 'job::polish_shade',
          label: rawLabel,
          required: isRequired,
          currentValue: _polishShade,
          options: options,
          onExistingSelected: (v) => setState(() => _polishShade = v),
          onOtherTextChanged: (v) => _polishShade = v,
        );
      case 'carving_pattern':
        return TextField(
          controller: _carvingCtrl,
          onChanged: (_) => _markActiveEdited(),
          decoration: InputDecoration(label: _fieldLabel(rawLabel, required: isRequired), hintText: placeholder.isNotEmpty ? placeholder : null),
        );
      case 'hardware':
        return TextField(
          controller: _hardwareCtrl,
          onChanged: (_) => _markActiveEdited(),
          decoration: InputDecoration(label: _fieldLabel(rawLabel, required: isRequired), hintText: placeholder.isNotEmpty ? placeholder : null),
        );
      case 'quantity':
        return TextField(
          controller: _qtyCtrl,
          keyboardType: TextInputType.number,
          onChanged: (_) => _markActiveEdited(),
          decoration: InputDecoration(label: _fieldLabel(rawLabel, required: isRequired), hintText: placeholder.isNotEmpty ? placeholder : null),
        );
      case 'custom_notes':
        return TextField(
          controller: _notesCtrl,
          maxLines: 2,
          onChanged: (_) => _markActiveEdited(),
          decoration: InputDecoration(label: _fieldLabel(rawLabel, required: isRequired), hintText: placeholder.isNotEmpty ? placeholder : null),
        );
      case 'production_place':
        final places = options.isNotEmpty ? options : (_selectMasters['production_places'] ?? const <String>[]);
        if (fieldType == 'select') {
          return _buildSelectWithOther(
            otherKey: 'order::production_place',
            label: rawLabel,
            required: isRequired,
            currentValue: _productionPlaceCtrl.text.trim(),
            options: places,
            prefixIcon: Icons.location_city_rounded,
            markJobEdited: false,
            onExistingSelected: (v) => setState(() => _productionPlaceCtrl.text = v),
            onOtherTextChanged: (v) => _productionPlaceCtrl.text = v,
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: TextField(
            controller: _productionPlaceCtrl,
            decoration: InputDecoration(
              label: _fieldLabel(rawLabel, required: isRequired),
              hintText: placeholder.isNotEmpty
                  ? placeholder
                  : (places.isNotEmpty ? 'e.g. ${places.take(2).join(' / ')}' : 'e.g. Workshop Bay 2'),
              prefixIcon: const Icon(Icons.location_city_rounded),
              suffixIcon: places.isNotEmpty
                  ? PopupMenuButton<String>(
                      tooltip: 'Pick from Master Places',
                      icon: const Icon(Icons.arrow_drop_down_circle_outlined),
                      onSelected: (v) => setState(() => _productionPlaceCtrl.text = v),
                      itemBuilder: (_) => places
                          .map((p) => PopupMenuItem<String>(value: p, child: Text(p)))
                          .toList(),
                    )
                  : null,
            ),
          ),
        );
      case 'priority':
        return _buildSelectWithOther(
          otherKey: 'order::priority',
          label: rawLabel,
          required: isRequired,
          currentValue: _priority,
          options: options,
          markJobEdited: false,
          onExistingSelected: (v) => setState(() => _priority = v),
          onOtherTextChanged: (v) => _priority = v,
        );
    }

    // Admin Custom Fields
    final valMap = section == 'order' ? _orderCustomValues : _jobCustomValues;
    final currentVal = valMap[key] ?? '';
    if (fieldType == 'select') {
      return _buildSelectWithOther(
        otherKey: '$section::$key',
        label: rawLabel,
        required: isRequired,
        currentValue: currentVal,
        options: options,
        markJobEdited: section == 'job',
        onExistingSelected: (v) => setState(() => valMap[key] = v),
        onOtherTextChanged: (v) => valMap[key] = v,
      );
    }
    if (fieldType == 'date') {
      final ctrl = _customCtrlFor(section, key);
      if (ctrl.text != currentVal) {
        ctrl.text = currentVal;
      }
      return TextField(
        controller: ctrl,
        readOnly: true,
        onTap: () async {
          final existing = DateTime.tryParse(currentVal);
          final picked = await showDatePicker(
            context: context,
            initialDate: existing ?? DateTime.now(),
            firstDate: DateTime(2020),
            lastDate: DateTime(2035),
          );
          if (picked != null && mounted) {
            final formatted = DateFormat('yyyy-MM-dd').format(picked);
            setState(() {
              if (section == 'job') _markActiveEdited();
              valMap[key] = formatted;
              ctrl.text = formatted;
            });
          }
        },
        decoration: InputDecoration(
          label: _fieldLabel(rawLabel, required: isRequired),
          hintText: placeholder.isNotEmpty ? placeholder : 'YYYY-MM-DD',
          suffixIcon: currentVal.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear date',
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    setState(() {
                      if (section == 'job') _markActiveEdited();
                      valMap[key] = '';
                      ctrl.clear();
                    });
                  },
                )
              : const Icon(Icons.calendar_today_rounded, size: 18),
        ),
      );
    }
    if (fieldType == 'checkbox') {
      final checked = currentVal.toLowerCase() == 'yes' || currentVal == 'true' || currentVal == '1';
      return CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: _fieldLabel(rawLabel, required: isRequired),
        value: checked,
        onChanged: (v) {
          setState(() {
            if (section == 'job') _markActiveEdited();
            valMap[key] = (v == true) ? 'Yes' : 'No';
          });
        },
      );
    }

    final ctrl = _customCtrlFor(section, key);
    return TextField(
      controller: ctrl,
      keyboardType: fieldType == 'number'
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      maxLines: fieldType == 'textarea' ? 2 : 1,
      onChanged: (v) {
        if (section == 'job') _markActiveEdited();
        valMap[key] = v;
      },
      decoration: InputDecoration(
        label: _fieldLabel(rawLabel, required: isRequired),
        hintText: placeholder.isNotEmpty ? placeholder : null,
      ),
    );
  }

  Widget _buildOrderJobsSummaryCard() {
    final activeDraft = _buildCurrentJobDraft();
    final hasActiveUnsaved = _savedJobs.isEmpty || (!_activeFormPristineAfterAdd && _editingJobIndex == null);
    final totalJobs = _savedJobs.length + (hasActiveUnsaved ? 1 : 0);

    return Card(
      color: const Color(0xFFFDF9F3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppTheme.woodPrimary.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.layers_rounded, color: AppTheme.info, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Order Jobs Queue ($totalJobs Job${totalJobs > 1 ? 's' : ''} • ${_savedJobs.fold<int>(0, (s, j) => s + j.quantity) + (hasActiveUnsaved ? activeDraft.quantity : 0)} Nos)',
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppTheme.textDark),
                  ),
                ),
                TextButton.icon(
                  onPressed: _openBulkJobsTable,
                  icon: const Icon(Icons.table_rows_rounded, size: 16),
                  label: const Text('Bulk Table'),
                ),
                TextButton.icon(
                  onPressed: () => _addOrSaveJobDraft(),
                  icon: Icon(_editingJobIndex != null ? Icons.save_rounded : Icons.add_circle_outline_rounded, size: 17),
                  label: Text(_editingJobIndex != null ? 'Update Job' : 'Add'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ..._savedJobs.asMap().entries.map((entry) {
              final idx = entry.key;
              final j = entry.value;
              final isEditing = _editingJobIndex == idx;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isEditing ? const Color(0xFFFFF3DD) : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isEditing ? AppTheme.woodPrimary : AppTheme.border,
                    width: isEditing ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: AppTheme.woodPrimary,
                      child: Text('${idx + 1}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${j.woodworkCategory} • ${j.widthInches}" × ${j.heightInches}" • Qty ${j.quantity}',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                          Text(
                            () {
                              final baseSummary = OrderFormHelpers.buildJobSpecSummary(
                                {
                                  'wood_species': j.woodSpecies,
                                  'frame_section': j.frameSection,
                                  'door_thickness': j.doorThickness,
                                  'leaf_type': j.leafType,
                                  'polish_shade': j.polishShade,
                                },
                                fieldConfigs: _orderFormFields,
                              );
                              final customParts = OrderFormHelpers.buildCustomFieldsPayload(
                                _orderFormFields,
                                j.customFieldValues,
                                section: 'job',
                              ).map((cf) => '${cf['label']}: ${cf['value']}').toList();
                              return [if (baseSummary.isNotEmpty) baseSummary, ...customParts].join(' • ');
                            }(),
                            style: const TextStyle(fontSize: 11.5, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit job',
                      onPressed: () => _editSavedJob(idx),
                      icon: const Icon(Icons.edit_outlined, size: 18, color: AppTheme.woodPrimary),
                    ),
                    IconButton(
                      tooltip: 'Duplicate job',
                      onPressed: () => _duplicateSavedJob(idx),
                      icon: const Icon(Icons.copy_rounded, size: 18, color: Colors.black54),
                    ),
                    IconButton(
                      tooltip: 'Remove job',
                      onPressed: () => _removeSavedJob(idx),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppTheme.danger),
                    ),
                  ],
                ),
              );
            }),
            if (hasActiveUnsaved)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.brass.withValues(alpha: 0.6)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: AppTheme.brass,
                      child: Text('${_savedJobs.length + 1}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Current Form: ${activeDraft.woodworkCategory} • ${activeDraft.widthInches}" × ${activeDraft.heightInches}" • Qty ${activeDraft.quantity}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                          const Text(
                            'Will be included when you submit, or tap "Add Another" to queue and add one more job',
                            style: TextStyle(fontSize: 11, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _previewSubtitle() {
    return [
      if (OrderFormHelpers.isFieldEnabled(_orderFormFields, 'wood_species') && _woodSpecies.isNotEmpty) _woodSpecies,
      if (OrderFormHelpers.isFieldEnabled(_orderFormFields, 'polish_shade') && _polishShade.isNotEmpty) _polishShade,
      if (OrderFormHelpers.isFieldEnabled(_orderFormFields, 'leaf_type') && _leafType.isNotEmpty) _leafType,
    ].join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final filteredCatalog = _filteredCatalog;

    return RefreshIndicator(
      onRefresh: _loadCatalog,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
        _buildQuickBulkBannerCard(),
        const SizedBox(height: 10),
        // Step 1: Select Woodwork Category & Combine Catalog Designs
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '1. Combine $_category Designs (${_selectedElements.length} selected)',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.woodDark),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Select any 1 or more designs (e.g. 2 frames) to generate a combined preview',
                            style: TextStyle(fontSize: 11.5, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                    if (_selectedElements.isNotEmpty)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.danger,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        ),
                        onPressed: _clearAllSelections,
                        icon: const Icon(Icons.clear_all_rounded, size: 17),
                        label: const Text('Clear', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                    IconButton(
                      tooltip: 'Refresh Catalog',
                      onPressed: _loadCatalog,
                      icon: const Icon(Icons.refresh_rounded, size: 20, color: AppTheme.woodPrimary),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Woodwork Category Tabs
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final cat = _categories[idx];
                      final isActive = _category == cat;
                      final count = _categoryCount(cat);
                      return ChoiceChip(
                        avatar: Icon(
                          _categoryIcon(cat),
                          size: 16,
                          color: isActive ? Colors.white : AppTheme.woodPrimary,
                        ),
                        label: Text(
                          '$cat ($count)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                            color: isActive ? Colors.white : AppTheme.woodDark,
                          ),
                        ),
                        selected: isActive,
                        showCheckmark: false,
                        selectedColor: AppTheme.woodPrimary,
                        backgroundColor: const Color(0xFFF6EFE6),
                        side: BorderSide(color: isActive ? AppTheme.woodPrimary : AppTheme.border),
                        onSelected: (_) => _selectCategory(cat),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),

                if (_loadingCatalog)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (filteredCatalog.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF6F0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      children: [
                        Icon(_categoryIcon(_category), size: 34, color: AppTheme.woodAccent),
                        const SizedBox(height: 8),
                        Text(
                          'No catalog designs uploaded under "$_category" yet.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.woodDark),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Ask Admin to upload designs for this category in the Admin Panel, then tap Refresh.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11.5, color: Colors.black54),
                        ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    height: 145,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: filteredCatalog.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, i) {
                        final d = Map<String, dynamic>.from(filteredCatalog[i] as Map);
                        final id = int.tryParse('${d['id']}') ?? 0;
                        final selected = _selectedElements.containsKey(id);
                        final elMeta = selected ? CombineElementMeta.forLabel(_selectedElements[id]!) : null;
                        return GestureDetector(
                          onTap: () => _toggleDesign(id),
                          child: Container(
                            width: 114,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected ? (elMeta?.color ?? AppTheme.woodPrimary) : AppTheme.border,
                                width: selected ? 2.5 : 1,
                              ),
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
                                        padding: const EdgeInsets.all(4),
                                        child: Image.network(
                                          ApiService.instance.mediaUrl(d['image_url']?.toString()),
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, __, ___) => const Icon(Icons.door_front_door),
                                        ),
                                      ),
                                      Positioned(
                                        top: 4,
                                        left: 4,
                                        child: GestureDetector(
                                          onTap: () => UiKit.showFullImagePopup(
                                            context,
                                            imageUrl: ApiService.instance.mediaUrl(d['image_url']?.toString()),
                                            title: '${d['title'] ?? ''}',
                                            subtitle: '${d['wood_species'] ?? ''} • ${d['category'] ?? ''}',
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withValues(alpha: 0.55),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.zoom_in_rounded, size: 13, color: Colors.white),
                                          ),
                                        ),
                                      ),
                                      if (selected && elMeta != null)
                                        Positioned(
                                          top: 4,
                                          right: 4,
                                          child: Container(
                                            width: 24,
                                            height: 24,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: elMeta.color,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white, width: 1.8),
                                            ),
                                            child: Text(
                                              '${elMeta.number}',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(5),
                                  child: Text('${d['title']}',
                                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                if (_selectedElements.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('Specify element from each selected design (color-coded in output):',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.woodDark)),
                  const SizedBox(height: 8),
                  ..._selectedElements.entries.map((entry) {
                    final design = _catalog.firstWhere(
                      (c) => int.tryParse('${c['id']}') == entry.key,
                      orElse: () => {'title': 'Design #${entry.key}', 'image_url': ''},
                    );
                    final meta = CombineElementMeta.forLabel(entry.value);
                    final thumbUrl = ApiService.instance.mediaUrl(design['image_url']?.toString());
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: meta.color.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: meta.color.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: meta.color, shape: BoxShape.circle),
                            child: Text(
                              '${meta.number}',
                              style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w900),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              width: 30,
                              height: 38,
                              color: Colors.white,
                              padding: const EdgeInsets.all(2),
                              child: thumbUrl.isNotEmpty
                                  ? Image.network(
                                      thumbUrl,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => const Icon(Icons.door_front_door_rounded, size: 18),
                                    )
                                  : const Icon(Icons.door_front_door_rounded, size: 18),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${design['title']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          DropdownButton<String>(
                            value: entry.value,
                            underline: const SizedBox.shrink(),
                            items: AppConstants.combineElements.map((el) {
                              final m = CombineElementMeta.forLabel(el);
                              return DropdownMenuItem(
                                value: el,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(color: m.color, shape: BoxShape.circle),
                                    ),
                                    const SizedBox(width: 6),
                                    Text('${m.number}. $el', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (v) {
                              if (v != null) _assignElement(entry.key, v);
                            },
                          ),
                          IconButton(
                            tooltip: 'Remove design',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                            onPressed: () => setState(() => _selectedElements.remove(entry.key)),
                            icon: const Icon(Icons.close_rounded, size: 17, color: Colors.black45),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Step 2: Full Specifications (Admin-Controlled Form Fields & Multi-Job Action)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _editingJobIndex != null
                            ? '2. Editing Job ${_editingJobIndex! + 1} Specifications'
                            : '2. Full Woodwork Specifications${_savedJobs.isNotEmpty ? ' (Job ${_savedJobs.length + 1})' : ''}',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.woodDark),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sync Order Form Fields',
                      onPressed: _refreshMasterSettingsOnly,
                      icon: const Icon(Icons.sync_rounded, size: 19, color: AppTheme.woodPrimary),
                      visualDensity: VisualDensity.compact,
                    ),
                    if (_editingJobIndex != null)
                      TextButton(
                        onPressed: () => setState(() {
                          _editingJobIndex = null;
                          _applyCategoryDefaultsOnly(_category);
                          _activeFormPristineAfterAdd = true;
                        }),
                        child: const Text('Cancel Edit'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (!_settingsLoaded && _loadingCatalog)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  _buildFieldGrid(
                    _orderFormFields
                        .where((f) => f['enabled'] != false && (f['section'] ?? 'job').toString() == 'job')
                        .toList(),
                  ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _generating ? null : _generateAiDesign,
                        icon: _generating
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.auto_awesome),
                        label: Text(_aiImageUrl == null ? 'Generate Unified $_category Design' : 'Regenerate Preview'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.woodPrimary,
                        side: const BorderSide(color: AppTheme.woodPrimary),
                      ),
                      onPressed: () => _addOrSaveJobDraft(),
                      icon: Icon(
                        _editingJobIndex != null ? Icons.save_rounded : Icons.add_box_rounded,
                        size: 18,
                      ),
                      label: Text(_editingJobIndex != null ? 'Save Job' : '+ Add Another'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Step 3: AI Output Result — Clean Final Combined Image + Section Details Breakdown
        if (_aiImageUrl != null) ...[
          const SizedBox(height: 12),

          // 3A. Clean Final Combined Output Image (NO boxes / lines / overlays)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '3. Final Combined Output',
                              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppTheme.woodDark),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Clean final combined door image — tap to inspect in full HD',
                              style: TextStyle(fontSize: 11.5, color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => UiKit.showFullImagePopup(
                          context,
                          imageUrl: ApiService.instance.mediaUrl(_aiImageUrl),
                          title: 'Final Combined $_category Design',
                          subtitle: _previewSubtitle(),
                          badge: 'FINAL OUTPUT',
                        ),
                        icon: const Icon(Icons.fullscreen_rounded, size: 17),
                        label: const Text('Full Size'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (ctx, box) {
                      final isWide = box.maxWidth > 620;
                      final previewHeight = isWide ? 540.0 : 440.0;
                      return MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () => UiKit.showFullImagePopup(
                            context,
                            imageUrl: ApiService.instance.mediaUrl(_aiImageUrl),
                            title: 'Final Combined $_category Design',
                            subtitle: _previewSubtitle(),
                            badge: 'FINAL OUTPUT',
                          ),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(horizontal: isWide ? 24 : 10, vertical: 16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAF6F0),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Center(
                              child: Container(
                                height: previewHeight,
                                constraints: const BoxConstraints(maxWidth: 500),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppTheme.border),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.woodDark.withValues(alpha: 0.08),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Image.network(
                                  ApiService.instance.mediaUrl(_aiImageUrl),
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                  isAntiAlias: true,
                                  loadingBuilder: (context, child, progress) {
                                    if (progress == null) return child;
                                    return const Center(child: CircularProgressIndicator());
                                  },
                                  errorBuilder: (_, __, ___) => const Center(
                                    child: Icon(Icons.broken_image_outlined, size: 48, color: AppTheme.textMuted),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // 3B. Section Details — 5 Elements Pictorial Breakdown
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Section Details — Style Source Guide',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.woodDark),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Shows which selected catalog design contributed each marked section',
                              style: TextStyle(fontSize: 11.5, color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                      if (_aiGuideImageUrl != null && _aiGuideImageUrl!.isNotEmpty)
                        ElevatedButton.icon(
                          onPressed: () => UiKit.showFullImagePopup(
                            context,
                            imageUrl: ApiService.instance.mediaUrl(_aiGuideImageUrl),
                            title: 'AI Combined $_category — Selected Elements Breakdown',
                            subtitle: _previewSubtitle(),
                            badge: 'HD PICTORIAL GUIDE',
                          ),
                          icon: const Icon(Icons.account_tree_rounded, size: 16),
                          label: const Text('Full Guide'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DoorElementsPictorialCard(
                    category: _category,
                    polishShade: _polishShade,
                    generatedImageUrl: ApiService.instance.mediaUrl(_aiImageUrl),
                    items: _aiBreakdownItems.isNotEmpty ? _aiBreakdownItems : _buildBreakdownItems(null),
                    normalizedRegions: _aiElementRegions,
                    imageAspect: _aiOutputAspect,
                    onTapMainImage: () => UiKit.showFullImagePopup(
                      context,
                      imageUrl: ApiService.instance.mediaUrl(
                        (_aiGuideImageUrl != null && _aiGuideImageUrl!.isNotEmpty)
                            ? _aiGuideImageUrl
                            : _aiImageUrl,
                      ),
                      title: 'AI Combined $_category — Selected Elements Breakdown',
                      subtitle: _previewSubtitle(),
                      badge: 'HD PICTORIAL GUIDE',
                    ),
                  ),
                  if (_aiPromptUsed != null) ...[
                    const SizedBox(height: 10),
                    Text(_aiPromptUsed!, style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                  ],
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),

        _buildOrderJobsSummaryCard(),
        const SizedBox(height: 12),

        // Step 4: Branch, Customer Details, Production Assignment & Submit (Zero Amounts)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('4. Branch, Customer Details & Send to Production',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.woodDark)),
                const Text('Select Branch prefix & Existing or New Customer below',
                    style: TextStyle(fontSize: 11.5, color: Colors.black54)),
                const SizedBox(height: 12),

                Builder(
                  builder: (context) {
                    final branchField = _orderFormFields.cast<Map<String, dynamic>?>().firstWhere(
                      (f) => f != null && f['field_key'] == 'branch_id',
                      orElse: () => null,
                    );
                    if (branchField != null && branchField['enabled'] == false) {
                      return const SizedBox.shrink();
                    }
                    final branchFieldLabel = (branchField?['label'] ?? 'Branch & Order ID Prefix').toString();
                    final branchRequired = branchField == null || branchField['required'] == true;
                    final branchList = _branches.isNotEmpty
                        ? _branches
                        : [
                            {
                              'id': 1,
                              'name': 'Main Branch',
                              'branch_code': 'MAIN',
                              'order_prefix': 'SUW',
                              'city': '',
                              'address': '',
                              'phone': '',
                              'manager_name': '',
                            },
                          ];
                    final selectedBranch = _selectedBranch() ?? branchList.first;
                    final currentBranchId = branchList.any((b) => int.tryParse('${b['id']}') == _selectedBranchId)
                        ? _selectedBranchId
                        : int.tryParse('${branchList.first['id']}');
                    final bCode = (selectedBranch['branch_code'] ?? '').toString().trim();
                    final bCity = (selectedBranch['city'] ?? '').toString().trim();
                    final bPhone = (selectedBranch['phone'] ?? '').toString().trim();
                    final bManager = (selectedBranch['manager_name'] ?? '').toString().trim();
                    final bAddr = (selectedBranch['address'] ?? '').toString().trim();
                    final bPrefix = (selectedBranch['order_prefix'] ?? 'SUW').toString().trim();
                    final hasMasterDetails = bCode.isNotEmpty ||
                        bCity.isNotEmpty ||
                        bPhone.isNotEmpty ||
                        bManager.isNotEmpty ||
                        bAddr.isNotEmpty;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<int>(
                          key: ValueKey('branch_${_branchOtherMode ? 'other' : currentBranchId}_${branchList.length}'),
                          initialValue: _branchOtherMode ? OrderFormHelpers.otherBranchId : currentBranchId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            label: _fieldLabel(branchFieldLabel, required: branchRequired),
                            prefixIcon: const Icon(Icons.store_mall_directory_rounded),
                          ),
                          items: [
                            ...branchList.map((b) {
                              final id = int.tryParse('${b['id']}') ?? 0;
                              final city = (b['city'] ?? '').toString().trim();
                              final citySuffix = city.isNotEmpty ? ' • $city' : '';
                              return DropdownMenuItem<int>(
                                value: id,
                                child: Text(
                                  '${b['name']}$citySuffix (${b['order_prefix']}-${DateTime.now().year}-XXXX)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }),
                            const DropdownMenuItem<int>(
                              value: OrderFormHelpers.otherBranchId,
                              child: Row(
                                children: [
                                  Icon(Icons.add_circle_outline_rounded, size: 16, color: AppTheme.woodPrimary),
                                  SizedBox(width: 6),
                                  Text(
                                    OrderFormHelpers.otherOptionLabel,
                                    style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.woodPrimary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          onChanged: (v) => setState(() {
                            if (v == OrderFormHelpers.otherBranchId) {
                              _branchOtherMode = true;
                            } else {
                              _branchOtherMode = false;
                              _selectedBranchId = v;
                              _otherBranchNameCtrl.clear();
                              _otherBranchPrefixCtrl.clear();
                            }
                          }),
                        ),
                        if (_branchOtherMode) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: TextField(
                                  controller: _otherBranchNameCtrl,
                                  textCapitalization: TextCapitalization.words,
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    label: _fieldLabel('New Branch Name', required: true),
                                    hintText: 'e.g. Madurai Branch',
                                    prefixIcon: const Icon(Icons.edit_note_rounded, size: 20, color: AppTheme.woodPrimary),
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: _otherBranchPrefixCtrl,
                                  textCapitalization: TextCapitalization.characters,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'Order Prefix',
                                    hintText: 'Auto (e.g. MDU)',
                                    isDense: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9F4EC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: _branchOtherMode
                                ? [
                                    Text(
                                      'New Branch ID Format: ${_computedAutoBranchPrefix()}-${DateTime.now().year}-XXXX',
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.woodDark),
                                    ),
                                    const Text(
                                      'Auto-saves to Branch Master on Submit',
                                      style: TextStyle(fontSize: 11, color: Colors.black54),
                                    ),
                                  ]
                                : [
                                    Text(
                                      'Order ID Format: $bPrefix-${DateTime.now().year}-XXXX',
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.woodDark),
                                    ),
                                    if (bCode.isNotEmpty)
                                      Text('Code: $bCode', style: const TextStyle(fontSize: 11.5, color: Colors.black87)),
                                    if (bCity.isNotEmpty)
                                      Text('City: $bCity', style: const TextStyle(fontSize: 11.5, color: Colors.black87)),
                                    if (bManager.isNotEmpty)
                                      Text('In-Charge: $bManager', style: const TextStyle(fontSize: 11.5, color: Colors.black87)),
                                    if (bPhone.isNotEmpty)
                                      Text('Phone: $bPhone', style: const TextStyle(fontSize: 11.5, color: Colors.black87)),
                                    if (bAddr.isNotEmpty)
                                      Text('Address: $bAddr', style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                                    if (!hasMasterDetails)
                                      const Text(
                                        'Manage branch details & add more branches in Admin Panel → Branch Master',
                                        style: TextStyle(fontSize: 11, color: Colors.black54),
                                      ),
                                  ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    );
                  },
                ),

                // Existing Customer vs New Customer toggle
                Row(
                  children: [
                    ChoiceChip(
                      label: Text('New Customer'),
                      selected: !_useExistingCustomer,
                      selectedColor: AppTheme.woodPrimary,
                      labelStyle: TextStyle(
                        color: !_useExistingCustomer ? Colors.white : AppTheme.woodDark,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setState(() {
                        _useExistingCustomer = false;
                        _selectedCustomerId = null;
                      }),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('Existing Customer (${_customers.length})'),
                      selected: _useExistingCustomer,
                      selectedColor: AppTheme.woodPrimary,
                      labelStyle: TextStyle(
                        color: _useExistingCustomer ? Colors.white : AppTheme.woodDark,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) {
                        setState(() => _useExistingCustomer = true);
                        _openCustomerPicker();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                if (_useExistingCustomer) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6EFE6),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.person_search_rounded, color: AppTheme.woodPrimary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _selectedCustomerId != null && _custNameCtrl.text.trim().isNotEmpty
                                ? '${_custNameCtrl.text.trim()} (${_custMobileCtrl.text.trim()})'
                                : 'Tap Select to search saved customers',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: _openCustomerPicker,
                          child: Text(_selectedCustomerId != null ? 'Change' : 'Select'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                TextField(controller: _custNameCtrl, decoration: const InputDecoration(labelText: 'Customer Name *')),
                const SizedBox(height: 10),
                TextField(
                  controller: _custMobileCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Customer Mobile Number (10 digits) *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _custAddressCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Delivery Address'),
                ),
                if (!_useExistingCustomer) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _savingCustomer ? null : _saveQuickCustomer,
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                      label: Text(_savingCustomer ? 'Saving Customer...' : 'Save Customer Now'),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  key: ValueKey('prod_member_$_selectedProductionUserId'),
                  isExpanded: true,
                  initialValue: _productionMembers.any((m) => int.tryParse('${m['id']}') == _selectedProductionUserId)
                      ? _selectedProductionUserId
                      : null,
                  decoration: InputDecoration(
                    labelText: 'Send to Production Team Member${_productionMembers.isNotEmpty ? ' *' : ''}',
                    prefixIcon: const Icon(Icons.engineering_rounded),
                  ),
                  hint: Text(
                    _productionMembers.isEmpty
                        ? 'No active production members found'
                        : 'Select production team member',
                    overflow: TextOverflow.ellipsis,
                  ),
                  items: _productionMembers.map((m) {
                    final id = int.tryParse('${m['id']}') ?? 0;
                    final phone = (m['phone'] ?? '').toString().trim();
                    final label = phone.isNotEmpty ? '${m['name']} ($phone)' : '${m['name']}';
                    return DropdownMenuItem<int>(
                      value: id,
                      child: Text(label, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (v) => setState(() => _selectedProductionUserId = v),
                ),
                const SizedBox(height: 10),

                // Admin-controlled Order-level fields (Production Place, Priority & custom order fields)
                _buildFieldGrid(
                  _orderFormFields.where((f) {
                    final k = (f['field_key'] ?? '').toString();
                    return f['enabled'] != false &&
                        (f['section'] ?? 'job').toString() == 'order' &&
                        k != 'priority' &&
                        k != 'branch_id';
                  }).toList(),
                ),
                const SizedBox(height: 14),

                // Built-in Paper Order No, Grill Model & Order Notes (if not already configured in Admin Master Settings)
                Builder(builder: (context) {
                  final configuredOrderKeys = _orderFormFields
                      .where((f) => (f['section'] ?? 'job').toString() == 'order')
                      .map((f) => (f['field_key'] ?? '').toString())
                      .toSet();
                  final showPaperNo = !configuredOrderKeys.contains('paper_order_no');
                  final showGrill = !configuredOrderKeys.contains('grill_model');
                  final showNotes = !configuredOrderKeys.contains('order_notes');
                  if (!showPaperNo && !showGrill && !showNotes) return const SizedBox.shrink();
                  return Column(
                    children: [
                      if (showPaperNo || showGrill)
                        Row(
                          children: [
                            if (showPaperNo)
                              Expanded(
                                child: TextField(
                                  controller: _customCtrlFor('order', 'paper_order_no'),
                                  onChanged: (v) => _orderCustomValues['paper_order_no'] = v,
                                  decoration: const InputDecoration(
                                    labelText: 'Paper Order No (e.g. CHR1-107)',
                                    prefixIcon: Icon(Icons.tag_rounded, size: 18),
                                  ),
                                ),
                              ),
                            if (showPaperNo && showGrill) const SizedBox(width: 10),
                            if (showGrill)
                              Expanded(
                                child: TextField(
                                  controller: _customCtrlFor('order', 'grill_model'),
                                  onChanged: (v) => _orderCustomValues['grill_model'] = v,
                                  decoration: const InputDecoration(
                                    labelText: 'Grill Model (e.g. 12mm ஏணிப்படி)',
                                    prefixIcon: Icon(Icons.grid_4x4_rounded, size: 18),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      if (showNotes) ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: _customCtrlFor('order', 'order_notes'),
                          maxLines: 2,
                          onChanged: (v) => _orderCustomValues['order_notes'] = v,
                          decoration: const InputDecoration(
                            labelText: 'Order Notes / குறிப்பு (e.g. ஜன்னல் முதலில் கொடுக்கவும்)',
                            prefixIcon: Icon(Icons.notes_rounded, size: 18),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                    ],
                  );
                }),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _deliveryDate,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) setState(() => _deliveryDate = picked);
                        },
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text('Delivery: ${DateFormat('yyyy-MM-dd').format(_deliveryDate)}'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Builder(builder: (context) {
                        final priField = _orderFormFields.cast<Map<String, dynamic>?>().firstWhere(
                          (f) => f != null && f['field_key'] == 'priority',
                          orElse: () => null,
                        );
                        if (priField != null && priField['enabled'] == false) {
                          return const SizedBox.shrink();
                        }
                        final priLabel = (priField?['label'] ?? 'Priority').toString();
                        final priRequired = priField?['required'] == true;
                        final priOpts = _selectMasters['priorities'] ?? const ['Normal', 'High', 'Urgent'];
                        return _buildSelectWithOther(
                          otherKey: 'order::priority',
                          label: priLabel,
                          required: priRequired,
                          currentValue: _priority,
                          options: priOpts,
                          markJobEdited: false,
                          onExistingSelected: (v) => setState(() => _priority = v),
                          onOtherTextChanged: (v) => _priority = v,
                        );
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
                    onPressed: _savingOrder ? null : _submitOrderFlow,
                    icon: const Icon(Icons.send_rounded),
                    label: Text(_savingOrder
                        ? 'Saving...'
                        : 'Submit Order (${_collectAllJobsForSubmission().length} Job${_collectAllJobsForSubmission().length > 1 ? 's' : ''})'),
                  ),
                ),
                if (_lastSavedOrder != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.success.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Saved: Order ${_lastSavedOrder!['job_id']} sent to ${_lastSavedOrder!['assigned_production_user_name'] ?? 'Production Team'}!',
                                style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.success, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => PdfService.printCustomerCopy(_lastSavedOrder!, context: context),
                              icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                              label: const Text('Customer Copy'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => PdfService.printWorkshopJobSheet(_lastSavedOrder!, context: context),
                              icon: const Icon(Icons.print_rounded, size: 16),
                              label: const Text('Workshop Sheet'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
      ),
    );
  }
}
