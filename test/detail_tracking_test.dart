import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:palengkeiq_consumer/core/models/market.dart';
import 'package:palengkeiq_consumer/core/network/api_client.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/market/market_widgets.dart';

void main() {
  testWidgets('Detail opening records once across rebuilds and reuses key on retry', (tester) async {
    final events = <Map>[];
    final api = ApiClient(client: MockClient((r) async {
      if (r.method == 'POST') {
        events.add(jsonDecode(r.body) as Map);
        return http.Response(events.length == 1 ? '{"message":"temporary"}' : '{"recorded":1}', events.length == 1 ? 503 : 201);
      }
      return http.Response('{"data":[],"next_page_url":null}', 200);
    }));
    final store = ConsumerStore(api: api);
    addTearDown(store.dispose);
    addTearDown(api.client.close);
    final offer = Offer({'id': 7, 'price': 100, 'availability': 'Available'});
    final commodity = Commodity({'id': 1, 'official_name': 'Milkfish'});
    store.commodities = [commodity];
    store.offers = [offer];
    await store.recordActivity('view', [offer]);
    expect(events, isEmpty);
    Widget screen() => MaterialApp(home: ListingDetailScreen(store: store, offer: offer, commodity: commodity));
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(events.length, 2);
    expect(events.first, events.last);
    expect(events.first['type'], 'detail_view');
    expect(events.first['listing_ids'], ['7']);
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(events.length, 2);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(events.length, 3);
    expect(events.last['event_key'], isNot(events.first['event_key']));
  });
}
