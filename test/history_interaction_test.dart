import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:palengkeiq_consumer/app/consumer_theme.dart';
import 'package:palengkeiq_consumer/core/models/market.dart';
import 'package:palengkeiq_consumer/core/network/api_client.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/market/market_widgets.dart';

void main() {
  testWidgets('vendor options expand in place and collapse without navigation or repeat requests', (tester) async {
    tester.view.physicalSize = const Size(600, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final events = <String>[];
    final histories = <String>[];
    final api = ApiClient(client: MockClient((request) async {
      if (request.method == 'POST') {
        events.add('${(jsonDecode(request.body) as Map)['listing_ids'][0]}');
        return http.Response('{"recorded":1}', 201);
      }
      histories.add(request.url.path);
      return http.Response('{"data":[],"last_page":1}', 200);
    }));
    final commodity = Commodity({'id': 1, 'official_name': 'Milkfish', 'category': 'Fish & Seafood'});
    final store = ConsumerStore(api: api)
      ..commodities = [commodity]
      ..vendors = [Vendor({'id': 7, 'business_name': 'Fresh Catch'})]
      ..offers = [
        for (final id in [10, 11])
          Offer({'id': id, 'commodity_master_id': 1, 'vendor_profile_id': 7,
            'unit': 'kg', 'price': id * 10, 'availability': 'Available'}),
      ];
    addTearDown(store.dispose);
    await tester.pumpWidget(MaterialApp(theme: consumerTheme(),
      home: CommodityListingsScreen(store: store, commodity: commodity)));
    await tester.pumpAndSettle();
    final screen = tester.element(find.byType(CommodityListingsScreen));
    expect(find.text('2 selling options'), findsOneWidget);
    expect(find.text('Price & availability'), findsNothing);
    expect(find.byIcon(Icons.expand_more), findsOneWidget);
    expect(events, isEmpty);
    expect(histories, isEmpty);
    await tester.tap(find.byKey(const ValueKey('vendor-toggle-7')));
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(CommodityListingsScreen)), same(screen));
    expect(find.byType(ListingDetailScreen), findsNothing);
    expect(find.textContaining('₱100.00', findRichText: true), findsOneWidget);
    expect(find.textContaining('₱110.00', findRichText: true), findsOneWidget);
    expect(events, ['10', '11']);
    expect(histories, isEmpty);
    await tester.tap(find.text('Price History').first);
    await tester.pumpAndSettle();
    expect(histories.single, endsWith('/listings/10/history'));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('vendor-toggle-7')));
    await tester.pumpAndSettle();
    expect(find.text('2 selling options'), findsOneWidget);
    expect(find.text('Price & availability'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('vendor-toggle-7')));
    await tester.pumpAndSettle();
    expect(histories, hasLength(1));
    expect(events, ['10', '11']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('history is lazy, reuses requests and retries only on tap', (tester) async {
    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var historyCalls = 0;
    final pending = Completer<http.Response>();
    final api = ApiClient(client: MockClient((request) async {
      if (request.method == 'POST') return http.Response('{"recorded":1}', 201);
      historyCalls++;
      if (historyCalls == 1) return pending.future;
      return http.Response(jsonEncode({
        'data': [{'price': 95, 'recorded_at': '2026-12-14T00:00:00Z'}],
        'last_page': 1,
      }), 200);
    }));
    final commodity = Commodity({'id': 1, 'official_name': 'Milkfish', 'category': 'Fish & Seafood'});
    final offer = Offer({'id': 10, 'commodity_master_id': 1, 'vendor_profile_id': 7, 'price': 100, 'availability': 'Available'});
    final store = ConsumerStore(api: api)..commodities = [commodity]..offers = [offer];
    addTearDown(store.dispose);
    await tester.pumpWidget(MaterialApp(theme: consumerTheme(),
      home: ListingDetailScreen(store: store, commodity: commodity, offer: offer)));
    await tester.pumpAndSettle();
    expect(historyCalls, 0);
    expect(find.textContaining('₱100.00', findRichText: true), findsOneWidget);
    expect(historyCalls, 0);
    await tester.ensureVisible(find.text('Price History'));
    await tester.tap(find.text('Price History'));
    await tester.pump();
    expect(historyCalls, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(http.Response('{"message":"offline"}', 503));
    await tester.pumpAndSettle();
    expect(find.text('Price history could not be loaded.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(historyCalls, 2);
    expect(find.text('₱95.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('explicit history action uses the same details layout', (tester) async {
    var historyCalls = 0;
    var events = 0;
    final api = ApiClient(client: MockClient((request) async {
      if (request.method == 'POST') {
        events++;
        return http.Response('{"recorded":1}', 201);
      }
      historyCalls++;
      return http.Response('{"data":[],"last_page":1}', 200);
    }));
    final offer = Offer({'id': 10, 'commodity_master_id': 1, 'price': 100, 'availability': 'Available'});
    final commodity = Commodity({'id': 1, 'official_name': 'Milkfish', 'category': 'Fish & Seafood'});
    final store = ConsumerStore(api: api)..commodities = [commodity]..offers = [offer];
    addTearDown(store.dispose);
    await tester.pumpWidget(MaterialApp(theme: consumerTheme(), home: Builder(
      builder: (context) => Scaffold(body: TextButton(
        onPressed: () => openPriceHistory(context, store: store, offer: offer, commodity: commodity),
        child: const Text('Open history'),
      )),
    )));
    await tester.tap(find.text('Open history'));
    await tester.pumpAndSettle();
    expect(find.byType(CommodityListingsScreen), findsOneWidget);
    expect(find.byType(CommodityHeader), findsOneWidget);
    expect(find.byType(PriceHistoryPanel), findsOneWidget);
    expect(find.text('No price history is available yet.'), findsOneWidget);
    expect(historyCalls, 1);
    expect(events, 0, reason: 'An explicit history view must not duplicate a product opening');
  });
}
