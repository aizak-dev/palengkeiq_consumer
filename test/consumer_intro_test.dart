import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:palengkeiq_consumer/app/app.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/account/consumer_intro.dart';
import 'package:palengkeiq_consumer/features/account/login_screen.dart';
import 'package:palengkeiq_consumer/features/dashboard/dashboard_shell.dart';

void main() {
  testWidgets('startup intro leads to sign in and then to sign up', (
    tester,
  ) async {
    final store = ConsumerStore()..initialized = true;
    addTearDown(store.dispose);

    await tester.pumpWidget(ConsumerApp(store: store));
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('Tap to start'), findsOneWidget);
    await tester.tap(find.byTooltip('Play the market animation'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Opening the market…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Comparing prices…'), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Continue to sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    final signUp = find.textContaining('New to Palengke IQ?');
    await tester.ensureVisible(signUp);
    await tester.tap(signUp);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Create account'), findsOneWidget);
    expect(find.byType(ConsumerIntro), findsNothing);
  });

  testWidgets('a restored session goes directly to the dashboard', (
    tester,
  ) async {
    final store = ConsumerStore()
      ..initialized = true
      ..loading = false
      ..user = {'id': 1, 'role': 'consumer'}
      ..api.token = 'saved-session';
    addTearDown(store.dispose);

    await tester.pumpWidget(ConsumerApp(store: store));
    expect(find.byType(DashboardShell), findsOneWidget);
    expect(find.byType(ConsumerIntro), findsNothing);
  });

  testWidgets('reduced motion goes directly to sign in', (tester) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    final store = ConsumerStore()..initialized = true;
    addTearDown(store.dispose);

    await tester.pumpWidget(ConsumerApp(store: store));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(ConsumerIntro), findsNothing);
  });
}
