import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:palengkeiq_consumer/core/models/market.dart';
import 'package:palengkeiq_consumer/core/network/api_client.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/market/market_widgets.dart';

void main() {
  final commodity = Commodity({
    'id': 1,
    'official_name': 'Milkfish',
    'standardized_name': 'Milkfish',
    'category': 'Fish & Seafood',
    'variety': 'Bangus',
    'grade': 'Regular',
    'size': 'Medium',
    'unit': 'kg',
    'quantity_basis': 'Kilogram',
  });

  Offer offer({required bool stale, int vendorId = 2, double price = 80}) {
    final submitted = DateTime.now().toUtc().subtract(
      Duration(hours: stale ? 26 : 1),
    );
    return Offer({
      'id': vendorId * 10,
      'commodity_master_id': 1,
      'vendor_profile_id': vendorId,
      'price': price.toStringAsFixed(2),
      'availability': 'Available',
      'verification_status': 'Verified',
      'comparison_eligible': !stale,
      if (stale) 'exclusion_reasons': ['Stale listing'],
      'quantity_basis': 'Kilogram',
      'unit': 'kg',
      'submitted_at': submitted.toIso8601String(),
      'eligible_until': submitted
          .add(const Duration(hours: 24))
          .toIso8601String(),
    });
  }

  Future<(ConsumerStore, Offer)> createStore({required bool stale}) async {
    final api = ApiClient(
      client: MockClient((_) async => http.Response('{"recorded":1}', 200)),
    );
    final store = ConsumerStore(api: api);
    store.commodities = [commodity];
    store.vendors = [
      Vendor({
        'id': 2,
        'business_name': 'Harbor Market',
        'stall': {'stall_number': '15', 'block': 'A'},
      }),
    ];
    final listing = offer(stale: stale);
    store.offers = [listing];
    return (store, listing);
  }

  testWidgets('stale listing shows its update status when expanded', (
    tester,
  ) async {
    final (store, listing) = await createStore(stale: true);
    addTearDown(store.dispose);

    expect(listing.eligible(commodity, DateTime.now()), isFalse);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VendorListingPanel(
            store: store,
            commodity: commodity,
            offers: [listing],
          ),
        ),
      ),
    );

    expect(find.text('Update Required'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('vendor-toggle-2')));
    await tester.pumpAndSettle();

    expect(find.text('Update Required'), findsOneWidget);
    expect(find.text('Harbor Market'), findsOneWidget);
    expect(find.text('Price History'), findsOneWidget);
    expect(find.text('Report Listing'), findsOneWidget);
  });

  testWidgets('fresh listing shows current availability when expanded', (
    tester,
  ) async {
    final (store, listing) = await createStore(stale: false);
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VendorListingPanel(
            store: store,
            commodity: commodity,
            offers: [listing],
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('vendor-toggle-2')));
    await tester.pumpAndSettle();

    expect(find.text('Update Required'), findsNothing);
    expect(find.text('Available'), findsOneWidget);
  });

  testWidgets('commodity tile ignores a stale offer when another is fresh', (
    tester,
  ) async {
    final (store, _) = await createStore(stale: true);
    final fresh = offer(stale: false, vendorId: 3, price: 95);
    store.vendors.add(Vendor({'id': 3, 'business_name': 'Fresh Stall'}));
    store.offers = [...store.offers, fresh];
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarketHighlightCard(
            store: store,
            commodity: commodity,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Update Required'), findsNothing);
    expect(
      eligiblePriceRangeLabel(
        store.offers,
        commodity,
        store,
        fallback: 'See vendor offers',
      ),
      priceRangeLabel([fresh]),
    );
  });
}
