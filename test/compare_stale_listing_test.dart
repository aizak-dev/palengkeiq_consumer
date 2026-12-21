import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:palengkeiq_consumer/core/models/market.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/market/compare_screen.dart';

Commodity makeCommodity() => Commodity({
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

Offer makeOffer({
  required int id,
  required int vendorId,
  required double price,
  required bool stale,
}) {
  final submitted = DateTime.now().toUtc().subtract(
    Duration(hours: stale ? 26 : 1),
  );
  return Offer({
    'id': id,
    'commodity_master_id': 1,
    'vendor_profile_id': vendorId,
    'price': price,
    'availability': 'Available',
    'verification_status': 'Verified',
    'comparison_eligible': !stale,
    'submitted_at': submitted.toIso8601String(),
    'eligible_until': submitted
        .add(const Duration(hours: 24))
        .toIso8601String(),
    if (stale) 'exclusion_reasons': ['Stale listing'],
    'quantity_basis': 'Kilogram',
    'unit': 'kg',
    'option_label': '1 kg',
  });
}

ConsumerStore makeStore(Commodity commodity, List<Offer> offers) {
  final store = ConsumerStore();
  store.commodities = [commodity];
  store.offers = offers;
  store.vendors = [
    for (final offer in offers)
      Vendor({
        'id': offer.vendorId,
        'business_name': 'Vendor ${offer.vendorId}',
        'stall': {'stall_number': offer.vendorId},
      }),
  ];
  return store;
}

void main() {
  testWidgets(
    'comparison includes fresh offers and excludes stale listings',
    (tester) async {
      final commodity = makeCommodity();
      final low = makeOffer(id: 1, vendorId: 1, price: 100, stale: false);
      final high = makeOffer(id: 2, vendorId: 2, price: 150, stale: false);
      final stale = makeOffer(id: 3, vendorId: 3, price: 1, stale: true);
      final store = makeStore(commodity, [low, high, stale]);
      addTearDown(store.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CompareScreen(store: store, initial: commodity),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Vendor prices (2)'), findsOneWidget);
      expect(find.textContaining(low.money, findRichText: true), findsOneWidget);
      expect(find.textContaining(high.money, findRichText: true), findsOneWidget);
      expect(find.text(stale.money), findsNothing);
      expect(find.text('Vendor 1'), findsOneWidget);
      expect(find.text('Vendor 2'), findsOneWidget);
      expect(find.text('Vendor 3'), findsNothing);
    },
  );

  testWidgets('all-stale offers show the insufficient current offers state', (
    tester,
  ) async {
    final commodity = makeCommodity();
    final stale = makeOffer(id: 1, vendorId: 1, price: 1, stale: true);
    final store = makeStore(commodity, [stale]);
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompareScreen(store: store, initial: commodity),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vendor prices (0)'), findsOneWidget);
    expect(find.text('No available listings'), findsOneWidget);
    expect(find.text('Lowest posted price'), findsNothing);
  });
}
