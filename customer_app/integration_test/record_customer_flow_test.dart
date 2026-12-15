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

  testWidgets('Record Customer App Full Flow Walkthrough', (WidgetTester tester) async {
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
    await hold(tester, 1.5);
    final sw = Stopwatch()..start();

    void mark(String label) {
      // ignore: avoid_print
      print('>>>CH|${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)}|$label<<<');
    }

    // Chapter 1: Mobile Auto-OTP Login
    mark('1. Mobile Auto-OTP Login & Customer Dashboard');
    final phoneField = find.byType(TextField).first;
    await tester.tap(phoneField);
    await hold(tester, 0.3);
    await tester.enterText(phoneField, '9876543210');
    await hold(tester, 1.2);

    final getOtpBtn = find.text('Get OTP');
    if (getOtpBtn.evaluate().isNotEmpty) {
      await tester.tap(getOtpBtn.first);
      await hold(tester, 5.5);
    }

    // Show Customer Dashboard & Live Order Card
    await hold(tester, 3.0);

    // Chapter 2: Open Live Order Tracking
    mark('2. Order Tracking — Finalized AI Door & Live Progress');
    final orderCard = find.textContaining('SUW-');
    if (orderCard.evaluate().isNotEmpty) {
      await tester.tap(orderCard.first);
      await hold(tester, 4.0);

      final trackList = find.byType(ListView).first;

      // Chapter 3: 31-Process Live Timeline
      mark('3. 31-Process Live Timeline (Planned / Actual Dates)');
      await smoothScroll(tester, trackList, -420, steps: 12);
      await hold(tester, 3.2);

      // Chapter 4: Door & Woodwork Specifications
      mark('4. Door & Woodwork Specifications');
      await smoothScroll(tester, trackList, -480, steps: 12);
      await hold(tester, 3.0);

      // Chapter 5: Workshop Progress Photos
      mark('5. Workshop Progress Photos');
      await smoothScroll(tester, trackList, -480, steps: 12);
      await hold(tester, 2.8);

      await safeBack(tester);
      await hold(tester, 1.8);
    }

    // Chapter 6: Signature Royal Creations & 25-Year Warranty
    mark('6. Signature Royal Creations & Certifications');
    final dashList = find.byType(ListView).first;
    await smoothScroll(tester, dashList, -520, steps: 14);
    await hold(tester, 3.0);
    await smoothScroll(tester, dashList, -520, steps: 14);
    await hold(tester, 3.2);

    // ignore: avoid_print
    print('>>>REC_STOP<<<');
    await hold(tester, 1.5);
  });
}
