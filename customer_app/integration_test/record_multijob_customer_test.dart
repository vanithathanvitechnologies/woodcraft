import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wooden_customer_app/screens/mobile_login_screen.dart';
import 'package:wooden_customer_app/services/customer_api_service.dart';

Future<void> hold(WidgetTester tester, double seconds) async {
  final sw = Stopwatch()..start();
  final targetMs = (seconds * 1000).round();
  while (sw.elapsedMilliseconds < targetMs) {
    await tester.pump(const Duration(milliseconds: 50));
    await Future<void>.delayed(const Duration(milliseconds: 35));
  }
}

Future<void> smoothScroll(WidgetTester tester, Finder scrollable, double dy, {int steps = 10}) async {
  final stepDy = dy / steps;
  for (var i = 0; i < steps; i++) {
    await tester.drag(scrollable, Offset(0, stepDy), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 40));
    await Future<void>.delayed(const Duration(milliseconds: 30));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Record Multi-Job Customer App Tracking (திருமதி. திவ்யா)', (WidgetTester tester) async {
    await CustomerApiService.instance.init();
    await CustomerApiService.instance.logout();

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Suresh Timbers',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6B3E1D)),
        ),
        home: const MobileLoginScreen(),
      ),
    );

    await hold(tester, 2.5);

    // ignore: avoid_print
    print('>>>REC_START<<<');
    await hold(tester, 1.2);
    final sw = Stopwatch()..start();

    void mark(String label) {
      // ignore: avoid_print
      print('>>>CH|${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)}|$label<<<');
    }

    // Chapter 1: Auto-OTP Login with Customer Mobile from Attached Sheet (9176259003)
    mark('1. Customer App — Mobile Auto-OTP Login (9176259003 • திருமதி. திவ்யா)');
    final phoneField = find.byType(TextField).first;
    await tester.tap(phoneField, warnIfMissed: false);
    await hold(tester, 0.3);
    await tester.enterText(phoneField, '9176259003');
    FocusManager.instance.primaryFocus?.unfocus();
    await hold(tester, 1.0);

    final getOtpBtn = find.text('Get OTP');
    if (getOtpBtn.evaluate().isNotEmpty) {
      await tester.tap(getOtpBtn.first, warnIfMissed: false);
      for (var i = 0; i < 18; i++) {
        await hold(tester, 1.0);
        if (find.textContaining('Tap for Live Timeline').evaluate().isNotEmpty ||
            find.textContaining('SUW-').evaluate().isNotEmpty) {
          break;
        }
      }
    }
    await hold(tester, 2.8);

    // Chapter 2: Open Live Order Tracking for Single Multi-Job Order
    mark('2. Customer Live Order Tracking — Live Production Progress');
    Finder orderCard = find.textContaining('Tap for Live Timeline');
    if (orderCard.evaluate().isEmpty) orderCard = find.textContaining('SUW-');
    if (orderCard.evaluate().isNotEmpty) {
      try {
        await Scrollable.ensureVisible(
          orderCard.first.evaluate().first,
          alignment: 0.45,
          duration: Duration.zero,
        );
      } catch (_) {}
      await hold(tester, 0.4);
      await tester.tap(orderCard.first, warnIfMissed: false);
      await hold(tester, 3.5);

      final trackList = find.byType(ListView).first;

      // Chapter 3: Live 31-Process Status & Timeline
      mark('3. Live 31-Process Status Updated from Production Workshop');
      await smoothScroll(tester, trackList, -380, steps: 12);
      await hold(tester, 2.8);

      // Chapter 4: Woodwork Specs (All 10 Window Jobs + CHR1-107 + Grill Model)
      mark('4. Woodwork Specs (10 Jobs • 13 Nos), Paper Order No & Grill Model');
      await smoothScroll(tester, trackList, -460, steps: 12);
      await hold(tester, 2.6);
      await smoothScroll(tester, trackList, -460, steps: 12);
      await hold(tester, 2.6);
      await smoothScroll(tester, trackList, -460, steps: 12);
      await hold(tester, 2.6);
    }

    // ignore: avoid_print
    print('>>>REC_STOP<<<');
    await hold(tester, 1.5);
  });
}
