import 'package:flutter_test/flutter_test.dart';
import 'package:wooden_staff_app/screens/sales/order_form_helpers.dart';

void main() {
  test('maps Admin Master Settings field flags to form field properties', () {
    final fields = OrderFormHelpers.parseOrderFormFields([
      {
        'field_key': 'required_custom',
        'label': 'Required Custom',
        'field_type': 'text',
        'is_required': true,
        'is_active': true,
        'is_system': false,
        'scope': 'order',
        'sort_order': 4,
      },
      {
        'field_key': 'inactive_custom',
        'label': 'Inactive Custom',
        'field_type': 'select',
        'options_key': 'custom_values',
        'is_required': false,
        'is_active': false,
        'is_system': false,
        'scope': 'job',
        'sort_order': 5,
      },
    ]);

    expect(fields[0]['required'], isTrue);
    expect(fields[0]['enabled'], isTrue);
    expect(fields[0]['section'], 'order');
    expect(fields[0]['display_order'], 4);
    expect(fields[1]['required'], isFalse);
    expect(fields[1]['enabled'], isFalse);
    expect(fields[1]['section'], 'job');
    expect(fields[1]['select_key'], 'custom_values');
  });

  test('leaves missing extracted specifications empty for user selection', () {
    final draft = OrderJobDraft.fromExtracted(
      {},
      selectMasters: OrderFormHelpers.defaultSelectMasters(),
      categories: ['Door'],
    );

    expect(draft.woodworkCategory, isEmpty);
    expect(draft.widthInches, isEmpty);
    expect(draft.heightInches, isEmpty);
    expect(draft.frameSection, isEmpty);
    expect(draft.quantity, 0);
  });

  test('preserves Window category, Sealer polish, and multi-job quantities on import', () {
    final draft = OrderJobDraft.fromExtracted(
      {
        'woodwork_category': 'Window',
        'width_inches': 60,
        'height_inches': 72,
        'frame_section': '4 x 3 inch',
        'wood_species': 'Burma Teak',
        'polish_shade': 'Sealer',
        'quantity': 2,
        'custom_notes': 'Window + Shutter (4-part)',
      },
      selectMasters: OrderFormHelpers.defaultSelectMasters(),
      categories: ['Door', 'Wood Frames'],
    );

    expect(draft.woodworkCategory, 'Window');
    expect(draft.widthInches, '60');
    expect(draft.heightInches, '72');
    expect(draft.frameSection, '4 x 3 inch');
    expect(draft.woodSpecies, 'Burma Teak');
    expect(draft.polishShade, 'Sealer');
    expect(draft.quantity, 2);
  });

  test('hides disabled leaf_type from payload and summary while preserving new custom labels', () {
    final fields = OrderFormHelpers.parseOrderFormFields([
      {
        'field_key': 'wood_species',
        'label': 'Timber Type',
        'field_type': 'select',
        'options_key': 'wood_species',
        'is_required': true,
        'is_active': true,
        'is_system': true,
        'scope': 'job',
        'show_in_workshop': true,
        'sort_order': 1,
      },
      {
        'field_key': 'leaf_type',
        'label': 'Leaf Type',
        'field_type': 'select',
        'options_key': 'leaf_types',
        'is_required': true,
        'is_active': false,
        'is_system': true,
        'scope': 'job',
        'show_in_workshop': true,
        'sort_order': 2,
      },
      {
        'field_key': 'custom_glass_type_1234',
        'label': 'Glass Type',
        'field_type': 'select',
        'options_key': '',
        'options': ['Clear Glass', 'Frosted Glass'],
        'is_required': false,
        'is_active': true,
        'is_system': false,
        'scope': 'job',
        'show_in_workshop': true,
        'sort_order': 3,
      },
    ]);

    expect(OrderFormHelpers.isFieldEnabled(fields, 'leaf_type'), isFalse);
    expect(OrderFormHelpers.isFieldVisibleInWorkshop(fields, 'leaf_type'), isFalse);
    expect(OrderFormHelpers.fieldLabel(fields, 'wood_species', 'Wood Species'), 'Timber Type');

    final customField = OrderFormHelpers.findField(fields, 'custom_glass_type_1234');
    expect(customField, isNotNull);
    expect(customField!['is_custom'], isTrue);
    expect(
      OrderFormHelpers.resolveSelectOptions(customField, OrderFormHelpers.defaultSelectMasters(), const ['Door']),
      ['Clear Glass', 'Frosted Glass'],
    );

    final draft = OrderJobDraft(
      woodworkCategory: 'Door',
      widthInches: '42',
      heightInches: '84',
      frameSection: '5 x 3 inch',
      doorThickness: '1.75 inch (45mm)',
      leafType: 'Double Leaf',
      woodSpecies: 'Burma Teak',
      polishShade: 'Natural Teak Matte',
      carvingPattern: '',
      hardware: '',
      quantity: 1,
      customNotes: '',
      customFieldValues: {'custom_glass_type_1234': 'Frosted Glass'},
    );

    final payload = draft.toPayload(fields);
    expect(payload['leaf_type'], isEmpty);
    expect(payload['wood_species'], 'Burma Teak');
    final customList = payload['custom_fields'] as List;
    expect(customList.length, 1);
    expect(customList.first['label'], 'Glass Type');
    expect(customList.first['value'], 'Frosted Glass');

    final summary = OrderFormHelpers.buildJobSpecSummary(
      {
        'wood_species': 'Burma Teak',
        'leaf_type': 'Double Leaf',
        'polish_shade': 'Natural Teak Matte',
      },
      fieldConfigs: fields,
    );
    expect(summary, isNot(contains('Double Leaf')));
    expect(summary, contains('Burma Teak'));
  });
}
