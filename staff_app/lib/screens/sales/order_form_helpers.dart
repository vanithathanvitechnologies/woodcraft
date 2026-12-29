import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../widgets/door_pictorial_guide.dart';

/// Shared helpers for Admin-driven Order Form fields, Select Masters,
/// Multi-Job drafts, and Multi-Job order normalization across Sales & Staff UI.
class OrderFormHelpers {
  static const String otherOptionValue = '__other__';
  static const String otherOptionLabel = 'Other';
  static const int otherBranchId = -1;

  static const Map<String, String> builtinFieldToMasterKey = {
    'frame_section': 'frame_sections',
    'door_thickness': 'door_thicknesses',
    'leaf_type': 'leaf_types',
    'wood_species': 'wood_species',
    'polish_shade': 'polish_shades',
    'priority': 'priorities',
    'production_place': 'production_places',
  };

  static bool isValidCustomOption(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.length > 120) return false;
    final low = trimmed.toLowerCase();
    return !const {'-', 'null', 'none', 'n/a', 'other', '__other__'}.contains(low);
  }

  static bool appendUniqueOption(List<String> target, String value) {
    final trimmed = value.trim();
    if (!isValidCustomOption(trimmed)) return false;
    final low = trimmed.toLowerCase();
    if (target.any((e) => e.trim().toLowerCase() == low)) return false;
    target.add(trimmed);
    return true;
  }

  static bool mergeCustomValueIntoMasters({
    required String fieldKey,
    required String value,
    required Map<String, List<String>> selectMasters,
    required List<String> categories,
    required List<Map<String, dynamic>> orderFormFields,
  }) {
    final trimmed = value.trim();
    if (!isValidCustomOption(trimmed)) return false;
    final key = fieldKey.trim();
    if (key.isEmpty) return false;

    final field = findField(orderFormFields, key);
    if (field != null && field['enabled'] == false) return false;

    if (key == 'woodwork_category' || key == 'categories' || key == 'woodwork_categories') {
      final changed = appendUniqueOption(categories, trimmed);
      if (field != null && field['options'] is List) {
        final opts = (field['options'] as List).map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
        if (appendUniqueOption(opts, trimmed)) {
          field['options'] = opts;
        }
      }
      return changed;
    }

    final builtinMaster = builtinFieldToMasterKey[key];
    if (builtinMaster != null) {
      if (key == 'production_place' && (field?['field_type'] ?? 'text').toString() != 'select') {
        return false;
      }
      final list = selectMasters.putIfAbsent(builtinMaster, () => <String>[]);
      final changed = appendUniqueOption(list, trimmed);
      if (field != null && field['options'] is List) {
        final opts = (field['options'] as List).map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
        if (appendUniqueOption(opts, trimmed)) {
          field['options'] = opts;
        }
      }
      return changed;
    }

    if (field != null && (field['field_type'] ?? '').toString() == 'select') {
      final selectKey = (field['select_key'] ?? field['options_key'] ?? '').toString().trim();
      var changed = false;
      if (selectKey == 'categories' || selectKey == 'woodwork_categories') {
        return appendUniqueOption(categories, trimmed);
      }
      if (selectKey.isNotEmpty && selectKey != 'branches') {
        final list = selectMasters.putIfAbsent(selectKey, () => <String>[]);
        changed = appendUniqueOption(list, trimmed) || changed;
      }
      final inline = field['options'] is List
          ? (field['options'] as List).map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList()
          : <String>[];
      if (appendUniqueOption(inline, trimmed)) {
        field['options'] = inline;
        changed = true;
      }
      return changed;
    }

    return false;
  }

  static void absorbDraftIntoMasters(
    OrderJobDraft draft, {
    required Map<String, List<String>> selectMasters,
    required List<String> categories,
    required List<Map<String, dynamic>> orderFormFields,
  }) {
    mergeCustomValueIntoMasters(
      fieldKey: 'woodwork_category',
      value: draft.woodworkCategory,
      selectMasters: selectMasters,
      categories: categories,
      orderFormFields: orderFormFields,
    );
    mergeCustomValueIntoMasters(
      fieldKey: 'frame_section',
      value: draft.frameSection,
      selectMasters: selectMasters,
      categories: categories,
      orderFormFields: orderFormFields,
    );
    mergeCustomValueIntoMasters(
      fieldKey: 'door_thickness',
      value: draft.doorThickness,
      selectMasters: selectMasters,
      categories: categories,
      orderFormFields: orderFormFields,
    );
    mergeCustomValueIntoMasters(
      fieldKey: 'leaf_type',
      value: draft.leafType,
      selectMasters: selectMasters,
      categories: categories,
      orderFormFields: orderFormFields,
    );
    mergeCustomValueIntoMasters(
      fieldKey: 'wood_species',
      value: draft.woodSpecies,
      selectMasters: selectMasters,
      categories: categories,
      orderFormFields: orderFormFields,
    );
    mergeCustomValueIntoMasters(
      fieldKey: 'polish_shade',
      value: draft.polishShade,
      selectMasters: selectMasters,
      categories: categories,
      orderFormFields: orderFormFields,
    );
    draft.customFieldValues.forEach((k, v) {
      mergeCustomValueIntoMasters(
        fieldKey: k,
        value: v,
        selectMasters: selectMasters,
        categories: categories,
        orderFormFields: orderFormFields,
      );
    });
  }

  static const List<Map<String, dynamic>> defaultOrderFormFields = [
    {
      'field_key': 'woodwork_category',
      'label': 'Woodwork Type',
      'section': 'job',
      'field_type': 'select',
      'select_key': 'woodwork_categories',
      'required': true,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 10,
    },
    {
      'field_key': 'width_inches',
      'label': 'Width (inches)',
      'section': 'job',
      'field_type': 'number',
      'required': true,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 20,
    },
    {
      'field_key': 'height_inches',
      'label': 'Height (inches)',
      'section': 'job',
      'field_type': 'number',
      'required': true,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 30,
    },
    {
      'field_key': 'frame_section',
      'label': 'Frame Section',
      'section': 'job',
      'field_type': 'select',
      'select_key': 'frame_sections',
      'required': false,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 40,
    },
    {
      'field_key': 'door_thickness',
      'label': 'Door Thickness',
      'section': 'job',
      'field_type': 'select',
      'select_key': 'door_thicknesses',
      'required': false,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 50,
    },
    {
      'field_key': 'leaf_type',
      'label': 'Leaf Type',
      'section': 'job',
      'field_type': 'select',
      'select_key': 'leaf_types',
      'required': false,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 60,
    },
    {
      'field_key': 'wood_species',
      'label': 'Wood Species',
      'section': 'job',
      'field_type': 'select',
      'select_key': 'wood_species',
      'required': false,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 70,
    },
    {
      'field_key': 'polish_shade',
      'label': 'Color / Polish Shade',
      'section': 'job',
      'field_type': 'select',
      'select_key': 'polish_shades',
      'required': false,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 80,
    },
    {
      'field_key': 'carving_pattern',
      'label': 'Carving Pattern',
      'section': 'job',
      'field_type': 'text',
      'required': false,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 90,
    },
    {
      'field_key': 'hardware',
      'label': 'Hardware & Cutouts',
      'section': 'job',
      'field_type': 'text',
      'required': false,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 100,
    },
    {
      'field_key': 'quantity',
      'label': 'Qty',
      'section': 'job',
      'field_type': 'number',
      'required': true,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 110,
    },
    {
      'field_key': 'custom_notes',
      'label': 'Custom / Workshop Notes',
      'section': 'job',
      'field_type': 'textarea',
      'required': false,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 120,
    },
    {
      'field_key': 'branch_id',
      'label': 'Branch & Order ID Prefix',
      'section': 'order',
      'field_type': 'select',
      'select_key': 'branches',
      'required': true,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 205,
    },
    {
      'field_key': 'production_place',
      'label': 'Production Place (Optional)',
      'section': 'order',
      'field_type': 'text',
      'required': false,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 210,
    },
    {
      'field_key': 'priority',
      'label': 'Priority',
      'section': 'order',
      'field_type': 'select',
      'select_key': 'priorities',
      'required': true,
      'enabled': true,
      'show_in_workshop': true,
      'is_custom': false,
      'display_order': 220,
    },
  ];

  static Map<String, List<String>> defaultSelectMasters() {
    return {
      'frame_sections': List<String>.from(AppConstants.frameSections),
      'door_thicknesses': List<String>.from(AppConstants.doorThicknesses),
      'leaf_types': ['Single Leaf', 'Double Leaf'],
      'wood_species': List<String>.from(AppConstants.woodSpecies),
      'polish_shades': List<String>.from(AppConstants.polishShades),
      'priorities': ['Normal', 'High', 'Urgent'],
      'production_places': ['Main Workshop', 'Carving Bay', 'Polish Unit'],
    };
  }

  static Map<String, List<String>> parseSelectMasters(dynamic raw) {
    final result = defaultSelectMasters();
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is List) {
          final k = key.toString();
          final clean = value
              .map((e) => e.toString().trim())
              .where((s) => s.isNotEmpty)
              .toSet()
              .toList();
          if (clean.isNotEmpty || k == 'production_places') {
            result[k] = clean;
          }
        }
      });
    }
    return result;
  }

  static List<Map<String, dynamic>> parseOrderFormFields(dynamic raw) {
    final source = raw is List && raw.isNotEmpty ? raw : defaultOrderFormFields;
    final list = <Map<String, dynamic>>[];
    for (final item in source) {
      if (item is Map) {
        final m = Map<String, dynamic>.from(item);
        final fieldKey = (m['field_key'] ?? '').toString().trim();
        if (fieldKey.isNotEmpty) {
          m['field_key'] = fieldKey;
          final rawLabel = (m['label'] ?? '').toString().trim();
          m['label'] = rawLabel.isNotEmpty ? rawLabel : fieldKey;
          m['field_type'] = (m['field_type'] ?? 'text').toString().trim().toLowerCase();
          m['required'] = _asBool(m['required'] ?? m['is_required']);
          m['enabled'] = _asBool(m['enabled'] ?? m['is_active'], fallback: true);
          m['show_in_workshop'] = _asBool(m['show_in_workshop'], fallback: true);
          m['section'] = (m['section'] ?? m['scope'] ?? 'job').toString().trim().toLowerCase();
          m['select_key'] = (m['select_key'] ?? m['options_key'] ?? '').toString().trim();
          m['default_value'] = (m['default_value'] ?? '').toString().trim();
          m['placeholder'] = (m['placeholder'] ?? '').toString().trim();
          m['display_order'] = m['display_order'] ?? m['sort_order'] ?? 999;
          m['is_custom'] = _asBool(
            m['is_custom'],
            fallback: !_asBool(m['is_system']),
          );
          list.add(m);
        }
      }
    }
    if (list.isEmpty) {
      return defaultOrderFormFields.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    list.sort((a, b) {
      final da = int.tryParse('${a['display_order'] ?? 999}') ?? 999;
      final db = int.tryParse('${b['display_order'] ?? 999}') ?? 999;
      return da.compareTo(db);
    });
    return list;
  }

  static Map<String, dynamic>? findField(
    List<Map<String, dynamic>> fields,
    String fieldKey,
  ) {
    for (final f in fields) {
      if ((f['field_key'] ?? '').toString() == fieldKey) {
        return f;
      }
    }
    return null;
  }

  static bool isFieldEnabled(
    List<Map<String, dynamic>> fields,
    String fieldKey,
  ) {
    final f = findField(fields, fieldKey);
    if (f == null) return true;
    return f['enabled'] != false;
  }

  static bool isFieldVisibleInWorkshop(
    List<Map<String, dynamic>> fields,
    String fieldKey,
  ) {
    final f = findField(fields, fieldKey);
    if (f == null) return true;
    return f['enabled'] != false && f['show_in_workshop'] != false;
  }

  static String fieldLabel(
    List<Map<String, dynamic>> fields,
    String fieldKey,
    String fallback,
  ) {
    final f = findField(fields, fieldKey);
    final lbl = (f?['label'] ?? '').toString().trim();
    return lbl.isNotEmpty ? lbl : fallback;
  }

  static List<Map<String, dynamic>> enabledFieldsForSection(
    List<Map<String, dynamic>> fields,
    String section,
  ) {
    return fields
        .where((f) => f['enabled'] != false && (f['section'] ?? 'job').toString() == section)
        .toList();
  }

  static String buildJobSpecSummary(
    Map<String, dynamic> job, {
    List<Map<String, dynamic>> fieldConfigs = const [],
    bool workshopOnly = false,
  }) {
    bool allowed(String key) => workshopOnly
        ? isFieldVisibleInWorkshop(fieldConfigs, key)
        : isFieldEnabled(fieldConfigs, key);

    final parts = <String>[];
    void addPart(String key, dynamic rawVal, {String prefix = ''}) {
      if (!allowed(key)) return;
      final v = (rawVal ?? '').toString().trim();
      if (v.isEmpty || v == '-' || v == 'null') return;
      parts.add(prefix.isNotEmpty ? '$prefix$v' : v);
    }

    addPart('wood_species', job['wood_species']);
    addPart('frame_section', job['frame_section']);
    addPart('door_thickness', job['door_thickness']);
    addPart('leaf_type', job['leaf_type']);
    addPart('polish_shade', job['polish_shade']);
    return parts.join(' • ');
  }

  static bool _asBool(dynamic value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value == null) return fallback;
    return const {'1', 'true', 'yes'}.contains(value.toString().toLowerCase());
  }

  static List<String> resolveSelectOptions(
    Map<String, dynamic> field,
    Map<String, List<String>> selectMasters,
    List<String> categories,
  ) {
    final key = (field['field_key'] ?? '').toString();
    final selectKey = (field['select_key'] ?? '').toString().trim();
    if (key == 'woodwork_category' || selectKey == 'woodwork_categories' || selectKey == 'categories') {
      return categories.isNotEmpty ? categories : List<String>.from(AppConstants.woodworkCategories);
    }
    if (selectKey.isNotEmpty && selectMasters.containsKey(selectKey)) {
      final masterList = selectMasters[selectKey]!;
      if (masterList.isNotEmpty) {
        return masterList;
      }
    }
    final rawInline = field['options'];
    if (rawInline is List && rawInline.isNotEmpty) {
      return rawInline.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
    }
    if (selectKey.isNotEmpty && selectMasters.containsKey(selectKey)) {
      return selectMasters[selectKey]!;
    }
    return const [];
  }

  static const Map<String, String> standardOrderExtraLabels = {
    'paper_order_no': 'Paper Order No',
    'grill_model': 'Grill Model',
    'order_notes': 'Order Notes',
  };

  static List<Map<String, dynamic>> buildCustomFieldsPayload(
    List<Map<String, dynamic>> fieldConfigs,
    Map<String, String> values, {
    required String section,
  }) {
    final list = <Map<String, dynamic>>[];
    final addedKeys = <String>{};
    for (final f in fieldConfigs) {
      if (f['enabled'] == false) continue;
      if ((f['section'] ?? 'job').toString() != section) continue;
      if (f['is_custom'] != true) continue;
      final key = (f['field_key'] ?? '').toString().trim();
      if (key.isEmpty) continue;
      final val = (values[key] ?? '').trim();
      if (val.isEmpty) continue;
      addedKeys.add(key);
      list.add({
        'field_key': key,
        'label': (f['label'] ?? key).toString(),
        'value': val,
        'show_in_workshop': f['show_in_workshop'] != false,
      });
    }
    if (section == 'order') {
      standardOrderExtraLabels.forEach((key, defaultLabel) {
        if (addedKeys.contains(key)) return;
        final val = (values[key] ?? '').trim();
        if (val.isEmpty) return;
        list.add({
          'field_key': key,
          'label': defaultLabel,
          'value': val,
          'show_in_workshop': true,
        });
      });
    }
    return list;
  }

  static List<Map<String, dynamic>> extractCustomFieldsList(dynamic raw) {
    final out = <Map<String, dynamic>>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          final val = (item['value'] ?? '').toString().trim();
          final label = (item['label'] ?? item['field_key'] ?? '').toString().trim();
          if (label.isNotEmpty && val.isNotEmpty) {
            out.add(Map<String, dynamic>.from(item));
          }
        }
      }
    } else if (raw is Map) {
      raw.forEach((k, v) {
        final val = (v ?? '').toString().trim();
        if (val.isNotEmpty) {
          out.add({'field_key': k.toString(), 'label': k.toString(), 'value': val, 'show_in_workshop': true});
        }
      });
    }
    return out;
  }

  static List<Map<String, dynamic>> normalizeOrderJobs(Map<String, dynamic> order) {
    final raw = order['jobs'];
    if (raw is List && raw.isNotEmpty) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [
      {
        'job_index': 1,
        'woodwork_category': order['woodwork_category'] ?? 'Door',
        'width_inches': order['width_inches'] ?? 36,
        'height_inches': order['height_inches'] ?? 84,
        'frame_section': order['frame_section'] ?? '',
        'door_thickness': order['door_thickness'] ?? '',
        'leaf_type': order['leaf_type'] ?? '',
        'wood_species': order['wood_species'] ?? '',
        'carving_pattern': order['carving_pattern'] ?? '',
        'polish_shade': order['polish_shade'] ?? '',
        'hardware': order['hardware'] ?? '',
        'quantity': order['quantity'] ?? 1,
        'custom_notes': order['custom_notes'] ?? '',
        'workshop_notes': order['workshop_notes'] ?? '',
        'ai_output_image_url': order['ai_output_image_url'] ?? '',
        'ai_guide_image_url': order['ai_guide_image_url'] ?? '',
        'element_breakdown': order['element_breakdown'] ?? [],
        'element_regions': order['element_regions'],
        'output_aspect': order['output_aspect'] ?? 0.75,
        'custom_fields': order['custom_fields'] ?? [],
      },
    ];
  }

  static String summarizeOrderJobs(Map<String, dynamic> order) {
    final jobs = normalizeOrderJobs(order);
    if (jobs.length <= 1) {
      final j = jobs.first;
      return '${j['woodwork_category'] ?? 'Door'} • ${j['wood_species'] ?? 'Teak Wood'} • ${j['width_inches']}" × ${j['height_inches']}" • Qty ${j['quantity'] ?? 1}';
    }
    final totalQty = jobs.fold<int>(0, (sum, j) => sum + (int.tryParse('${j['quantity'] ?? 1}') ?? 1));
    final categories = jobs.map((j) => (j['woodwork_category'] ?? 'Door').toString()).toSet().join(', ');
    return '${jobs.length} Jobs ($totalQty pcs) • $categories';
  }
}

class OrderJobDraft {
  OrderJobDraft({
    required this.woodworkCategory,
    required this.widthInches,
    required this.heightInches,
    required this.frameSection,
    required this.doorThickness,
    required this.leafType,
    required this.woodSpecies,
    required this.polishShade,
    required this.carvingPattern,
    required this.hardware,
    required this.quantity,
    required this.customNotes,
    this.referenceElements = const {},
    this.aiOutputImageUrl,
    this.aiGuideImageUrl,
    this.aiPromptUsed,
    this.elementRegions,
    this.elementBreakdown = const [],
    this.outputAspect = 0.75,
    Map<String, String>? customFieldValues,
  }) : customFieldValues = customFieldValues ?? {};

  String woodworkCategory;
  String widthInches;
  String heightInches;
  String frameSection;
  String doorThickness;
  String leafType;
  String woodSpecies;
  String polishShade;
  String carvingPattern;
  String hardware;
  int quantity;
  String customNotes;
  Map<int, String> referenceElements;
  String? aiOutputImageUrl;
  String? aiGuideImageUrl;
  String? aiPromptUsed;
  Map<String, Rect>? elementRegions;
  List<PictorialElementItem> elementBreakdown;
  double outputAspect;
  Map<String, String> customFieldValues;

  Map<String, dynamic> toPayload(List<Map<String, dynamic>> fieldConfigs) {
    final refEls = referenceElements.entries
        .map((e) => {'design_id': e.key, 'element': e.value})
        .toList();
    bool enabled(String key) => OrderFormHelpers.isFieldEnabled(fieldConfigs, key);
    return {
      'woodwork_category': enabled('woodwork_category') ? woodworkCategory : '',
      'width_inches': enabled('width_inches') ? (double.tryParse(widthInches) ?? 36) : 0,
      'height_inches': enabled('height_inches') ? (double.tryParse(heightInches) ?? 84) : 0,
      'frame_section': enabled('frame_section') ? frameSection : '',
      'door_thickness': enabled('door_thickness') ? doorThickness : '',
      'leaf_type': enabled('leaf_type') ? leafType : '',
      'wood_species': enabled('wood_species') ? woodSpecies : '',
      'polish_shade': enabled('polish_shade') ? polishShade : '',
      'carving_pattern': enabled('carving_pattern') ? carvingPattern : '',
      'hardware': enabled('hardware') ? hardware : '',
      'quantity': enabled('quantity') ? (quantity < 1 ? 1 : quantity) : 1,
      'custom_notes': enabled('custom_notes') ? customNotes : '',
      'workshop_notes': enabled('custom_notes') ? customNotes : '',
      'reference_design_ids': referenceElements.keys.toList(),
      'reference_elements': refEls,
      'ai_output_image_url': aiOutputImageUrl ?? '',
      'ai_guide_image_url': aiGuideImageUrl ?? '',
      'custom_fields': OrderFormHelpers.buildCustomFieldsPayload(
        fieldConfigs,
        customFieldValues,
        section: 'job',
      ),
    };
  }

  factory OrderJobDraft.fromExtracted(
    Map<String, dynamic> raw, {
    required Map<String, List<String>> selectMasters,
    required List<String> categories,
  }) {
    final rawCat = (raw['woodwork_category'] ?? '').toString().trim();
    final matchedCat = rawCat.isEmpty
        ? ''
        : categories.firstWhere(
            (c) => c.toLowerCase() == rawCat.toLowerCase(),
            orElse: () => rawCat,
          );

    String pick(String val, String masterKey) {
      final opts = selectMasters[masterKey] ?? const <String>[];
      if (val.trim().isNotEmpty) {
        final match = opts.where((o) => o.toLowerCase() == val.trim().toLowerCase());
        if (match.isNotEmpty) return match.first;
        return val.trim();
      }
      return '';
    }

    final customMap = <String, String>{};
    for (final cf in OrderFormHelpers.extractCustomFieldsList(raw['custom_fields'])) {
      final k = (cf['field_key'] ?? '').toString();
      if (k.isNotEmpty) customMap[k] = (cf['value'] ?? '').toString();
    }

    return OrderJobDraft(
      woodworkCategory: matchedCat,
      widthInches: (raw['width_inches'] ?? '').toString(),
      heightInches: (raw['height_inches'] ?? '').toString(),
      frameSection: pick((raw['frame_section'] ?? '').toString(), 'frame_sections'),
      doorThickness: pick((raw['door_thickness'] ?? '').toString(), 'door_thicknesses'),
      leafType: pick((raw['leaf_type'] ?? '').toString(), 'leaf_types'),
      woodSpecies: pick((raw['wood_species'] ?? '').toString(), 'wood_species'),
      polishShade: pick((raw['polish_shade'] ?? '').toString(), 'polish_shades'),
      carvingPattern: (raw['carving_pattern'] ?? '').toString(),
      hardware: (raw['hardware'] ?? '').toString(),
      quantity: raw['quantity'] == null ? 0 : (int.tryParse('${raw['quantity']}') ?? 0).clamp(0, 999),
      customNotes: (raw['custom_notes'] ?? '').toString(),
      customFieldValues: customMap,
    );
  }
}
