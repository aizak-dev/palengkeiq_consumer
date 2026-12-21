import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:palengkeiq_consumer/app/consumer_theme.dart';
import 'package:palengkeiq_consumer/core/models/market.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/account/account_screens.dart';
import 'package:palengkeiq_consumer/features/dashboard/dashboard_shell.dart';

void main() {
  testWidgets('Dashboard tabs fit a small phone with enlarged text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.35;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = ConsumerStore()
      ..loading = false
      ..categories = ['Seafood']
      ..commodities = [
        Commodity({
          'id': 1,
          'official_name': 'Milkfish',
          'local_name': 'Bangus',
          'category': 'Seafood',
          'variety': 'Bangus',
          'grade': 'Regular',
          'size': 'Medium',
          'quantity_basis': 'Kilogram',
          'unit': 'kg',
        }),
      ]
      ..vendors = [
        for (final id in [1, 2, 3])
          Vendor({'id': id, 'business_name': 'Seafood vendor $id'}),
      ]
      ..offers = [
        for (final id in [1, 2, 3])
          Offer({
            'id': id,
            'commodity_master_id': 1,
            'vendor_profile_id': id,
            'price': 200,
            'availability': id == 3 ? 'Sold Out' : 'Available',
            'verification_status': 'Verified',
            'comparison_eligible': id != 3,
            'submitted_at': DateTime.now().toUtc().toIso8601String(),
            'eligible_until': DateTime.now()
                .toUtc()
                .add(const Duration(hours: 24))
                .toIso8601String(),
            'specification': {
              'unit': {'name': 'Kilogram', 'abbreviation': 'kg'},
              'quantity_basis': {
                'name': 'Kilogram',
                'equivalent_label': '1 kg',
              },
            },
          }),
      ];
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: consumerTheme(),
        home: DashboardShell(store: store),
      ),
    );
    for (final label in ['Home', 'Browse', 'Compare', 'Favorites', 'Account']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: label);
      final list = find.byKey(PageStorageKey('${label.toLowerCase()}-scroll'));
      final scrollable = list.evaluate().isEmpty
          ? find.byType(Scrollable).first
          : find.descendant(of: list, matching: find.byType(Scrollable)).first;
      await tester.drag(scrollable, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$label after scrolling');
      if (label == 'Compare') {
        await tester.tap(find.text('Choose a commodity'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Milkfish').first);
        await tester.pumpAndSettle();
        expect(find.text('Vendor prices (2)'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Seafood vendor 1'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Seafood vendor 1'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Seafood vendor 2'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Seafood vendor 2'), findsOneWidget);
        expect(find.text('Sold Out'), findsNothing);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('Account profile fits a small phone with enlarged text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.35;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final store = ConsumerStore()
      ..loading = false
      ..user = {
        'id': 7,
        'name': 'Miguel Santos',
        'email': 'miguel.santos@gmail.com',
        'role': 'consumer',
      }
      ..local = {'notifications': []};
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: consumerTheme(),
        home: AccountScreen(store: store, onFavorites: () {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Miguel Santos'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Saved vendors'), findsOneWidget);
    expect(find.text('Privacy and local data'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.drag(
      find.byKey(const PageStorageKey('account-scroll')),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Guest account keeps the sign-in CTA on a small phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.35;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final store = ConsumerStore()..loading = false;
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: consumerTheme(),
        home: AccountScreen(store: store, onFavorites: () {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Guest consumer'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Saved vendors'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.drag(
      find.byKey(const PageStorageKey('account-scroll')),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
