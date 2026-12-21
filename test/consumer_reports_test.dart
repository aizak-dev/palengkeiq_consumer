import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:palengkeiq_consumer/core/models/market.dart';
import 'package:palengkeiq_consumer/core/network/api_client.dart';
import 'package:palengkeiq_consumer/core/state/consumer_store.dart';
import 'package:palengkeiq_consumer/features/account/account_screens.dart';

void main() {
  late ConsumerStore store;
  late Offer offer;
  late Commodity commodity;

  setUp(() {
    store = ConsumerStore();
    offer = Offer({
      'id': 10,
      'vendor_profile_id': 7,
      'commodity_master_id': 1,
      'business_name': 'Sample Stall',
      'price': 125.50,
      'specification': {
        'unit': {'name': 'Kilogram'},
        'quantity_basis': {'name': 'per kilogram'},
      },
      'stall_location': {'stall_number': 'A-4', 'block': 'Block A'},
      'updated_at': '2026-12-16T10:00:00+08:00',
      'version': 1,
    });
    commodity = Commodity({
      'id': 1,
      'official_name': 'Tilapia',
      'standardized_name': 'Tilapia',
    });
  });

  tearDown(() => store.dispose());

  Future<void> pumpReport(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ReportPanel(
              store: store,
              offer: offer,
              commodity: commodity,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('guests see the sign-in gate and cannot submit', (tester) async {
    await pumpReport(tester);

    expect(
      find.text('Sign in to submit a report.'),
      findsOneWidget,
    );
    expect(find.text('Submit report'), findsNothing);
    expect(find.textContaining('₱125.50'), findsOneWidget);
    expect(find.text('Sample Stall'), findsOneWidget);
  });

  testWidgets('authenticated form shows the report fields', (
    tester,
  ) async {
    store.user = {'id': 25, 'role': 'consumer'};
    await pumpReport(tester);

    expect(
      find.text(
        'Your report will be shared with the vendor as feedback. The vendor may review and update the listing if necessary.',
      ),
      findsNothing,
    );
    expect(find.text('Pending Review'), findsNothing);
    expect(find.text('Market Administrator'), findsNothing);
    expect(find.text('Actual selling price'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect Commodity Image (unavailable)'), findsOneWidget);
    expect(find.text('Submit report'), findsOneWidget);
  });

  testWidgets('shows vendor submission confirmation only after API success', (
    tester,
  ) async {
    store.dispose();
    store = ConsumerStore(
      api: ApiClient(
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'report': {
                'id': 30,
                'reference_id': 'CR-30',
                'status': 'Submitted',
              },
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    store.user = {'id': 25, 'role': 'consumer'};
    await pumpReport(tester);

    const successMessage =
        'Your report has been successfully submitted to the vendor.';
    expect(find.text(successMessage), findsNothing);
    await tester.enterText(find.byType(TextFormField).at(0), '150');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'The face-to-face price was higher for the same selling basis.',
    );
    await tester.ensureVisible(find.text('Submit report'));
    await tester.tap(find.text('Submit report'));
    await tester.pumpAndSettle();

    expect(find.text(successMessage), findsOneWidget);
    expect(find.text('Submitted'), findsOneWidget);
  });

  test('both report types use the selected listing API contract', () async {
    store.dispose();
    final requestBodies = <String>[];
    var responseId = 20;
    store = ConsumerStore(
      api: ApiClient(
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path.endsWith('/reports'), isTrue);
          requestBodies.add(request.body);
          final id = responseId++;
          return http.Response(
            jsonEncode({
              'report': {
                'id': id,
                'reference_id': 'CR-$id',
                'status': 'Submitted',
              },
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    store.user = {'id': 25, 'role': 'consumer'};

    final priceReport = await store.submitReport(
      offer: offer,
      reportType: 'Price Discrepancy',
      description: 'The face-to-face price was higher.',
      requestId: 'request-price',
      consumerReportedPrice: 150,
      evidenceBytes: [1, 2, 3],
      evidenceFileName: 'evidence.jpg',
    );
    final imageReport = await store.submitReport(
      offer: offer,
      reportType: 'Incorrect Commodity Image',
      description: 'The listed image shows a different fish.',
      requestId: 'request-image',
      vendorImageAttachmentId: '55',
    );

    expect(priceReport['status'], 'Submitted');
    expect(imageReport['status'], 'Submitted');
    expect(requestBodies, hasLength(2));
    expect(requestBodies[0], contains('listing_id'));
    expect(requestBodies[0], contains('10'));
    expect(requestBodies[0], contains('Price Discrepancy'));
    expect(requestBodies[0], contains('consumer_reported_price'));
    expect(requestBodies[0], contains('150.00'));
    expect(requestBodies[0], contains('supporting_evidence'));
    expect(requestBodies[1], contains('listing_id'));
    expect(requestBodies[1], contains('Incorrect Commodity Image'));
    expect(requestBodies[1], contains('vendor_image_attachment_id'));
    expect(requestBodies[1], contains('55'));
    expect(requestBodies[1], isNot(contains('consumer_reported_price')));
    expect(requestBodies.join(), isNot(contains('consumer_id')));
    expect(requestBodies.join(), isNot(contains('vendor_id')));
  });

  testWidgets('report history is newest first and retains historical statuses', (
    tester,
  ) async {
    store.dispose();
    store = ConsumerStore(
      api: ApiClient(
        client: MockClient((request) async {
          expect(request.url.path.endsWith('/reports'), isTrue);
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 11,
                  'commodity_name': 'Older Tilapia',
                  'vendor_name': 'Old Stall',
                  'report_type': 'Price Discrepancy',
                  'created_at': '2026-12-15T08:00:00+08:00',
                  'status': 'Under Verification',
                },
                {
                  'id': 12,
                  'commodity_name': 'Newer Rice',
                  'vendor_name': 'New Stall',
                  'report_type': 'Incorrect Commodity Image',
                  'created_at': '2026-12-16T09:00:00+08:00',
                  'status': 'Submitted',
                },
              ],
              'last_page': 1,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    store.user = {'id': 25, 'role': 'consumer'};

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: ReportsPanel(store: store)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Reports'), findsOneWidget);
    expect(find.text('Submitted'), findsOneWidget);
    expect(find.text('Under Verification'), findsOneWidget);
    expect(find.text('Pending Review'), findsNothing);
    expect(find.text('Resolved'), findsNothing);
    expect(find.text('Dismissed'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Newer Rice')).dy,
      lessThan(tester.getTopLeft(find.text('Older Tilapia')).dy),
    );
  });
}
