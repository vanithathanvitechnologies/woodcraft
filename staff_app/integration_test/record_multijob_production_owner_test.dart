import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wooden_staff_app/core/app_theme.dart';
import 'package:wooden_staff_app/screens/owner/owner_home_screen.dart';
import 'package:wooden_staff_app/screens/production/production_home_screen.dart';
import 'package:wooden_staff_app/services/api_service.dart';

const String _targetJobId = String.fromEnvironment('TARGET_JOB_ID', defaultValue: 'SUW-2026-0008');

Future<void> hold(WidgetTester tester, double seconds) async {
  final sw = Stopwatch()..start();
  final targetMs = (seconds * 1000).round();
  while (sw.elapsedMilliseconds < targetMs) {
    await tester.pump(const Duration(milliseconds: 50));
    await Future<void>.delayed(const Duration(milliseconds: 30));
  }
}

Future<void> smoothScroll(WidgetTester tester, Finder scrollable, double dy, {int steps = 8}) async {
  final stepDy = dy / steps;
  for (var i = 0; i < steps; i++) {
    await tester.drag(scrollable, Offset(0, stepDy), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 40));
    await Future<void>.delayed(const Duration(milliseconds: 25));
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

  testWidgets('Record Multi-Job Production & Owner Walkthrough', (WidgetTester tester) async {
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

    // Wait for Production New queue to load
    for (var i = 0; i < 20; i++) {
      await hold(tester, 0.5);
      if (find.textContaining('SUW-').evaluate().isNotEmpty) break;
    }
    await hold(tester, 1.0);

    // ignore: avoid_print
    print('>>>REC_START<<<');
    await hold(tester, 1.0);
    final sw = Stopwatch()..start();

    void mark(String label) {
      // ignore: avoid_print
      print('>>>CH|${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)}|$label<<<');
    }

    // Chapter 1: Production App — Workshop New Queue & Open SUW-2026-0008 (Customer Protected)
    mark('1. Production App — Workshop New Queue & Open $_targetJobId (Customer Protected)');
    await hold(tester, 2.0);

    // Scroll New queue gently if SUW-2026-0008 isn't visible yet
    final queueList = find.byType(ListView);
    for (var s = 0; s < 5; s++) {
      if (find.textContaining(_targetJobId).evaluate().isNotEmpty) break;
      if (queueList.evaluate().isNotEmpty) {
        await smoothScroll(tester, queueList.first, -320, steps: 6);
        await hold(tester, 0.5);
      }
    }

    Finder card = find.textContaining(_targetJobId);
    if (card.evaluate().isNotEmpty) {
      try {
        await Scrollable.ensureVisible(
          card.first.evaluate().first,
          alignment: 0.35,
          duration: Duration.zero,
        );
      } catch (_) {}
      await hold(tester, 1.0);
      await tester.tap(card.first, warnIfMissed: false);
    } else {
      // Fallback: Open via top-right Search Job by ID dialog
      final searchBtn = find.byTooltip('Search Job');
      expect(searchBtn, findsWidgets);
      await tester.tap(searchBtn.first);
      await hold(tester, 1.0);
      final field = find.byType(TextField).last;
      await tester.enterText(field, _targetJobId);
      await hold(tester, 0.7);
      await tester.tap(find.text('Open Job').last);
    }

    // Wait up to 20s for ProductionJobDetailScreen (10 jobs x 36 steps JSON) to load completely!
    for (var i = 0; i < 28; i++) {
      await hold(tester, 0.7);
      if (find.textContaining('Job $_targetJobId').evaluate().isNotEmpty &&
          find.textContaining('Order Jobs').evaluate().isNotEmpty) {
        break;
      }
    }
    expect(find.textContaining('Job $_targetJobId'), findsWidgets);
    await hold(tester, 1.8);

    // Chapter 2: View All 10 Window Jobs inside Single Order (Customer Protected • Specs Only)
    mark('2. Production Job Detail — All 10 Window Jobs & Per-Job Switcher');
    final detailList = find.byType(ListView).first;
    await smoothScroll(tester, detailList, -480, steps: 10);
    await hold(tester, 1.8);
    await smoothScroll(tester, detailList, -480, steps: 10);
    await hold(tester, 1.8);

    // Chapter 3: 31-Process Checklist — Mark First 3 Steps Done (Auto-Progress to Timber Cutting)
    mark('3. Mark 3 Processes Done — Auto-Moves Order to Stage 2 (Timber Cutting)');
    for (var tries = 0; tries < 10; tries++) {
      if (find.text('Done').evaluate().isNotEmpty) break;
      await smoothScroll(tester, detailList, -450, steps: 8);
      await hold(tester, 0.4);
    }
    await hold(tester, 1.0);

    for (var step = 0; step < 3; step++) {
      final doneBtns = find.text('Done');
      if (doneBtns.evaluate().isNotEmpty) {
        try {
          await Scrollable.ensureVisible(
            doneBtns.first.evaluate().first,
            alignment: 0.45,
            duration: Duration.zero,
          );
        } catch (_) {}
        await hold(tester, 0.25);
        await tester.tap(doneBtns.first, warnIfMissed: false);
        await hold(tester, 2.4);
      }
    }

    // Back to Production Home -> In Progress tab to show SUW-2026-0008 auto-moved!
    await safeBack(tester);
    await hold(tester, 1.8);

    mark('4. Production App — $_targetJobId Auto-Moved to In Progress Queue');
    final inProgTab = find.text('In Progress');
    if (inProgTab.evaluate().isNotEmpty) {
      await tester.tap(inProgTab.first, warnIfMissed: false);
      await hold(tester, 3.2);
    }

    // Switch seamlessly to Owner App to inspect the same 10-Job Order live!
    mark('5. Owner App — Dashboard & Live Multi-Job Order Card (திருமதி. திவ்யா)');
    await ApiService.instance.login('owner@wooden.com', '123456');
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'WoodCraft Owner',
        theme: AppTheme.lightTheme,
        home: const OwnerHomeScreen(),
      ),
    );
    await hold(tester, 4.2);

    // Open Owner Orders tab -> tap திருமதி. திவ்யா card -> inspect 10 jobs + live progress!
    mark('6. Owner App — Orders & Multi-Job Order Detail (10 Jobs • 13 Nos)');
    final ordersTab = find.text('Orders');
    if (ordersTab.evaluate().isNotEmpty) {
      await tester.tap(ordersTab.last, warnIfMissed: false);
      await hold(tester, 2.8);
    }

    Finder ownerCard = find.textContaining(_targetJobId);
    if (ownerCard.evaluate().isEmpty) ownerCard = find.textContaining('திவ்யா');
    if (ownerCard.evaluate().isNotEmpty) {
      await tester.tap(ownerCard.first, warnIfMissed: false);
      await hold(tester, 2.4);
      final sheetList = find.byType(ListView).last;
      await smoothScroll(tester, sheetList, -440, steps: 10);
      await hold(tester, 2.2);
      await smoothScroll(tester, sheetList, -440, steps: 10);
      await hold(tester, 2.0);
      await safeBack(tester);
      await hold(tester, 0.9);
    }

    // Owner Live Production Track tab
    mark('7. Owner App — Live Production Track (3/31 Steps Done & Job-Wise Table)');
    final trackTab = find.text('Track');
    if (trackTab.evaluate().isNotEmpty) {
      await tester.tap(trackTab.last, warnIfMissed: false);
      await hold(tester, 3.8);
    }

    // ignore: avoid_print
    print('>>>REC_STOP<<<');
    await hold(tester, 1.2);
  });
}
