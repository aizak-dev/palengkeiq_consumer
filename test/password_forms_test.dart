import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:palengkeiq_consumer/app/consumer_theme.dart';
import 'package:palengkeiq_consumer/core/network/api_client.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/account/account_screens.dart';
import 'package:palengkeiq_consumer/features/account/password_forms.dart';

void main() {
  Widget screen(Widget child) => MaterialApp(
    theme: consumerTheme(),
    home: Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );

  testWidgets('Password & security reflects backend account capabilities', (tester) async {
    final store = ConsumerStore(
      api: ApiClient(
        client: MockClient((_) async => http.Response('{}', 500)),
      ),
    );
    addTearDown(store.dispose);

    store.user = {
      'id': 1,
      'email': 'manual@gmail.com',
      'has_password': true,
      'google_connected': false,
      'google_email': null,
    };
    await tester.pumpWidget(screen(PasswordSecurityPanel(store: store)));
    expect(find.text('Change password'), findsOneWidget);
    expect(find.text('Not connected'), findsNWidgets(2));
    expect(find.text('Set password'), findsNothing);

    store.user = {
      'id': 2,
      'email': 'google-only@gmail.com',
      'has_password': false,
      'google_connected': true,
      'google_email': 'google-only@gmail.com',
    };
    await tester.pumpWidget(screen(PasswordSecurityPanel(store: store)));
    expect(find.text('Change password'), findsNothing);
    expect(find.text('Set password'), findsNothing);
    expect(find.text('Reset password'), findsNothing);
    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('google-only@gmail.com'), findsOneWidget);

    store.user = {
      'id': 3,
      'email': 'linked@gmail.com',
      'has_password': true,
      'google_connected': true,
      'google_email': 'linked@gmail.com',
    };
    await tester.pumpWidget(screen(PasswordSecurityPanel(store: store)));
    expect(find.text('Change password'), findsOneWidget);
    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('linked@gmail.com'), findsOneWidget);
  });

  testWidgets('change password requires all fields and offers recovery', (tester) async {
    final requests = <http.Request>[];
    final store = ConsumerStore(
      api: ApiClient(
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'message': 'Password updated.',
              'user': {
                'id': 1,
                'email': 'consumer@gmail.com',
                'has_password': true,
                'google_connected': false,
              },
            }),
            200,
          );
        }),
      ),
    );
    addTearDown(store.dispose);
    store.api.token = 'consumer-session';
    store.user = {
      'id': 1,
      'email': 'consumer@gmail.com',
      'has_password': true,
      'google_connected': false,
    };
    var forgot = false;

    await tester.pumpWidget(
      screen(
        ChangePasswordForm(
          store: store,
          onBack: () {},
          onForgot: () => forgot = true,
        ),
      ),
    );
    final update = find.widgetWithText(TextButton, 'Update password');
    expect(tester.widget<TextButton>(update).onPressed, isNull);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'OldPassword123');
    await tester.enterText(fields.at(1), 'NewPassword123');
    await tester.enterText(fields.at(2), 'NewPassword123');
    await tester.pump();
    expect(tester.widget<TextButton>(update).onPressed, isNotNull);

    await tester.tap(find.text('Forgot current password?'));
    expect(forgot, isTrue);

    await tester.tap(update);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(requests.single.url.path, '/api/consumer/password');
    expect(requests.single.method, 'PATCH');
    expect(jsonDecode(requests.single.body)['current_password'], 'OldPassword123');
  });

  testWidgets('forgot password masks email and gates reset on OTP and matching passwords', (tester) async {
    final requests = <http.Request>[];
    final store = ConsumerStore(
      api: ApiClient(
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'message':
                  'If this email belongs to an account with a password, a 6-digit code has been sent. If you sign in with Google, continue with Google instead.',
            }),
            200,
          );
        }),
      ),
    );
    addTearDown(store.dispose);

    await tester.pumpWidget(
      screen(
        ForgotPasswordPanel(
          store: store,
          initialEmail: 'consumer@gmail.com',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('c***r@gmail.com'), findsOneWidget);
    expect(requests.single.url.path, '/api/consumer/forgot-password');
    expect(find.textContaining('Spam or Junk'), findsOneWidget);
    expect(find.textContaining('Continue with Google'), findsOneWidget);

    final reset = find.widgetWithText(TextButton, 'Reset password');
    expect(tester.widget<TextButton>(reset).onPressed, isNull);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '123456');
    await tester.enterText(fields.at(1), 'NewPassword123');
    await tester.enterText(fields.at(2), 'Mismatch123');
    await tester.pump();
    expect(tester.widget<TextButton>(reset).onPressed, isNull);
    await tester.enterText(fields.at(2), 'NewPassword123');
    await tester.pump();
    expect(tester.widget<TextButton>(reset).onPressed, isNotNull);
  });
}
