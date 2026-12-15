import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wooden_staff_app/core/app_theme.dart';
import 'package:wooden_staff_app/screens/sales/sales_home_screen.dart';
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
    await tester.drag(scrollable, Offset(0, stepDy), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 40));
    await Future<void>.delayed(const Duration(milliseconds: 30));
  }
}

Future<void> selectDropdownByKeyPrefix(WidgetTester tester, String prefix, String optionText) async {
  final finder = find.byWidgetPredicate(
    (w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith(prefix),
  );
  if (finder.evaluate().isEmpty) return;
  try {
    await Scrollable.ensureVisible(
      finder.first.evaluate().first,
      alignment: 0.45,
      duration: Duration.zero,
    );
  } catch (_) {
    await tester.ensureVisible(finder.first);
  }
  await hold(tester, 0.4);
  await tester.tap(finder.first, warnIfMissed: false);
  await hold(tester, 0.7);
  final opts = find.text(optionText);
  if (opts.evaluate().isNotEmpty) {
    await tester.tap(opts.last, warnIfMissed: false);
    await hold(tester, 0.5);
  }
}

Future<void> enterByLabel(WidgetTester tester, String labelContains, String text) async {
  final finder = find.byWidgetPredicate((w) {
    if (w is! TextField) return false;
    final dec = w.decoration;
    if (dec == null) return false;
    if (dec.labelText != null && dec.labelText!.toLowerCase().contains(labelContains.toLowerCase())) {
      return true;
    }
    if (dec.label is Text) {
      final t = dec.label as Text;
      final s = t.data ?? t.textSpan?.toPlainText() ?? '';
      return s.toLowerCase().contains(labelContains.toLowerCase());
    }
    return false;
  });
  if (finder.evaluate().isEmpty) return;
  try {
    await Scrollable.ensureVisible(
      finder.first.evaluate().first,
      alignment: 0.45,
      duration: Duration.zero,
    );
  } catch (_) {
    await tester.ensureVisible(finder.first);
  }
  await hold(tester, 0.3);
  await tester.tap(finder.first, warnIfMissed: false);
  await hold(tester, 0.2);
  await tester.enterText(finder.first, text);
  await hold(tester, 0.4);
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

  testWidgets('Record Sales Team Full Flow Walkthrough', (WidgetTester tester) async {
    await ApiService.instance.init();
    await ApiService.instance.login('sales@wooden.com', '123456');

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'WoodCraft Staff',
        theme: AppTheme.lightTheme,
        home: const SalesHomeScreen(),
      ),
    );

    // Wait for catalog & images to load before starting screenrecord
    await hold(tester, 5.0);

    // Signal host script to start adb screenrecord
    // ignore: avoid_print
    print('>>>REC_START<<<');
    await hold(tester, 1.5);
    final sw = Stopwatch()..start();

    void mark(String label) {
      // ignore: avoid_print
      print('>>>CH|${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)}|$label<<<');
    }

    // Chapter 1: Clean Catalog Grid (TRENDING below image, clean titles, Customize in AI Mix)
    mark('1. Clean Catalog Grid & Customize in AI Mix');
    await hold(tester, 3.0);
    final gridScroll = find.byType(GridView).first;
    if (gridScroll.evaluate().isNotEmpty) {
      await smoothScroll(tester, gridScroll, -260, steps: 10);
      await hold(tester, 1.8);
      await smoothScroll(tester, gridScroll, 260, steps: 10);
      await hold(tester, 1.2);
    }

    // Tap "Customize in AI Mix" on first card
    final customizeBtn = find.text('Customize in AI Mix');
    expect(customizeBtn, findsWidgets);
    await tester.tap(customizeBtn.first);
    await hold(tester, 3.5);

    // Chapter 2: AI Design Combiner + Import Job Sheet & Quick Bulk Multi-Job Table
    mark('2. AI Mix — Import Job Sheet & Quick Bulk Multi-Job Table');
    await hold(tester, 1.8);
    // Briefly preview Quick Bulk Table multi-job entry modal
    final bulkBtn = find.text('Quick Bulk Table');
    if (bulkBtn.evaluate().isNotEmpty) {
      await tester.tap(bulkBtn.first);
      await hold(tester, 2.8);
      await safeBack(tester);
      await hold(tester, 1.0);
    }
    // Briefly preview Import Job Sheet (Tamil/English AI OCR) modal
    final importBtn = find.text('Import Job Sheet');
    if (importBtn.evaluate().isNotEmpty) {
      await tester.tap(importBtn.first);
      await hold(tester, 2.6);
      await safeBack(tester);
      await hold(tester, 1.0);
    }
    // Select 2nd design in horizontal catalog strip (tap its title text so we never hit the zoom icon!)
    final lvCount = find.byType(ListView).evaluate().length;
    if (lvCount >= 3) {
      final cardTitles = find.descendant(
        of: find.byType(ListView).at(2),
        matching: find.byWidgetPredicate((w) => w is Text && (w.data ?? '').length > 3),
      );
      if (cardTitles.evaluate().length >= 2) {
        await tester.tap(cardTitles.at(1), warnIfMissed: false);
        await hold(tester, 2.0);
      }
    }

    // Scroll down to Woodwork Specifications
    final mainList = find.byType(ListView).first;
    mark('3. Woodwork Specifications & AI Door Generate');
    await smoothScroll(tester, mainList, -420, steps: 12);
    await hold(tester, 1.0);

    await selectDropdownByKeyPrefix(tester, 'cat_', 'Door');
    await enterByLabel(tester, 'width', '42');
    await enterByLabel(tester, 'height', '84');
    await smoothScroll(tester, mainList, -260, steps: 8);
    await selectDropdownByKeyPrefix(tester, 'frame_', '5 x 3.5 inch');
    await selectDropdownByKeyPrefix(tester, 'thick_', '1.75 inch (45mm)');
    await selectDropdownByKeyPrefix(tester, 'leaf_', 'Double Leaf');
    await selectDropdownByKeyPrefix(tester, 'wood_', 'Burma Teak');
    await selectDropdownByKeyPrefix(tester, 'polish_', 'Natural Teak Matte');
    await enterByLabel(tester, 'qty', '1');
    await hold(tester, 1.0);

    // Tap Generate Unified Door Design
    final genBtn = find.textContaining('Generate Unified');
    if (genBtn.evaluate().isNotEmpty) {
      try {
        await Scrollable.ensureVisible(genBtn.first.evaluate().first, alignment: 0.45, duration: Duration.zero);
      } catch (_) {
        await tester.ensureVisible(genBtn.first);
      }
      await hold(tester, 0.5);
      await tester.tap(genBtn.first, warnIfMissed: false);
      // Wait for real AI door generation response
      for (var i = 0; i < 35; i++) {
        await hold(tester, 1.0);
        if (find.text('Regenerate Preview').evaluate().isNotEmpty) {
          break;
        }
      }
    }

    // Chapter 4: AI Final Combined Output & Style Source Guide
    mark('4. AI Final Combined Output & Style Source Guide');
    await smoothScroll(tester, mainList, -460, steps: 14);
    await hold(tester, 3.0);
    await smoothScroll(tester, mainList, -380, steps: 12);
    await hold(tester, 2.5);

    // Chapter 5: Fill Customer & Production Details & Submit Order
    mark('5. Customer Details, Production Assignment & Submit Order');
    await smoothScroll(tester, mainList, -480, steps: 14);
    await hold(tester, 0.8);
    await enterByLabel(tester, 'customer name', 'Ramesh');
    await enterByLabel(tester, 'customer mobile', '9876543210');
    await enterByLabel(tester, 'delivery address', '12, Anna Nagar, Madurai');
    await smoothScroll(tester, mainList, -360, steps: 10);
    await hold(tester, 0.5);

    // Select Production Team Member
    final prodDrop = find.byWidgetPredicate(
      (w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('prod_member_'),
    );
    if (prodDrop.evaluate().isNotEmpty) {
      try {
        await Scrollable.ensureVisible(
          prodDrop.first.evaluate().first,
          alignment: 0.45,
          duration: Duration.zero,
        );
      } catch (_) {
        await tester.ensureVisible(prodDrop.first);
      }
      await hold(tester, 0.3);
      await tester.tap(prodDrop.first, warnIfMissed: false);
      await hold(tester, 0.7);
      final prodOpt = find.textContaining('Production Team');
      if (prodOpt.evaluate().isNotEmpty) {
        await tester.tap(prodOpt.last, warnIfMissed: false);
        await hold(tester, 0.5);
      }
    }

    await enterByLabel(tester, 'production place', 'Bay 1');
    await selectDropdownByKeyPrefix(tester, 'pri_', 'High');
    await hold(tester, 1.2);

    // Submit Order -> Confirm Dialog -> Done -> Saved Dialog!
    final submitBtn = find.textContaining('Submit Order');
    expect(submitBtn, findsWidgets);
    try {
      await Scrollable.ensureVisible(submitBtn.first.evaluate().first, alignment: 0.45, duration: Duration.zero);
    } catch (_) {
      await tester.ensureVisible(submitBtn.first);
    }
    await hold(tester, 0.5);
    await tester.tap(submitBtn.first, warnIfMissed: false);
    await hold(tester, 1.8);

    // Confirm Order Submission dialog -> Tap Done
    final confirmDone = find.text('Done');
    if (confirmDone.evaluate().isNotEmpty) {
      await tester.tap(confirmDone.last);
      await hold(tester, 4.0);
    }

    // Chapter 6: Order Saved Dialog -> Preview Customer Copy PDF & Workshop Sheet PDF
    mark('6. Order Saved & Customer Copy PDF Preview');
    final custCopyBtn = find.text('Customer Copy');
    if (custCopyBtn.evaluate().isNotEmpty) {
      await tester.tap(custCopyBtn.last);
      await hold(tester, 4.5);
      await safeBack(tester);
      await hold(tester, 1.2);
    }

    mark('7. Workshop Sheet PDF Preview (Customer Protected)');
    final workshopBtn = find.text('Workshop Sheet');
    if (workshopBtn.evaluate().isNotEmpty) {
      await tester.tap(workshopBtn.last);
      await hold(tester, 4.5);
      await safeBack(tester);
      await hold(tester, 1.2);
    }

    // Dismiss Order Saved dialog
    final closeSaved = find.text('Done');
    if (closeSaved.evaluate().isNotEmpty) {
      await tester.tap(closeSaved.last);
      await hold(tester, 1.2);
    }

    // Chapter 8: Orders Tab (Live Filter Counts & 2x2 Card Grid)
    mark('8. My Orders — Live Filter Counts & 2x2 Card Grid');
    await tester.tap(find.text('Orders').last);
    await hold(tester, 3.5);
    final orderCard = find.text('Ramesh');
    if (orderCard.evaluate().isNotEmpty) {
      await tester.tap(orderCard.first);
      await hold(tester, 2.8);
      await safeBack(tester);
      await hold(tester, 1.0);
    }

    // Chapter 9: Live Production Track Tab
    mark('9. Live Production Track & WhatsApp Notify');
    await tester.tap(find.text('Track').last);
    await hold(tester, 3.8);

    // Signal host script to stop recording
    // ignore: avoid_print
    print('>>>REC_STOP<<<');
    await hold(tester, 1.5);
  });
}
