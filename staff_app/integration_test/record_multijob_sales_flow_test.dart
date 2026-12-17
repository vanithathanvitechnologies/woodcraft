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
    await Future<void>.delayed(const Duration(milliseconds: 25));
  }
}

Future<void> smoothScroll(WidgetTester tester, Finder scrollable, double dy, {int steps = 8}) async {
  final stepDy = dy / steps;
  for (var i = 0; i < steps; i++) {
    await tester.drag(scrollable, Offset(0, stepDy), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 35));
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

Future<void> ensureAndTap(WidgetTester tester, Finder finder, {double afterSec = 0.35}) async {
  if (finder.evaluate().isEmpty) return;
  try {
    await Scrollable.ensureVisible(
      finder.first.evaluate().first,
      alignment: 0.42,
      duration: Duration.zero,
    );
  } catch (_) {
    try {
      await tester.ensureVisible(finder.first);
    } catch (_) {}
  }
  await hold(tester, 0.15);
  await tester.tap(finder.first, warnIfMissed: false);
  await hold(tester, afterSec);
}

Future<void> enterByLabel(WidgetTester tester, String labelContains, String text, {double afterSec = 0.2}) async {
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
      finder.last.evaluate().first,
      alignment: 0.42,
      duration: Duration.zero,
    );
  } catch (_) {
    try {
      await tester.ensureVisible(finder.last);
    } catch (_) {}
  }
  await hold(tester, 0.1);
  await tester.tap(finder.last, warnIfMissed: false);
  await hold(tester, 0.08);
  await tester.enterText(finder.last, text);
  await hold(tester, afterSec);
}

Future<void> enterByKey(WidgetTester tester, String keyVal, String text, {double afterSec = 0.05}) async {
  final finder = find.byKey(ValueKey(keyVal));
  if (finder.evaluate().isEmpty) return;
  try {
    await Scrollable.ensureVisible(
      finder.first.evaluate().first,
      alignment: 0.48,
      duration: Duration.zero,
    );
  } catch (_) {
    try {
      await tester.ensureVisible(finder.first);
    } catch (_) {}
  }
  await tester.pump(const Duration(milliseconds: 25));
  await tester.enterText(finder.first, text);
  await tester.pump(const Duration(milliseconds: 45));
  if (afterSec > 0.05) {
    await hold(tester, afterSec);
  }
}

Future<void> selectDropdownByKeyPrefix(WidgetTester tester, String prefix, String optionText) async {
  final finder = find.byWidgetPredicate(
    (w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith(prefix),
  );
  if (finder.evaluate().isEmpty) return;
  try {
    await Scrollable.ensureVisible(
      finder.last.evaluate().first,
      alignment: 0.42,
      duration: Duration.zero,
    );
  } catch (_) {
    try {
      await tester.ensureVisible(finder.last);
    } catch (_) {}
  }
  await hold(tester, 0.18);
  await tester.tap(finder.last, warnIfMissed: false);
  await hold(tester, 0.45);
  final opts = find.text(optionText);
  if (opts.evaluate().isNotEmpty) {
    await tester.tap(opts.last, warnIfMissed: false);
    await hold(tester, 0.25);
  }
}

Future<void> safeBack(WidgetTester tester) async {
  final navFinder = find.byType(Navigator);
  if (navFinder.evaluate().isNotEmpty) {
    final nav = tester.state<NavigatorState>(navFinder.last);
    if (nav.canPop()) {
      nav.pop();
      await hold(tester, 0.65);
      return;
    }
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Record Multi-Job Handwritten Sheet Order Placement (Sales App)', (WidgetTester tester) async {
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

    // Wait for catalog & API metadata to load cleanly
    await hold(tester, 4.0);

    // Start screen recording
    // ignore: avoid_print
    print('>>>REC_START<<<');
    await hold(tester, 1.0);
    final sw = Stopwatch()..start();

    void mark(String label) {
      // ignore: avoid_print
      print('>>>CH|${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)}|$label<<<');
    }

    // Chapter 1: Sales Home -> AI Mix -> Import Job Sheet
    mark('1. Sales App — Open AI Mix & Import Handwritten Job Sheet');
    await hold(tester, 1.2);
    await tester.tap(find.text('AI Mix').last);
    // Wait for AI Mix catalog & production team list to finish loading cleanly
    for (var i = 0; i < 16; i++) {
      await hold(tester, 0.4);
      if (find.textContaining('Door (').evaluate().isNotEmpty) break;
    }
    await hold(tester, 0.8);

    final importBtn = find.text('Import Job Sheet');
    expect(importBtn, findsWidgets);
    await tester.tap(importBtn.first);
    await hold(tester, 1.4);

    // Chapter 2: Pick Attached Handwritten Tamil Job Sheet from Gallery
    mark('2. Attach Handwritten Tamil Job Sheet Photo (CHR1-107)');
    final galleryBtn = find.text('Gallery');
    expect(galleryBtn, findsWidgets);
    // Signal host script to select the handwritten job sheet photo in Android Photo Picker
    // ignore: avoid_print
    print('>>>PICK_GALLERY_PHOTO<<<');
    await tester.tap(galleryBtn.first);

    // Wait for picker return + server upload completion
    for (var i = 0; i < 35; i++) {
      await hold(tester, 0.7);
      if (find.text('Uploaded Job Sheet Attached').evaluate().isNotEmpty) {
        break;
      }
    }
    expect(find.text('Uploaded Job Sheet Attached'), findsOneWidget);
    await hold(tester, 1.2);

    // Chapter 3: Zoom Original Uploaded Job Sheet inside the App
    mark('3. Zoom & Verify Original Handwritten Job Sheet Attachment');
    await ensureAndTap(tester, find.text('Uploaded Job Sheet Attached'), afterSec: 2.8);
    await safeBack(tester);
    await hold(tester, 0.8);

    // Chapter 4: Fill Customer, Branch/Paper Order No & Common Specs from Sheet
    mark('4. Fill Customer (திருமதி. திவ்யா), CHR1-107 & Common Teak 4×3 Sealer');
    await enterByLabel(tester, 'Customer Name', 'திருமதி. திவ்யா');
    await enterByLabel(tester, 'Mobile', '9176259003');
    await enterByLabel(tester, 'Place / Address', 'படப்பாக்கம்');
    await enterByLabel(tester, 'Paper Order No', 'CHR1-107');
    await enterByLabel(tester, 'Production Place', 'ஏழுமலை');

    // Pick Delivery Date: 18 Dec 2026
    final delBtn = find.textContaining('Delivery Date');
    if (delBtn.evaluate().isNotEmpty) {
      await ensureAndTap(tester, delBtn, afterSec: 0.7);
      final day18 = find.text('18');
      if (day18.evaluate().isNotEmpty) {
        await tester.tap(day18.last, warnIfMissed: false);
        await hold(tester, 0.3);
      }
      final okBtn = find.text('OK');
      if (okBtn.evaluate().isNotEmpty) {
        await tester.tap(okBtn.last, warnIfMissed: false);
        await hold(tester, 0.4);
      }
    }

    // Ensure Production Team Member + Wood (Burma Teak) + Frame (4 x 3 inch) + Sealer
    await selectDropdownByKeyPrefix(tester, 'js_prod_', 'Production Team');
    await selectDropdownByKeyPrefix(tester, 'js_wood_', 'Burma Teak');
    await selectDropdownByKeyPrefix(tester, 'js_frame_', '4 x 3 inch');
    await selectDropdownByKeyPrefix(tester, 'js_polish_', 'Sealer');

    await enterByLabel(tester, 'Grill / Hardware', '12mm Grill ஏணிப்படி மாடல் (1 1/4 ஆணி)');
    await enterByLabel(
      tester,
      'Order Notes',
      'ஜன்னல் முதலில் கொடுக்கவும். Site தூரம் - ஜன்னலுக்கு ஏற்றதுபோல தட்டி அளவெடுத்து செய்யவும்.',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await hold(tester, 0.4);

    // Chapter 5: Add ALL 10 Window Jobs (Total 13 Nos) from the Handwritten Sheet!
    mark('5. Add All 10 Window Jobs (Total 13 Nos) into Single Order');
    const sheetJobs = <List<String>>[
      // [H, W, Qty, Note]
      ['72', '60', '1', 'Window + Shutter (4-part)'],
      ['72', '66', '1', 'Window + Shutter (4-part)'],
      ['70', '48', '2', 'Window + Shutter (3-part)'],
      ['48', '60', '1', 'Window + Shutter (4-part)'],
      ['48', '36', '1', 'Window + Shutter (2-part)'],
      ['72', '60', '2', 'Window + Shutter (4-part)'],
      ['70', '42', '2', 'Window + Shutter (3-part)'],
      ['70', '24', '1', 'Window + Shutter (2-part)'],
      ['72', '60', '1', 'Window + Shutter (4-part)'],
      ['74', '54', '1', 'Window + Shutter (4-part)'],
    ];

    // Row 0: change category to Window first so subsequent Add Row clicks inherit Window!
    await selectDropdownByKeyPrefix(tester, 'js_row_0_', 'Window');

    // Add 9 more rows cleanly in place (no scrolling bounce!)
    final addRowBtn = find.text('Add Row');
    try {
      await Scrollable.ensureVisible(
        addRowBtn.first.evaluate().first,
        alignment: 0.25,
        duration: Duration.zero,
      );
    } catch (_) {}
    await hold(tester, 0.2);
    for (var i = 0; i < 9; i++) {
      await tester.tap(addRowBtn.first, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 60));
      await Future<void>.delayed(const Duration(milliseconds: 45));
    }
    await hold(tester, 0.5);

    // Fill rows 0..9 smoothly top-to-bottom!
    for (var idx = 0; idx < sheetJobs.length; idx++) {
      await enterByKey(tester, 'js_row_h_$idx', sheetJobs[idx][0], afterSec: 0.04);
      await enterByKey(tester, 'js_row_w_$idx', sheetJobs[idx][1], afterSec: 0.04);
      await enterByKey(tester, 'js_row_qty_$idx', sheetJobs[idx][2], afterSec: 0.04);
      await enterByKey(tester, 'js_row_note_$idx', sheetJobs[idx][3], afterSec: 0.04);
    }

    FocusManager.instance.primaryFocus?.unfocus();
    await hold(tester, 0.8);

    // Scroll gently up to show all rows & "10 Jobs • 13 Nos" pill
    final modalLists = find.byType(ListView);
    if (modalLists.evaluate().isNotEmpty) {
      await smoothScroll(tester, modalLists.last, 460, steps: 8);
      await hold(tester, 1.2);
    }

    // Chapter 6: Tap "Place Order (10 Jobs • 13 Nos)" & Confirm Single Order Submission
    mark('6. Place Single Order (10 Jobs • 13 Nos) & Confirm');
    final placeBtn = find.textContaining('Place Order (10 Jobs');
    if (placeBtn.evaluate().isNotEmpty) {
      await tester.tap(placeBtn.last, warnIfMissed: false);
    } else {
      await tester.tap(find.textContaining('Place Order').last, warnIfMissed: false);
    }
    await hold(tester, 2.0);

    // Scroll confirm dialog briefly to show all 10 jobs listed under 1 order
    final confirmScroll = find.byType(SingleChildScrollView);
    if (confirmScroll.evaluate().isNotEmpty) {
      await smoothScroll(tester, confirmScroll.last, -180, steps: 6);
      await hold(tester, 1.4);
    }

    // Tap Done on Confirm Order Submission dialog -> REAL API POST /orders!
    final confirmDone = find.text('Done');
    expect(confirmDone, findsWidgets);
    await tester.tap(confirmDone.last);

    // Wait for Order Saved dialog
    String createdJobId = '';
    for (var i = 0; i < 30; i++) {
      await hold(tester, 0.6);
      final savedTitle = find.textContaining('Saved!');
      if (savedTitle.evaluate().isNotEmpty) {
        final w = tester.widget<Text>(savedTitle.first);
        final txt = w.data ?? '';
        final m = RegExp(r'([A-Z0-9]+-\d{4}-\d+)').firstMatch(txt);
        if (m != null) createdJobId = m.group(1)!;
        break;
      }
    }
    // ignore: avoid_print
    print('>>>CREATED_JOB_ID|$createdJobId<<<');
    await hold(tester, 1.8);

    // Chapter 7: Customer Copy PDF (All 10 Jobs) & Workshop Sheet PDF (Customer Protected)
    mark('7. Customer Copy PDF Preview (10 Jobs • 13 Nos)');
    final custCopyBtn = find.text('Customer Copy');
    if (custCopyBtn.evaluate().isNotEmpty) {
      await tester.tap(custCopyBtn.last);
      await hold(tester, 3.6);
      await safeBack(tester);
      await hold(tester, 0.9);
    }

    mark('8. Workshop Sheet PDF Preview (Customer Protected • 10 Jobs)');
    final workshopBtn = find.text('Workshop Sheet');
    if (workshopBtn.evaluate().isNotEmpty) {
      await tester.tap(workshopBtn.last);
      await hold(tester, 3.6);
      await safeBack(tester);
      await hold(tester, 0.9);
    }

    // Dismiss Order Saved dialog
    final closeSaved = find.text('Done');
    if (closeSaved.evaluate().isNotEmpty) {
      await tester.tap(closeSaved.last);
      await hold(tester, 1.0);
    }

    // Chapter 9: Verify Single Order (10 Jobs) in Sales Orders Tab & Live Track Tab
    mark('9. Sales My Orders & Live Track — Single Order with 10 Jobs');
    await tester.tap(find.text('Orders').last);
    await hold(tester, 2.8);

    Finder newCard = find.textContaining('திவ்யா');
    if (newCard.evaluate().isEmpty && createdJobId.isNotEmpty) {
      newCard = find.textContaining(createdJobId);
    }
    if (newCard.evaluate().isNotEmpty) {
      await tester.tap(newCard.first, warnIfMissed: false);
      await hold(tester, 2.2);
      final sheetList = find.byType(ListView).last;
      await smoothScroll(tester, sheetList, -420, steps: 8);
      await hold(tester, 2.0);
      await smoothScroll(tester, sheetList, -420, steps: 8);
      await hold(tester, 1.6);
      await safeBack(tester);
      await hold(tester, 0.8);
    }

    // Show Track tab
    await tester.tap(find.text('Track').last);
    await hold(tester, 2.8);

    // Stop recording
    // ignore: avoid_print
    print('>>>REC_STOP<<<');
    await hold(tester, 1.2);
  });
}
