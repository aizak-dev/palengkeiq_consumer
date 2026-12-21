import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:palengkeiq_consumer/app/consumer_theme.dart';
import 'package:palengkeiq_consumer/core/network/api_client.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/dashboard/dashboard_shell.dart';
import 'package:palengkeiq_consumer/features/market/market_widgets.dart';

void main() {
  testWidgets('current categories and subcategories follow refresh', (tester) async {
    tester.view.physicalSize = const Size(600, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var renamed = false;
    final api = ApiClient(client: MockClient((r) async {
      Object result;
      if (r.url.path.endsWith('/catalog')) {
        result = {
          'categories': [
            {'name': 'Beef'}, {'name': 'Chicken'}, {'name': 'Pork'},
            {'name': 'Meat & Poultry'}, {'name': 'Fish & Seafood'},
          ],
          'commodities': [
            {'id': 1, 'official_name': 'Beef Cubes', 'category': renamed ? 'Meat Products' : 'Meat & Poultry', 'subcategory': 'Beef', 'unit': 'kg'},
            {'id': 2, 'official_name': 'Chicken Wings', 'category': renamed ? 'Meat Products' : 'Meat & Poultry', 'subcategory': 'Chicken', 'unit': 'kg'},
            {'id': 3, 'official_name': 'Milkfish', 'category': 'Fish & Seafood', 'subcategory': 'Fish', 'unit': 'kg'},
          ],
        };
      } else if (r.url.path.endsWith('/listings')) {
        result = {'data': [
          for (var id = 1; id <= 3; id++)
            {'id': id, 'commodity_master_id': id, 'vendor_profile_id': 7, 'price': 100,
              'availability': 'Available', 'unit': 'kg'},
        ], 'last_page': 1};
      } else {
        result = {'data': [], 'last_page': 1};
      }
      return http.Response(jsonEncode(result), 200);
    }));
    final store = ConsumerStore(api: api);
    addTearDown(store.dispose);
    await store.refresh();
    expect(store.categories, ['Fish & Seafood', 'Meat & Poultry']);
    expect(store.commodities.first.categoryLabel, 'Meat & Poultry · Beef');
    await tester.pumpWidget(MaterialApp(theme: consumerTheme(), home: DashboardShell(store: store)));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Browse')));
    await tester.pumpAndSettle();
    Finder chip(String name) => find.widgetWithText(ChoiceChip, name);
    expect(chip('Beef'), findsNothing);
    await tester.tap(find.text('Meat & Poultry').first);
    await tester.pumpAndSettle();
    expect(chip('All'), findsOneWidget);
    expect(chip('Beef'), findsOneWidget);
    await tester.tap(chip('Beef'));
    await tester.pumpAndSettle();
    List<String> names() => tester.widgetList<CommodityCard>(find.byType(CommodityCard))
        .map((c) => c.commodity.name).toList();
    expect(names(), ['Beef Cubes']);
    await tester.tap(find.text('Fish & Seafood').first);
    await tester.pumpAndSettle();
    expect(names(), ['Milkfish']);
    expect(chip('Beef'), findsNothing);
    await tester.tap(find.text('Meat & Poultry').first);
    await tester.pumpAndSettle();
    await tester.tap(chip('Beef'));
    renamed = true;
    await store.refresh();
    await tester.pumpAndSettle();
    expect(find.text('Meat & Poultry'), findsNothing);
    expect(find.text('Meat Products'), findsWidgets);
    expect(names(), hasLength(3), reason: 'Removed category selections reset to All');
    await tester.tap(find.text('Meat Products').first);
    await tester.pumpAndSettle();
    expect(names(), hasLength(2));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
