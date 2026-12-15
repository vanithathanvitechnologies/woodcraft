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
}
