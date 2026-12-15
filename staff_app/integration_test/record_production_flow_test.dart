import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wooden_staff_app/core/app_theme.dart';
import 'package:wooden_staff_app/screens/production/production_home_screen.dart';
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

  testWidgets('Record Production Team Full Flow Walkthrough', (WidgetTester tester) async {
    await ApiService.instance.init();
    await ApiService.instance.login('production@wooden.com', '123456');

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'WoodCraft Production',
        theme: AppTheme.lightTheme,
        home: const ProductionHomeScreen(),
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

    // Chapter 1: Workshop Job Queue (New)
    mark('1. Workshop Job Queue (New — Door Specs Only)');
    await hold(tester, 3.5);

    // Open first job card (SUW-...)
    final jobCard = find.textContaining('SUW-');
    if (jobCard.evaluate().isNotEmpty) {
      await tester.tap(jobCard.first);
      await hold(tester, 3.5);

      // Chapter 2: Job Detail, Red Alert & Marking Processes Done
      mark('2. Job Detail, 9 PM Red Alert & Mark Process Done');
      final detailList = find.byType(ListView).first;
      await hold(tester, 2.5);

      // Scroll slightly to 31-Process Checklist Table and mark first 3 processes Done!
      await smoothScroll(tester, detailList, -320, steps: 10);
      await hold(tester, 1.5);

      mark('3. 31-Process Checklist — One-Tap Done (Stage Auto-Progress)');
      for (var step = 0; step < 3; step++) {
        final doneBtns = find.text('Done');
        if (doneBtns.evaluate().isNotEmpty) {
          await tester.ensureVisible(doneBtns.first);
          await hold(tester, 0.3);
          await tester.tap(doneBtns.first);
          await hold(tester, 2.2);
        }
      }

      // Chapter 4: AI Door Design & Technical Specifications
      mark('4. AI Door Design, Pictorial Guide & Technical Specs');
      await smoothScroll(tester, detailList, -650, steps: 14);
      await hold(tester, 2.8);
      await smoothScroll(tester, detailList, -550, steps: 12);
      await hold(tester, 2.5);

      // Chapter 5: Workshop Progress Photos section
      mark('5. Workshop Progress Photos & Technical Reprint');
      await smoothScroll(tester, detailList, -550, steps: 12);
      await hold(tester, 2.5);

      // Back to ProductionHomeScreen
      await safeBack(tester);
      await hold(tester, 2.2);
    }

    // Chapter 6: In Progress & Red Alert Queues
    mark('6. In Progress & Red Alert Queues');
    final inProgTab = find.text('In Progress');
    if (inProgTab.evaluate().isNotEmpty) {
      await tester.tap(inProgTab.first);
      await hold(tester, 3.5);
    }
    final redTab = find.textContaining('Red Alert');
    if (redTab.evaluate().isNotEmpty) {
      await tester.tap(redTab.first);
      await hold(tester, 2.8);
    }

    // Chapter 7: Production Reports Tab (Door Specs Order Table & Excel)
    mark('7. Production Reports — Door Specs Table & Excel Export');
    final reportsTab = find.text('Reports');
    if (reportsTab.evaluate().isNotEmpty) {
      await tester.tap(reportsTab.first);
      await hold(tester, 3.8);
    }

    // Chapter 8: Search Job by ID & Production Notifications
    mark('8. Search Job by ID & Production Notifications');
    final searchBtn = find.byTooltip('Search Job');
    if (searchBtn.evaluate().isNotEmpty) {
      await tester.tap(searchBtn.first);
      await hold(tester, 1.5);
      final cancelBtn = find.text('Cancel');
      if (cancelBtn.evaluate().isNotEmpty) {
        await tester.tap(cancelBtn.first);
        await hold(tester, 1.0);
      }
    }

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
