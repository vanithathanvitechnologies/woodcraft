import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wooden_staff_app/widgets/job_wise_status_table.dart';

void main() {
  testWidgets('renders job-wise pending and last update table rows', (tester) async {
    final order = {
      'id': 4,
      'job_id': 'SUW-2026-0004',
      'woodwork_category': 'Door + Wood Frames + Hard Wood',
      'last_progress_at': '2026-12-11 16:42:00',
      'jobs': [
        {
          'id': 11,
          'job_index': 1,
          'woodwork_category': 'Door',
          'width_inches': 42,
          'height_inches': 84,
          'quantity': 1,
          'wood_species': 'Burma Teak',
          'total_steps': 31,
          'done_steps': 2,
          'pending_steps': 29,
          'next_pending_step': '#8 Raw Material Received Date',
          'last_update_step': '#7 Raw Material Collection Date',
          'last_update_status': 'Done',
          'last_update_at': '2026-12-11 16:42:00',
        },
        {
          'id': 12,
          'job_index': 2,
          'woodwork_category': 'Wood Frames',
          'width_inches': 36,
          'height_inches': 84,
          'quantity': 2,
          'wood_species': 'Burma Teak',
          'total_steps': 31,
          'done_steps': 0,
          'pending_steps': 31,
          'next_pending_step': '#6 Design Confirmation Date',
          'last_update_step': null,
          'last_update_status': 'Pending',
          'last_update_at': '2026-12-11 15:10:00',
        },
      ],
    };

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JobWiseStatusTable(order: order),
        ),
      ),
    );

    expect(find.text('Job'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Last Update'), findsOneWidget);
    expect(find.text('Job 1 • Door'), findsOneWidget);
    expect(find.text('Job 2 • Wood Frames'), findsOneWidget);
    expect(find.text('29 Pending (2/31)'), findsOneWidget);
    expect(find.text('31 Pending (0/31)'), findsOneWidget);
    expect(find.text('#7 Raw Material Collection Date (Done)'), findsOneWidget);
    expect(find.text('Pending start'), findsOneWidget);
  });
}
