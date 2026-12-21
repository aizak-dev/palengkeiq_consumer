import 'package:flutter_test/flutter_test.dart';
import 'package:palengkeiq_consumer/core/models/market.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';

void main() {
  test('consumer commodity identity remains the standardized name', () {
    final commodity = Commodity({
      'official_name': 'Tomato',
      'standardized_name': 'Tomato',
      'local_name': 'Kamatis',
    });

    expect(commodity.name, 'Tomato');
    expect(commodity.local, 'Kamatis');
  });

  test('same vendor options are one browse stall and one commodity group', () {
    final store = ConsumerStore();
    final commodity = Commodity({
      'id': 1,
      'official_name': 'Banana Leaves',
      'local_name': 'Dahon ng Saging',
      'category': 'Vegetables',
      'quantity_basis': '1',
      'unit': 'kg',
    });
    final secondMaster = Commodity({
      'id': 2,
      'official_name': 'Banana Leaves',
      'local_name': 'Dahon ng Saging',
      'category': 'Vegetables',
      'quantity_basis': '1',
      'unit': 'kg',
    });
    store.commodities = [commodity, secondMaster];
    store.offers = [
      Offer({
        'id': 10,
        'commodity_master_id': 1,
        'vendor_profile_id': 7,
        'price': 120,
        'availability': 'Available',
        'specification': {
          'unit': {'name': 'Kilogram', 'abbreviation': 'kg'},
          'quantity_basis': {'name': 'Kilogram', 'equivalent_label': '1 kg'},
        },
      }),
      Offer({
        'id': 11,
        'commodity_master_id': 2,
        'vendor_profile_id': 7,
        'price': 200,
        'availability': 'Available',
        'specification': {
          'unit': {'name': 'Kilogram', 'abbreviation': 'kg'},
          'quantity_basis': {'name': 'Kilogram', 'equivalent_label': '1 kg'},
        },
      }),
    ];

    expect(store.commodityGroups, hasLength(1));
    final options = store.groupListings(store.commodityGroups.single);
    expect(options, hasLength(2));
    expect(options.map((offer) => offer.vendorId).toSet(), {'7'});
    expect(options.map((offer) => offer.id), {'10', '11'});
  });

  test('retired pack and gram offers are not supported', () {
    final commodity = Commodity({
      'id': 1,
      'official_name': 'Fern',
      'category': 'Vegetables',
      'quantity_basis': 'Kilogram',
      'unit': 'kg',
    });
    final pack = Offer({
      'id': 20,
      'commodity_master_id': 1,
      'price': 100,
      'availability': 'Available',
      'specification': {
        'unit': {'name': 'Pack', 'abbreviation': 'pack'},
        'quantity_basis': {
          'name': 'Pack',
          'equivalent_label': '1 pack',
        },
      },
    });
    final gram = Offer({
      'id': 21,
      'commodity_master_id': 1,
      'price': 20,
      'availability': 'Available',
      'specification': {
        'unit': {'name': 'g', 'abbreviation': 'g'},
        'quantity_basis': {
          'name': '100 grams',
          'equivalent_label': '100 g',
        },
      },
    });

    expect(pack.supportedSellingBasis, isFalse);
    expect(gram.supportedSellingBasis, isFalse);
    expect(pack.exclusions(commodity, DateTime(2026, 12, 2)),
        contains('Unsupported selling option'));
  });
}
