import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:palengkeiq_consumer/core/models/market.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/market/compare_screen.dart';

void main() {
  testWidgets(
    'Vendor prices show eligible offers with optional attributes omitted',
    (tester) async {
      final now = DateTime.now();
      final commodity = Commodity({
        'id': 209,
        'official_name': 'Milkfish',
        'category': 'Fish & Seafood',
        'unit': 'kg',
        'quantity_basis': 'Kilogram',
      });

      Offer listing(
        int vendor,
        String price, {
        String specification = '209',
        bool stale = false,
      }) => Offer({
        'id': vendor,
        'vendor_profile_id': vendor,
        'commodity_master_id': 209,
        'price': price,
        'availability': 'Available',
        'verification_status': 'Verified',
        'comparison_eligible': !stale,
        'submitted_at': now
            .subtract(Duration(hours: stale ? 25 : 1))
            .toIso8601String(),
        'eligible_until': now
            .add(Duration(hours: stale ? -1 : 23))
            .toIso8601String(),
        'specification_key': specification,
        'specification': {
          'unit': {'name': 'kg', 'abbreviation': 'kg'},
          'quantity_basis': {'name': 'Kilogram', 'equivalent_label': '1 kg'},
        },
      });

      final store = ConsumerStore()
        ..commodities = [commodity]
        ..vendors = [
          for (var id = 1; id <= 4; id++)
            Vendor({'id': id, 'business_name': 'Stall $id'}),
        ]
        ..offers = [
          listing(1, '100.00'),
          listing(2, '120.00'),
          listing(3, '85.00', specification: '209:2:4:0:52'),
          listing(4, '75.00', stale: true),
        ];
      addTearDown(store.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CompareScreen(
              store: store,
              initial: commodity,
              active: false,
            ),
          ),
        ),
      );

      expect(find.text('Vendor prices (2)'), findsOneWidget);
      expect(find.textContaining('100.00', findRichText: true), findsOneWidget);
      expect(find.textContaining('120.00', findRichText: true), findsOneWidget);
      expect(find.text('Stall 3'), findsNothing);
      expect(find.text('Stall 4'), findsNothing);
    },
  );
}
