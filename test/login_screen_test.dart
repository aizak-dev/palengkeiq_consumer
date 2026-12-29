import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:palengkeiq_consumer/app/consumer_theme.dart';
import 'package:palengkeiq_consumer/core/network/api_client.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/account/login_screen.dart';

void main() {
  testWidgets('larger login text fits on a narrow phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = ConsumerStore();
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: consumerTheme(),
        home: LoginScreen(store: store, onGuest: () {}),
      ),
    );
    await tester.pumpAndSettle();

    final brand = find.text('Palengke IQ', findRichText: true).first;
    final tagline = find.textContaining('A fresh start.');
    final title = find.text('Welcome back');
    expect(
      tester.getBottomLeft(brand).dy,
      lessThan(tester.getTopLeft(tagline).dy),
    );
    expect(
      tester.getBottomLeft(tagline).dy,
      lessThan(tester.getTopLeft(title).dy),
    );
    await tester.ensureVisible(find.text('Continue as guest'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('guest access and registration use the redesigned login', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final store = ConsumerStore(
      api: ApiClient(
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.path.endsWith('/register')) {
            return http.Response('{"message":"Verification code sent."}', 202);
          }
          return http.Response(
            '{"message":"The code is incorrect or expired."}',
            422,
          );
        }),
      ),
    );
    addTearDown(store.dispose);
    var guestSelected = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: consumerTheme(),
        home: LoginScreen(store: store, onGuest: () => guestSelected = true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    final guest = find.text('Continue as guest');
    await tester.ensureVisible(guest);
    await tester.tap(guest);
    expect(guestSelected, isTrue);
    expect(requests, isEmpty);

    final create = find.textContaining('New to Palengke IQ?');
    await tester.ensureVisible(create);
    await tester.tap(create);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Test Consumer');
    await tester.enterText(find.byType(TextField).at(1), 'test@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'Password123');
    final submit = find.widgetWithText(FilledButton, 'Create account');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Verify your email'), findsOneWidget);
    expect(store.signedIn, isFalse);
    await tester.tap(find.text('Resend code'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '012345');
    await tester.tap(find.text('Verify and create account'));
    await tester.pumpAndSettle();

    expect(requests.map((request) => request.url.path), [
      '/api/consumer/register',
      '/api/consumer/register',
      '/api/consumer/register/verify',
    ]);
    expect(jsonDecode(requests.last.body)['code'], '012345');
    expect(find.text('The code is incorrect or expired.'), findsOneWidget);
    expect(store.signedIn, isFalse);
  });
}
