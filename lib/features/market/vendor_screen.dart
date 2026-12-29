import 'package:flutter/material.dart';

import '../../core/models/market.dart';
import '../../core/state/consumer_store.dart';
import '../../core/widgets/consumer_ui.dart';
import '../../core/widgets/market_photo.dart';
import 'market_widgets.dart';

void openVendor(BuildContext context, ConsumerStore store, Vendor vendor) {
  attempt(context, () => store.viewed(vendor.id));
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => VendorScreen(store: store, vendor: vendor),
    ),
  );
}

class VendorScreen extends StatelessWidget {
  final ConsumerStore store;
  final Vendor vendor;

  const VendorScreen({super.key, required this.store, required this.vendor});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final vendor = store.vendor(this.vendor.id) ?? this.vendor;
      final grouped = <String, List<Offer>>{};
      for (final offer in store.offers.where(
        (offer) => offer.vendorId == vendor.id,
      )) {
        final commodity = store.commodity(offer.commodityId);
        final key = commodity?.groupKey ?? offer.commodityId;
        grouped.putIfAbsent(key, () => []).add(offer);
      }
      final commodityGroups = [
        for (final entry in grouped.entries)
          if (store.commodityForGroupKey(entry.key) case final commodity?)
            (commodity: commodity, offers: entry.value),
      ];

      return Scaffold(
        backgroundColor: surfaceColor,
        appBar: AppBar(backgroundColor: surfaceColor, title: const Text('Vendor profile')),
        body: RefreshIndicator(
          onRefresh: store.refresh,
          child: SafeArea(
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: orangeLight, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        VendorProfilePhoto(store: store, vendor: vendor, size: 56),
                        const SizedBox(width: 12),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(vendor.name, style: type(23, weight: FontWeight.w800, height: 1.15)),
                            if (optionalValue(vendor.data['category']) case final category?)
                              Text(category, style: type(16)),
                            const SizedBox(height: 3),
                            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Glyph('map', size: 16),
                              const SizedBox(width: 4),
                              Expanded(child: Text(
                                vendor.location.isEmpty ? 'Calapan City Public Market' : vendor.location,
                                style: type(15))),
                            ]),
                          ],
                        )),
                        FavoriteButton(store: store, vendor: vendor),
                      ]),
                      const Divider(height: 22, color: orangeBorder),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Icons.signpost_outlined, size: 28, color: orange),
                        const SizedBox(width: 10),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Landmark', style: type(17, weight: FontWeight.w700)),
                            Text(vendor.directions.isEmpty
                                ? 'No customer directions provided yet.' : vendor.directions,
                              style: type(15, height: 1.35)),
                          ],
                        )),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Flexible(child: Text('Current commodities', style: type(19, weight: FontWeight.w800))),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
                    decoration: BoxDecoration(color: availableBackground,
                      borderRadius: BorderRadius.circular(99)),
                    child: Text('${commodityGroups.length}', style: type(12,
                      color: availableColor, weight: FontWeight.w700))),
                ]),
                const SizedBox(height: 8),
                for (final group in commodityGroups)
                  for (final offer in group.offers)
                    _VendorListingRow(store: store,
                      commodity: store.commodity(offer.commodityId) ?? group.commodity,
                      offer: offer),
                if (commodityGroups.isEmpty)
                  const Empty(
                    'No public listings yet',
                    'Pull down to check for newly published commodities.',
                  ),
                const SizedBox(height: 12),
                const Note(
                  'Reference information only. Buying, inspection, payment, and tawad happen face-to-face at the public market.'),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class VendorProfilePhoto extends StatelessWidget {
  final ConsumerStore store;
  final Vendor? vendor;
  final double size;

  const VendorProfilePhoto({
    super.key,
    required this.store,
    required this.vendor,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Center(child: Glyph('stall', size: size <= 44 ? 28 : 32));
    final vendor = this.vendor;
    final path = vendor?.profilePhotoPath;
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: vendor == null || path == null
          ? fallback
          : MarketPhoto(
              store: store,
              path: path,
              semanticLabel: 'Profile photo of ${vendor.name}',
              fallback: fallback,
            ),
    );
  }
}

class _VendorListingRow extends StatelessWidget {
  final ConsumerStore store;
  final Commodity commodity;
  final Offer offer;
  const _VendorListingRow({required this.store, required this.commodity, required this.offer});

  @override
  Widget build(BuildContext context) {
    final stale = offer.isStale(DateTime.now());
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
    final status = stale ? 'Awaiting update'
        : offer.availability == 'Limited Availability' ? 'Limited' : offer.availability;
    final color = stale ? limitedColor : offer.availability == 'Available'
        ? availableColor : limitedColor;
    return Material(
      color: surfaceColor,
      child: InkWell(
        onTap: () => openListingDetails(context, store, commodity, offer),
        child: Container(
          constraints: const BoxConstraints(minHeight: 74),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: line))),
          child: Row(children: [
            SizedBox(
              width: 80,
              child: CommodityVisual(
                commodity: commodity,
                store: store,
                offer: offer,
                height: 60,
                radius: 10,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(commodityTitle(commodity), style: type(18, weight: FontWeight.w800, height: 1.2)),
              const SizedBox(height: 3),
              Row(children: [
                Icon(stale ? Icons.schedule : Icons.circle, size: stale ? 13 : 7, color: color),
                const SizedBox(width: 4),
                Expanded(child: Text(status, style: type(14, color: muted))),
              ]),
              if (largeText)
                Text(stale ? '—' : '${offer.money} / ${offer.explicitUnit ?? commodity.refOptional('unit') ?? ''}',
                  style: type(14, color: stale ? muted : priceColor, weight: FontWeight.w600)),
            ])),
            const SizedBox(width: 6),
            if (!largeText) Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(stale ? '—' : offer.money,
                style: type(19, color: stale ? muted : priceColor, weight: FontWeight.w600)),
              if (!stale) Text('/ ${offer.explicitUnit ?? commodity.refOptional('unit') ?? ''}',
                style: type(13, color: muted)),
            ]),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, size: 19, color: muted),
          ]),
        ),
      ),
    );
  }
}
