import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wooden_staff_app/core/app_theme.dart';
import 'package:wooden_staff_app/screens/owner/owner_home_screen.dart';
import 'package:wooden_staff_app/services/api_service.dart';

Future<void> hold(WidgetTester tester, double seconds) async {
  final sw = Stopwatch()..start();
  final targetMs = (seconds * 1000).round();
  while (sw.elapsedMilliseconds < targetMs) {
    await tester.pump(const Duration(milliseconds: 50));
    await Future<void>.delayed(const Duration(milliseconds: 35));
  }
}

Future<void> smoothScroll(WidgetTester tester, Finder scrollable, double dy, {int steps = 6}) async {
  final stepDy = dy / steps;
  for (var i = 0; i < steps; i++) {
    await tester.drag(scrollable, Offset(0, stepDy));
    await tester.pump(const Duration(milliseconds: 40));
    await Future<void>.delayed(const Duration(milliseconds: 30));
  }
}

Future<void> safeBack(WidgetTester tester) async {
  final navFinder = find.byType(Navigator);
  if (navFinder.evaluate().isNotEmpty) {
    final nav = tester.state<NavigatorState>(navFinder.last);
    if (nav.canPop()) {
      nav.pop();
      await hold(tester, 0.8);
      return;
    }
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Record Owner App Full Flow Walkthrough', (WidgetTester tester) async {
    await ApiService.instance.init();
    await ApiService.instance.login('owner@wooden.com', '123456');

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'WoodCraft Owner',
        theme: AppTheme.lightTheme,
        home: const OwnerHomeScreen(),
      ),
    );

    await hold(tester, 4.5);

    // ignore: avoid_print
    print('>>>REC_START<<<');
    await hold(tester, 1.5);
    final sw = Stopwatch()..start();

    void mark(String label) {
      // ignore: avoid_print
      print('>>>CH|${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)}|$label<<<');
    }

    // Chapter 1: Owner Dashboard (4-Col Soft-Tinted KPI Strip + Pending Order Card above the fold)
    mark('1. Owner Dashboard — 4-Col KPI Strip & Pending Order Card');
    await hold(tester, 5.0);

    // Chapter 2: Order Detail, Red Alert, Process Dates & PDF Print
    mark('2. Order Detail Sheet, Red Alert & PDF Print');
    var orderCard = find.textContaining('#SUW-');
    if (orderCard.evaluate().isEmpty) {
      orderCard = find.textContaining('Steps ');
    }
    if (orderCard.evaluate().isNotEmpty) {
      await tester.tap(orderCard.first);
      await hold(tester, 3.2);
      final sheetList = find.byType(ListView).last;
      await smoothScroll(tester, sheetList, -420, steps: 12);
      await hold(tester, 2.8);
      await safeBack(tester);
      await hold(tester, 1.2);
    }

    // Chapter 3: Orders Tab (Live Filter Counts, Soft-Blue Search & 2x2 Grid)
    mark('3. Orders & Search — Live Filter Counts & 2x2 Card Grid');
    await tester.tap(find.text('Orders').last);
    await hold(tester, 3.5);
    final redPill = find.textContaining('Red Alert (');
    if (redPill.evaluate().isNotEmpty) {
      await tester.tap(redPill.first);
      await hold(tester, 2.0);
    }
    final allPill = find.textContaining('All Orders (');
    if (allPill.evaluate().isNotEmpty) {
      await tester.tap(allPill.first);
      await hold(tester, 2.5);
    }

    // Chapter 4: Live Production Tracking (Counts, Door Thumbnail & Blue Progress Bar)
    mark('4. Live Production Tracking — Counts, Door Preview & Blue Bar');
    await tester.tap(find.text('Track').last);
    await hold(tester, 3.8);

    // Chapter 5: Live Production Status Sheet
    mark('5. Live Production Status & Workshop Photos Sheet');
    var trackCard = find.textContaining('SUW-');
    if (trackCard.evaluate().isEmpty) {
      trackCard = find.textContaining('Process ');
    }
    if (trackCard.evaluate().isNotEmpty) {
      await tester.tap(trackCard.first);
      await hold(tester, 3.2);
      await safeBack(tester);
      await hold(tester, 1.2);
    }

    // Chapter 6: Reports & History (Single-Row 4-Metric Strip + Blue Bars + Order Table Excel)
    mark('6. Reports & History — 4-Metric Strip & Order Table Excel');
    await tester.tap(find.text('Reports').last);
    await hold(tester, 3.8);
    var woodRow = find.text('Burma Teak');
    if (woodRow.evaluate().isEmpty) {
      woodRow = find.text('Nilambur Teak');
    }
    if (woodRow.evaluate().isNotEmpty) {
      await tester.tap(woodRow.first);
      await hold(tester, 2.5);
      await safeBack(tester);
      await hold(tester, 1.0);
    }
    final excelTab = find.text('Order Table & Excel');
    if (excelTab.evaluate().isNotEmpty) {
      await tester.tap(excelTab.first);
      await hold(tester, 3.0);
    }

    // Chapter 7: Role Management (Soft Color Badges & Royal-Blue + Add Staff)
    mark('7. Role Management — Soft Role Badges & Add Staff');
    await tester.tap(find.text('Roles').last);
    await hold(tester, 3.5);
    final addStaffBtn = find.text('Add Staff');
    if (addStaffBtn.evaluate().isNotEmpty) {
      await tester.tap(addStaffBtn.first);
      await hold(tester, 2.2);
      final cancelBtn = find.text('Cancel');
      if (cancelBtn.evaluate().isNotEmpty) {
        await tester.tap(cancelBtn.first);
        await hold(tester, 1.0);
      }
    }

    // Chapter 8: Alerts & Notifications
    mark('8. Alerts & Notifications (30s Auto-Refresh)');
    final notifBtn = find.byTooltip('Notifications');
    if (notifBtn.evaluate().isNotEmpty) {
      await tester.tap(notifBtn.first);
      await hold(tester, 3.8);
      await safeBack(tester);
      await hold(tester, 1.0);
    }

    // ignore: avoid_print
    print('>>>REC_STOP<<<');
    await hold(tester, 1.5);
  });
}
