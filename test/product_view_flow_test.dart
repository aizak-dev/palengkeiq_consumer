import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:palengkeiq_consumer/app/consumer_theme.dart';
import 'package:palengkeiq_consumer/core/models/market.dart';
import 'package:palengkeiq_consumer/core/network/api_client.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/dashboard/dashboard_shell.dart';
import 'package:palengkeiq_consumer/features/market/compare_screen.dart';
import 'package:palengkeiq_consumer/features/market/market_widgets.dart';
import 'package:palengkeiq_consumer/features/market/vendor_screen.dart';

void main() {
  testWidgets('vendor refresh shows newly published commodities and stall directions', (
    tester,
  ) async {
    var published = false;
    final vendor = Vendor({
      'id': 7,
      'business_name': 'Fresh Catch',
      'stall': {'stall_number': 'V-005', 'block': 'Block A'},
    });
    final api = ApiClient(client: MockClient((request) async {
      final payload = switch (request.url.pathSegments.last) {
        'catalog' => {
          'commodities': [
            {
              'id': 1,
              'official_name': 'Milkfish',
              'category': 'Fish & Seafood',
              'unit': 'kg',
              'quantity_basis': 'Kilogram',
            },
          ],
        },
        'vendors' => {
          'data': [
            {
              ...vendor.data,
              'customer_directions': published ? 'Beside the main entrance' : null,
            },
          ],
        },
        'listings' => {
          'data': [
            if (published)
              {
                'id': 10,
                'commodity_master_id': 1,
                'vendor_profile_id': 7,
                'price': 180,
                'unit': 'kg',
                'availability': 'Available',
              },
          ],
        },
        _ => throw StateError('Unexpected request: ${request.url}'),
      };
      return http.Response(jsonEncode(payload), 200);
    }));
    final store = ConsumerStore(api: api);
    addTearDown(store.dispose);
    await store.refresh();
    await tester.pumpWidget(MaterialApp(
      theme: consumerTheme(),
      home: VendorScreen(store: store, vendor: vendor),
    ));
    expect(find.text('No public listings yet'), findsOneWidget);
    expect(find.textContaining('Block A'), findsOneWidget);
    expect(find.text('No customer directions provided yet.'), findsOneWidget);

    published = true;
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();

    expect(find.text('Milkfish'), findsOneWidget);
    expect(find.text('Beside the main entrance'), findsOneWidget);
    expect(find.text('No public listings yet'), findsNothing);
  });

  for (final fromBrowse in [false, true]) {
    for (final multiple in [false, true]) {
      testWidgets(
        '${fromBrowse ? 'Browse' : 'Home'} uses reference navigation with ${multiple ? 'multiple listings' : 'one listing'}',
        (tester) async {
          FlutterSecureStorage.setMockInitialValues({});
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(390, 900);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final events = <Map<String, dynamic>>[];
          final attempts = <String, int>{};
          final api = ApiClient(client: MockClient((request) async {
            if (request.method == 'POST') {
              final event = jsonDecode(request.body) as Map<String, dynamic>;
              events.add(event);
              final key = event['event_key'] as String;
              attempts[key] = (attempts[key] ?? 0) + 1;
              return http.Response(
                attempts[key] == 1 ? '{"message":"temporary"}' : '{"recorded":1}',
                attempts[key] == 1 ? 503 : 201,
              );
            }
            return http.Response('{"data":[],"last_page":1}', 200);
          }));
          final fish = Commodity({'id': 1, 'official_name': 'Milkfish',
            'category': 'Fish & Seafood', 'unit': 'kg', 'quantity_basis': '1 kg'});
          final tilapia = Commodity({'id': 2, 'official_name': 'Tilapia',
            'category': 'Fish & Seafood', 'unit': 'kg', 'quantity_basis': '1 kg'});
          final store = ConsumerStore(api: api)
            ..loading = false
            ..categories = ['Fish & Seafood']
            ..commodities = [fish, tilapia]
            ..vendors = [
              Vendor({'id': 7, 'business_name': 'Fresh Catch'}),
              Vendor({'id': 8, 'business_name': 'Other Stall'}),
            ]
            ..offers = [
              Offer({'id': 10, 'commodity_master_id': 1, 'vendor_profile_id': 7,
                'price': 180, 'availability': 'Available', 'unit': 'kg'}),
              if (multiple)
                Offer({'id': 11, 'commodity_master_id': 1, 'vendor_profile_id': 8,
                  'price': 220, 'availability': 'Available', 'unit': 'kg'}),
              Offer({'id': 12, 'commodity_master_id': 2, 'vendor_profile_id': 7,
                'price': 150, 'availability': 'Available', 'unit': 'kg'}),
            ];
          addTearDown(store.dispose);
          await tester.pumpWidget(MaterialApp(
            theme: consumerTheme(), home: DashboardShell(store: store)));
          await tester.pumpAndSettle();
          if (fromBrowse) {
            await tester.tap(find.descendant(
              of: find.byType(NavigationBar), matching: find.text('Browse')));
            await tester.pumpAndSettle();
          }
          final card = find.byWidgetPredicate((w) =>
            w is MarketHighlightCard && w.commodity.id == '1');
          await tester.tap(card);
          await tester.pumpAndSettle();
          expect(find.byType(BottomSheet), findsNothing);
          expect(find.text('View offers'), findsNothing);
          expect(find.text('Selling options'), findsNothing);
          expect(find.byType(CommodityListingsScreen), findsOneWidget);
          expect(find.byType(ListingDetailScreen), findsNothing);
          expect(find.textContaining('₱180.00', findRichText: true), findsOneWidget);
          expect(
            find.textContaining('₱220.00', findRichText: true),
            multiple ? findsOneWidget : findsNothing,
          );
          await tester.tap(find.byKey(const ValueKey('vendor-toggle-7')));
          await tester.pumpAndSettle();
          expect(find.text('Price History'), findsOneWidget);
          expect(find.text('Report Listing'), findsOneWidget);
          expect(events, hasLength(2));
          expect(events.first, events.last, reason: 'Retry reuses the same event key');
          expect(events.first['listing_ids'], ['10']);
          expect(events.first['type'], 'detail_view');
          final visual = tester.widget<CommodityVisual>(
            find.descendant(of: find.byType(CommodityHeader), matching: find.byType(CommodityVisual)));
          expect(visual.commodity.id, '1');

          tester.view.physicalSize = const Size(400, 900);
          await tester.pumpAndSettle();
          expect(events, hasLength(2));
          await tester.tap(find.text('View vendor profile'));
          await tester.pumpAndSettle();
          expect(find.byType(VendorScreen), findsOneWidget);
          expect(find.text('Report incorrect information'), findsNothing);
          expect(events, hasLength(2));
          await tester.tap(find.text('Tilapia'));
          await tester.pumpAndSettle();
          expect(find.byType(CommodityListingsScreen), findsOneWidget);
          expect(find.byType(ListingDetailScreen), findsNothing);
          expect(find.textContaining('₱150.00', findRichText: true), findsOneWidget);
          final changedVisual = tester.widget<CommodityVisual>(
            find.descendant(of: find.byType(CommodityHeader), matching: find.byType(CommodityVisual)));
          expect(changedVisual.commodity.id, '2');
          expect(events.last['listing_ids'], ['12']);
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.byType(VendorScreen), findsOneWidget);
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.textContaining('₱180.00', findRichText: true), findsOneWidget);
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.byType(DashboardShell), findsOneWidget);
          expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
            fromBrowse ? 1 : 0);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }

  testWidgets(
    'Compare history loads listing records and Browse records searches',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 1200);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final events = <Map<String, dynamic>>[];
      final requests = <String>[];
      final api = ApiClient(
        client: MockClient((request) async {
          if (request.method == 'POST') {
            events.add(jsonDecode(request.body) as Map<String, dynamic>);
            return http.Response('{"recorded":1}', 201);
          }
          requests.add(request.url.path);
          return http.Response('{"data":[],"next_page_url":null}', 200);
        }),
      );
      final commodity = Commodity({
        'id': 1,
        'official_name': 'Milkfish',
        'category': 'Seafood',
        'variety': 'Bangus',
        'grade': 'Regular',
        'size': 'Medium',
        'quantity_basis': 'Kilogram',
        'unit': 'kg',
      });
      final vendor = Vendor({'id': 7, 'business_name': 'Tracked Stall'});
      final store = ConsumerStore(api: api)
        ..loading = false
        ..categories = ['Seafood']
        ..commodities = [commodity]
        ..vendors = [vendor]
        ..offers = [
          Offer({
            'id': 10,
            'commodity_master_id': 1,
            'vendor_profile_id': 7,
            'price': 150,
            'availability': 'Available',
            'verification_status': 'Verified',
            'comparison_eligible': true,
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
          home: Scaffold(
            body: CompareScreen(store: store, initial: commodity),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(events, isEmpty);

      await tester.tap(find.text('View price history'));
      await tester.pumpAndSettle();
      expect(events, isEmpty);
      expect(
        requests.any((path) => path.endsWith('listings/10/history')),
        isTrue,
      );

      events.clear();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(
          theme: consumerTheme(),
          home: DashboardShell(store: store),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Browse'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Milkfish');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(events, hasLength(1));
      expect(events.single['type'], 'search');
      expect(events.single['listing_ids'], ['10']);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
