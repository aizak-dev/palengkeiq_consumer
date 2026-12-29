import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:palengkeiq_consumer/core/models/market.dart';
import 'package:palengkeiq_consumer/core/network/api_client.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/market/market_widgets.dart';
import 'package:palengkeiq_consumer/features/market/vendor_screen.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAACklEQVR4nGMAAQAABQABDQottAAAAABJRU5ErkJggg==',
);

void main() {
  final commodity = Commodity({
    'id': 1,
    'official_name': 'Tilapia',
    'category': 'Fish & Seafood',
  });
  final vendor = Vendor({
    'id': 7,
    'business_name': 'Fresh Catch',
    'profile_image_url': '/api/consumer/vendors/7/photo/80',
  });
  final offer = Offer({
    'id': 10,
    'vendor_profile_id': 7,
    'commodity_master_id': 1,
    'vendor_image': {'attachment_id': 81},
  });

  testWidgets('vendor screen displays the profile and public listing photos', (
    tester,
  ) async {
    final requested = <String>[];
    final store = ConsumerStore(
      api: ApiClient(client: MockClient((request) async {
        requested.add(request.url.path);
        return http.Response.bytes(_png, 200, headers: {
          'content-type': 'image/png',
        });
      })),
    )
      ..commodities = [commodity]
      ..vendors = [vendor]
      ..offers = [offer];
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(home: VendorScreen(store: store, vendor: vendor)),
    );
    await tester.pumpAndSettle();

    expect(requested, unorderedEquals([
      '/api/consumer/vendors/7/photo/80',
      '/api/consumer/listings/10/image/81',
    ]));
    final images = tester.widgetList<Image>(find.byType(Image));
    expect(images.map((image) => image.semanticLabel), unorderedEquals([
      'Profile photo of Fresh Catch',
      'Vendor photo of Tilapia',
    ]));
    expect(images.every((image) => image.image is MemoryImage), isTrue);
  });

  testWidgets('commodity card and details use only the catalog asset', (
    tester,
  ) async {
    final requested = <String>[];
    final store = ConsumerStore(
      api: ApiClient(client: MockClient((request) async {
        requested.add(request.url.path);
        return http.Response.bytes(_png, 200);
      })),
    )
      ..commodities = [commodity]
      ..offers = [offer];
    addTearDown(store.dispose);
    final app = MaterialApp(
      home: Scaffold(
        body: MarketHighlightCard(
          store: store,
          commodity: commodity,
          stallOffers: [offer],
          onTap: () {},
        ),
      ),
    );

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    expect(tester.widget<Image>(find.byType(Image)).image, isA<AssetImage>());

    await tester.pumpWidget(MaterialApp(
      home: CommodityListingsScreen(
        store: store,
        commodity: commodity,
        initialOfferId: offer.id,
        recordOpening: false,
      ),
    ));
    await tester.pumpAndSettle();

    final headerImage = find.descendant(
      of: find.byType(CommodityHeader),
      matching: find.byType(Image),
    );
    expect(tester.widget<Image>(headerImage).image, isA<AssetImage>());
    expect(requested, isEmpty);
  });
}
