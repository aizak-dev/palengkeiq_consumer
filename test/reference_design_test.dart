import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:palengkeiq_consumer/app/consumer_theme.dart';
import 'package:palengkeiq_consumer/core/models/market.dart';
import 'package:palengkeiq_consumer/core/network/api_client.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/dashboard/dashboard_shell.dart';
import 'package:palengkeiq_consumer/features/market/market_widgets.dart';

void main() {
  for (final width in [360.0, 320.0]) {
    testWidgets('reference screens and navigation fit $width', (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final fontFile = File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf');
      if (fontFile.existsSync()) {
        final loader = FontLoader('Roboto')
          ..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())));
        await loader.load();
      }
      final iconFile = File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      if (iconFile.existsSync()) {
        final loader = FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(iconFile.readAsBytesSync())));
        await loader.load();
      }
      tester.view.physicalSize = Size(width, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = ApiClient(client: MockClient((request) async {
        if (request.method == 'POST') return http.Response('{"recorded":1}', 201);
        return http.Response(jsonEncode({
          'data': [
            for (var i = 0; i < 3; i++)
              {'price': 880 - i * 20, 'recorded_at': DateTime.now().toUtc().subtract(Duration(days: i)).toIso8601String()},
          ], 'last_page': 1,
        }), 200);
      }));
      final store = ConsumerStore(api: api)
        ..loading = false
        ..categories = ['Fish & Seafood'];
      final names = ['Alimango', 'Alimasag', 'Bangus', 'Galunggong', 'Hipon', 'Tilapia'];
      store.commodities = [
        for (var i = 0; i < names.length; i++)
          Commodity({'id': i + 1, 'official_name': names[i],
            'category': 'Fish & Seafood', 'unit': 'kg', 'quantity_basis': '1 kg'}),
      ];
      final vendor = Vendor({'id': 7, 'business_name': 'Calapan Fresh Catch',
        'category': 'Fish & Seafood', 'customer_directions': 'Beside the main entrance'});
      store.vendors = [vendor];
      store.offers = [
        for (var i = 0; i < names.length; i++)
          Offer({'id': i + 1, 'commodity_master_id': i + 1, 'vendor_profile_id': 7,
            'price': [880, 480, 180, 220, 350, 150][i], 'availability': i == 3 ? 'Limited Availability' : 'Available',
            'submitted_at': DateTime.now().toUtc().subtract(const Duration(hours: 1)).toIso8601String(),
            'eligible_until': DateTime.now().toUtc().add(const Duration(hours: 23)).toIso8601String(),
            'unit': 'kg', 'quantity_basis': '1 kg'}),
      ];
      addTearDown(store.dispose);
      final boundary = GlobalKey();
      Future<void> capture(String name) async {
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          for (final asset in ['alimango', 'alimasag', 'milkfish', 'round_scad', 'shrimp', 'tilapia']) {
            await precacheImage(AssetImage('assets/commodities/$asset.png'), boundary.currentContext!);
          }
          await precacheImage(const AssetImage('assets/images/consumer-hero.png'), boundary.currentContext!);
        });
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: name);
        await tester.runAsync(() async {
          final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await render.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('verification/reference-$name-${width.toInt()}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      Widget wrap(Widget child) => RepaintBoundary(key: boundary,
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: consumerTheme(), home: child));
      await tester.pumpWidget(wrap(DashboardShell(store: store)));
      await capture('home');
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Browse')));
      await capture('browse');
      await tester.tap(find.byWidgetPredicate((w) =>
        w is CommodityCard && w.commodity.id == '1'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(CommodityListingsScreen), findsOneWidget);
      expect(find.text('Price & availability'), findsNothing);
      await capture('vendor-card-collapsed');
      await tester.tap(find.byKey(const ValueKey('vendor-toggle-7')));
      await tester.pumpAndSettle();
      expect(find.textContaining('₱880.00', findRichText: true), findsOneWidget);
      expect(find.text('Today'), findsNothing);
      await capture('details-collapsed');
      await tester.ensureVisible(find.text('Price History'));
      await tester.tap(find.text('Price History'));
      await capture('details');
      expect(find.text('Today'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View vendor profile'));
      await capture('vendor');
      expect(find.text('Report incorrect information'), findsNothing);
      await tester.tap(find.text('Alimasag').first);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CommodityListingsScreen>(
          find.byType(CommodityListingsScreen),
        ).initialOfferId,
        '2',
      );
      expect(find.text('Today'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Price History'));
      await tester.tap(find.text('Price History'));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await capture('details-large-text');
      await tester.ensureVisible(find.text('View vendor profile'));
      await tester.tap(find.text('View vendor profile'));
      await capture('vendor-large-text');
      expect(tester.takeException(), isNull);
      tester.platformDispatcher.textScaleFactorTestValue = 1;
      store.vendors.add(Vendor({'id': 8, 'business_name': 'Another Fresh Catch'}));
      store.offers = [
        ...store.offers,
        Offer({
          ...store.offers.first.data, 'id': 100, 'vendor_profile_id': 8, 'price': 900,
        }),
      ];
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(wrap(DashboardShell(store: store)));
      await tester.pumpAndSettle();
      await tester.tap(find.byWidgetPredicate((w) =>
        w is MarketHighlightCard && w.commodity.id == '1'));
      await capture('vendor-selection');
      store.offers = [
        for (final offer in store.offers)
          offer.id == '1' ? Offer({
            ...offer.data, 'submitted_at': DateTime.now().toUtc().subtract(const Duration(days: 3)).toIso8601String(),
            'eligible_until': DateTime.now().toUtc().subtract(const Duration(days: 2)).toIso8601String(),
          }) : offer,
      ];
      store.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('vendor-toggle-7')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('vendor-toggle-8')));
      await capture('vendor-card-expanded-fresh');
      expect(find.byType(DropdownButton<String>), findsNothing);
      expect(find.byType(ExpansionTile), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
