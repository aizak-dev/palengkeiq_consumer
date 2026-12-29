import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/models/market.dart';
import '../../core/commodity_images.dart';
import '../../core/state/consumer_store.dart';
import '../../core/widgets/consumer_ui.dart';
import '../../core/widgets/market_photo.dart';
import '../account/account_screens.dart';
import 'compare_screen.dart';
import 'vendor_screen.dart';

class CommodityCard extends StatelessWidget {
  final ConsumerStore store;
  final Commodity commodity;

  const CommodityCard({
    super.key,
    required this.store,
    required this.commodity,
  });

  @override
  Widget build(BuildContext context) => MarketHighlightCard(
    store: store,
    commodity: commodity,
    onTap: () => openCommodity(context, store, commodity),
  );
}

String _commodityCategoryIcon(String category) => switch (category) {
  'Fish & Seafood' || 'Seafood' => 'Seafood',
  'Beef' || 'Pork' || 'Meat' => 'Meat',
  'Chicken' || 'Poultry' => 'Poultry',
  'Vegetables' || 'Fruits' => category,
  _ => 'Other Fresh Products',
};

class CommodityVisual extends StatelessWidget {
  final Commodity commodity;
  final double height;
  final double radius;
  final String? imageAsset;
  final ConsumerStore? store;
  final Offer? offer;

  const CommodityVisual({
    super.key,
    required this.commodity,
    this.height = 96,
    this.radius = 0,
    this.imageAsset,
    this.store,
    this.offer,
  });

  @override
  Widget build(BuildContext context) {
    final asset = imageAsset ??
        commodityImageAsset(
          commodity.name,
          commodity.category,
          commodity.localName,
        );
    final fallback = Glyph(
      _commodityCategoryIcon(commodity.category),
      size: height >= 140 ? 56 : 42,
    );

    final catalogVisual = Center(
      child: asset == null
          ? fallback
          : Image.asset(
              asset,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
    final store = this.store;
    final path = offer?.vendorImagePath;

    return Container(
      width: double.infinity,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: commodityBackdrop(asset),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: store == null || path == null
          ? catalogVisual
          : MarketPhoto(
              store: store,
              path: path,
              semanticLabel: 'Vendor photo of ${commodityTitle(commodity)}',
              fallback: catalogVisual,
            ),
    );
  }
}

class CommodityCardGrid extends StatelessWidget {
  final List<Commodity> commodities;
  final Widget Function(BuildContext, Commodity) itemBuilder;

  const CommodityCardGrid({
    super.key,
    required this.commodities,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const spacing = 10.0;
      final columns = MediaQuery.textScalerOf(context).scale(14) > 22
          ? 1
          : constraints.maxWidth < 600
          ? 2
          : 3;
      final tileWidth =
          (constraints.maxWidth - spacing * (columns - 1)) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final commodity in commodities)
            SizedBox(
              width: tileWidth,
              child: itemBuilder(context, commodity),
            ),
        ],
      );
    },
  );
}

class MarketHighlightCard extends StatelessWidget {
  final ConsumerStore store;
  final Commodity commodity;
  final VoidCallback onTap;
  final List<Offer>? stallOffers;

  const MarketHighlightCard({
    super.key,
    required this.store,
    required this.commodity,
    required this.onTap,
    this.stallOffers,
  });

  @override
  Widget build(BuildContext context) {
    final listings = stallOffers ?? store.groupListings(commodity);
    final vendors = listings.map((offer) => offer.vendorId).toSet().length;
    return Material(
      color: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CommodityVisual(
                commodity: commodity,
                height: 92,
                radius: 9,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 5, 6, 3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(commodityTitle(commodity),
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: type(18, weight: FontWeight.w800, height: 1.1)),
                    Text(commodity.category,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: type(15, height: 1.3)),
                    const SizedBox(height: 3),
                    Row(children: [
                      const Glyph('stall', size: 15, color: orange),
                      const SizedBox(width: 4),
                      Expanded(child: Text(
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        stallOffers == null
                          ? '$vendors ${vendors == 1 ? 'vendor' : 'vendors'}'
                          : '${listings.length} selling options',
                        style: type(15, color: orange, weight: FontWeight.w600))),
                      const Icon(Icons.chevron_right, size: 17, color: orange),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String commodityTitle(Commodity commodity) {
  return commodity.name;
}

String _formatPrice(double price) => price == price.roundToDouble()
    ? price.toStringAsFixed(0)
    : price.toStringAsFixed(2);

String priceRangeLabel(Iterable<Offer> offers) {
  final prices =
      offers
          .map((offer) => offer.price)
          .whereType<double>()
          .where((price) => price.isFinite && price > 0)
          .toList()
        ..sort();
  if (prices.isEmpty) return 'Price not posted';
  final low = _formatPrice(prices.first);
  final high = _formatPrice(prices.last);
  return low == high ? '₱$low' : '₱$low–₱$high';
}

/// Price summaries on consumer surfaces include only offers currently
/// eligible for comparison. Per-listing cards can still show a last confirmed
/// price with an explicit warning.
String eligiblePriceRangeLabel(
  Iterable<Offer> offers,
  Commodity commodity,
  ConsumerStore store, {
  String fallback = 'See vendor offers',
}) {
  final now = DateTime.now();
  final eligible = offers.where((offer) {
    final actual = store.commodity(offer.commodityId) ?? commodity;
    return offer.eligible(actual, now);
  });
  final prices = eligible.toList();
  return prices.isEmpty ? fallback : priceRangeLabel(prices);
}

String confirmationDateLabel(Offer offer) =>
    offer.updated == null ? 'Date unavailable' : _manilaDateTime(offer.updated);

String relativeUpdateLabel(Offer offer) {
  final updated = offer.updated;
  if (updated == null) return 'Update time unavailable';
  final elapsed = DateTime.now().difference(updated);
  if (elapsed.isNegative || elapsed.inSeconds < 60) {
    return 'Updated just now';
  }
  if (elapsed.inHours < 1) return 'Updated ${elapsed.inMinutes} min ago';
  if (elapsed.inDays < 1) return 'Updated ${elapsed.inHours} hr ago';
  return 'Updated ${confirmationDateLabel(offer)}';
}

String vendorLocationLabel(Vendor vendor) {
  final stall = vendor.stall;
  final blockValue = optionalValue(stall['block']) ??
      [
        optionalValue(stall['zone']),
        optionalValue(stall['section']),
        optionalValue(stall['building']),
      ].whereType<String>().where((candidate) {
        return candidate.toLowerCase().startsWith('block ') ||
            RegExp(r'^[A-Za-z0-9]{1,3}$').hasMatch(candidate);
      }).firstOrNull;

  String? formatPart(dynamic rawValue, String prefix) {
    final value = optionalValue(rawValue);
    if (value == null) return null;

    final label = value
        .replaceFirst(RegExp('^$prefix\\s+', caseSensitive: false), '')
        .trim();
    if (label.isEmpty) return null;
    return '$prefix $label';
  }

  return [
    formatPart(blockValue, 'Block'),
    formatPart(stall['stall_number'], 'Stall'),
  ].whereType<String>().join(' · ');
}

class UpdateRequiredBadge extends StatelessWidget {
  const UpdateRequiredBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: limitedBackground,
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: orangeBorder),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.schedule_rounded, size: 16, color: limitedColor),
        const SizedBox(width: 4),
        Text(
          'Update Required',
          style: type(
            14,
            color: limitedColor,
            weight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

String compactOptionLabel(String label) {
  final compact = label.replaceAll(RegExp(r'\s+'), ' ').trim();
  return compact.length <= 42 ? compact : '${compact.substring(0, 39)}…';
}

String optionTitle(
  Offer offer,
  Commodity commodity,
  int index,
  int optionCount, [
  ConsumerStore? store,
]) {
  final actualCommodity = store?.commodity(offer.commodityId) ?? commodity;
  final label = offer.optionLabel(actualCommodity, index);
  if (optionCount > 1 && !label.startsWith('Option ')) {
    return 'Option ${index + 1} · $label';
  }
  return label;
}

void openListingDetails(
  BuildContext context,
  ConsumerStore store,
  Commodity commodity,
  Offer offer,
) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => CommodityListingsScreen(
        store: store,
        commodity: commodity,
        initialOfferId: offer.id,
      ),
    ),
  );
}

/// Open the unified commodity detail screen for every listing count.
void openCommodity(
  BuildContext context,
  ConsumerStore store,
  Commodity commodity,
) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => CommodityListingsScreen(
        store: store,
        commodity: commodity,
      ),
    ),
  );
}

class CommodityListingsScreen extends StatefulWidget {
  final ConsumerStore store;
  final Commodity commodity;
  final String? initialOfferId;
  final bool showHistoryOnOpen;
  final bool recordOpening;

  const CommodityListingsScreen({
    super.key,
    required this.store,
    required this.commodity,
    this.initialOfferId,
    this.showHistoryOnOpen = false,
    this.recordOpening = true,
  });

  @override
  State<CommodityListingsScreen> createState() =>
      _CommodityListingsScreenState();
}

class _CommodityListingsScreenState extends State<CommodityListingsScreen> {
  bool lowestFirst = true;
  final eventKey = ConsumerStore.activityKey();

  @override
  void initState() {
    super.initState();
    final initialOffer = widget.initialOfferId == null
        ? null
        : widget.store.offers
            .where((offer) => offer.id == widget.initialOfferId)
            .firstOrNull;
    if (initialOffer != null && widget.recordOpening) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(widget.store.recordDetailOpening(initialOffer, eventKey));
        }
      });
    }
  }

  double _lowestPrice(List<Offer> offers) {
    final prices = offers
        .map((offer) => offer.price)
        .whereType<double>()
        .where((price) => price.isFinite && price > 0)
        .toList();
    if (prices.isEmpty) return double.infinity;
    return prices.reduce((a, b) => a < b ? a : b);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: surfaceColor,
    appBar: AppBar(
      backgroundColor: surfaceColor,
      title: const Text('Commodity details'),
    ),
    bottomNavigationBar: ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final current = store.commodity(widget.commodity.id) ?? widget.commodity;
        final options = compatibleComparisonOptions(
          store,
          current,
          store.groupListings(current),
          DateTime.now(),
        );
        if (options.isEmpty) return const SizedBox.shrink();

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(),
                    body: SafeArea(
                      child: CompareScreen(
                        store: store,
                        initial: current,
                        onlyCompatibleInitialOptions: true,
                      ),
                    ),
                  ),
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: orange,
                foregroundColor: surfaceColor,
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(
                'Compare Prices',
                style: type(15, color: surfaceColor, weight: FontWeight.w800),
              ),
            ),
          ),
        );
      },
    ),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final current =
              widget.store.commodity(widget.commodity.id) ?? widget.commodity;
          final listings = widget.store.groupListings(current);
          final grouped = <String, List<Offer>>{};
          for (final offer in listings) {
            grouped.putIfAbsent(offer.vendorId, () => []).add(offer);
          }
          final entries = grouped.entries.toList()
            ..sort((a, b) {
              final result = _lowestPrice(a.value).compareTo(
                _lowestPrice(b.value),
              );
              return lowestFirst ? result : -result;
            });

          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            children: [
              CommodityHeader(commodity: current),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Vendor prices (${entries.length})',
                        style: type(17, weight: FontWeight.w800),
                      ),
                    ),
                    if (entries.length > 1)
                      TextButton.icon(
                        onPressed: () =>
                            setState(() => lowestFirst = !lowestFirst),
                        icon: const Icon(
                          Icons.sort_rounded,
                          size: 18,
                          color: orange,
                        ),
                        label: Text(
                          lowestFirst ? 'Lowest first' : 'Highest first',
                          style: type(13, color: orange, weight: FontWeight.w700),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          minimumSize: const Size(0, 40),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
                  child: VendorListingPanel(
                    key: ValueKey(entry.key),
                    store: widget.store,
                    commodity: current,
                    offers: entry.value,
                    initiallyExpanded: entry.value.any(
                      (offer) => offer.id == widget.initialOfferId,
                    ),
                    initialOfferId: widget.initialOfferId,
                    initialHistoryExpanded: widget.showHistoryOnOpen &&
                        entry.value.any(
                          (offer) => offer.id == widget.initialOfferId,
                        ),
                  ),
                ),
              if (entries.isEmpty)
                const Empty(
                  'No current listings',
                  'This commodity has no public vendor listings available.',
                ),
            ],
          );
        },
      ),
    ),
  );
}

class CommodityHeader extends StatelessWidget {
  final Commodity commodity;

  const CommodityHeader({super.key, required this.commodity});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AspectRatio(
        aspectRatio: 2.4,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: CommodityVisual(
            commodity: commodity,
            height: 130,
            radius: 12,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 8, 2, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              commodityTitle(commodity),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: type(24, weight: FontWeight.w800, height: 1.1),
            ),
            const SizedBox(height: 2),
            Text(
              commodity.categoryLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: type(16),
            ),
          ],
        ),
      ),
      const Divider(height: 24, indent: 2, endIndent: 2),
    ],
  );
}

class FavoriteButton extends StatelessWidget {
  final ConsumerStore store;
  final Vendor vendor;

  const FavoriteButton({super.key, required this.store, required this.vendor});

  @override
  Widget build(BuildContext context) {
    final isFavorite = store.favorites.contains(vendor.id);
    return IconButton(
      tooltip: isFavorite
          ? 'Remove ${vendor.name} from favorites'
          : 'Save ${vendor.name}',
      onPressed: () {
        if (!store.signedIn) {
          sheet(context, AuthPanel(store: store));
          return;
        }
        attempt(context, () => store.favorite(vendor.id));
      },
      icon: Icon(
        isFavorite ? Icons.favorite : Icons.favorite_border,
        size: 21,
        color: isFavorite ? soldOutColor : muted,
      ),
    );
  }
}

void openPriceHistory(
  BuildContext context, {
  required ConsumerStore store,
  required Offer offer,
  required Commodity commodity,
  bool recordDetail = false,
}) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => CommodityListingsScreen(
        store: store,
        commodity: commodity,
        initialOfferId: offer.id,
        showHistoryOnOpen: true,
        recordOpening: recordDetail,
      ),
    ),
  );
}

String _manilaDateTime(DateTime? date) {
  if (date == null) return 'Date unavailable';
  final manila = date.toUtc().add(const Duration(hours: 8));
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour = manila.hour % 12 == 0 ? 12 : manila.hour % 12;
  final minute = manila.minute.toString().padLeft(2, '0');
  final suffix = manila.hour >= 12 ? 'PM' : 'AM';
  return '${months[manila.month - 1]} ${manila.day}, ${manila.year} · '
      '$hour:$minute $suffix';
}

/// Compatibility constructor for callers that still open a single offer.
/// It displays the same unified commodity detail screen.
class ListingDetailScreen extends CommodityListingsScreen {
  final Offer offer;

  ListingDetailScreen({
    super.key,
    required super.store,
    required this.offer,
    required super.commodity,
    super.showHistoryOnOpen = false,
    super.recordOpening = true,
  }) : super(initialOfferId: offer.id);
}

/// Unified vendor card for commodity and focused listing detail flows.
class VendorListingPanel extends StatefulWidget {
  final ConsumerStore store;
  final Commodity commodity;
  final List<Offer> offers;
  final bool initiallyExpanded;
  final bool initialHistoryExpanded;
  final bool recordOnExpand;
  final String? initialOfferId;

  const VendorListingPanel({
    super.key,
    required this.store,
    required this.commodity,
    required this.offers,
    this.initiallyExpanded = false,
    this.initialHistoryExpanded = false,
    this.recordOnExpand = true,
    this.initialOfferId,
  });

  @override
  State<VendorListingPanel> createState() => _VendorListingPanelState();
}

class _VendorListingPanelState extends State<VendorListingPanel> {
  late bool expanded = widget.initiallyExpanded;
  late String? selectedOfferId = widget.initialOfferId;
  final recorded = <String>{};

  Offer? get selectedOffer {
    if (widget.offers.isEmpty) return null;
    return widget.offers
            .where((offer) => offer.id == selectedOfferId)
            .firstOrNull ??
        widget.offers.first;
  }

  Commodity _commodityFor(Offer offer) =>
      widget.store.commodity(offer.commodityId) ?? widget.commodity;

  @override
  void initState() {
    super.initState();
    if (widget.initialHistoryExpanded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openPriceHistory();
      });
    }
  }

  void _recordOfferOpenings() {
    if (!widget.recordOnExpand) return;
    for (final offer in widget.offers) {
      if (recorded.add(offer.id)) {
        unawaited(
          widget.store.recordDetailOpening(
            offer,
            ConsumerStore.activityKey(),
          ),
        );
      }
    }
  }

  void _toggleExpanded() {
    setState(() => expanded = !expanded);
    if (expanded) _recordOfferOpenings();
  }

  void _openPriceHistory() {
    final selected = selectedOffer;
    if (selected == null) return;
    sheet(
      context,
      SizedBox(
        height: MediaQuery.sizeOf(context).height * .42,
        child: PriceHistoryPanel(
          store: widget.store,
          offer: selected,
          commodity: _commodityFor(selected),
        ),
      ),
          );
  }

  void _selectOffer(Offer offer) {
    if (offer.id == selectedOfferId) return;
    setState(() => selectedOfferId = offer.id);
  }

  Widget _priceText(Offer offer, Commodity commodity, {double amountSize = 19, double unitSize = 13}) =>
      Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: offer.money,
              style: type(amountSize, color: priceColor, weight: FontWeight.w600),
            ),
            TextSpan(
              text: ' / ${offer.sellingBasis(commodity)}',
              style: type(unitSize, color: ink, weight: FontWeight.w400),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );

  Widget _availability(Offer offer) => offer.isStale(DateTime.now())
      ? const UpdateRequiredBadge()
      : StatusBadge(offer.availability);

  Widget _updatedLabel(Offer? offer) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.schedule_rounded, size: 14, color: muted),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          offer == null ? 'Update time unavailable' : relativeUpdateLabel(offer),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: type(13, color: muted, weight: FontWeight.w600),
        ),
      ),
    ],
  );

  Widget _updatedRow(Offer? offer) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 8, 0),
    child: _updatedLabel(offer),
  );

  Widget _optionRow(Offer offer, Offer selected) {
    final isSelected = offer.id == selected.id;
    final commodity = _commodityFor(offer);
    return Column(
      children: [
        InkWell(
          onTap: () => _selectOffer(offer),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  size: 22,
                  color: isSelected ? orange : muted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    offer.sellingBasis(commodity),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type(16, weight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 6),
                Text(offer.money, style: type(18, color: priceColor, weight: FontWeight.w800)),
                const SizedBox(width: 8),
                _availability(offer),
              ],
            ),
          ),
        ),
        const Divider(height: 1, indent: 40),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final offers = {for (final offer in widget.offers) offer.id: offer}.values.toList();
    final vendorId = offers.first.vendorId;
    final vendor = widget.store.vendor(vendorId);
    final selected = selectedOffer;
    final location = vendor == null ? '' : vendorLocationLabel(vendor);
    final singleOption = offers.length == 1;

    return Panel(
      padding: 6,
      radius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(10, 7, 4, 7),
            decoration: BoxDecoration(
              color: orangeLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                VendorProfilePhoto(
                  store: widget.store,
                  vendor: vendor,
                  size: 44,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: vendor == null ? null : () => openVendor(context, widget.store, vendor),
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                vendor?.name ?? 'Vendor unavailable',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: type(17, weight: FontWeight.w800),
                              ),
                            ),
                            const Icon(Icons.chevron_right, size: 20, color: ink),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (expanded)
                        InkWell(
                          onTap: vendor == null
                              ? null
                              : () => openVendor(context, widget.store, vendor),
                          child: Text(
                            'View vendor profile',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type(13, color: orange, weight: FontWeight.w500),
                          ),
                        )
                      else
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                location.isEmpty ? 'Location unavailable' : location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: type(13, color: muted),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                IconButton(
                  key: ValueKey('vendor-toggle-$vendorId'),
                  tooltip: expanded ? 'Collapse vendor options' : 'Expand vendor options',
                  onPressed: _toggleExpanded,
                  icon: Icon(expanded ? Icons.expand_less : Icons.expand_more, size: 24, color: orange),
                ),
              ],
            ),
          ),
          if (!expanded && selected != null)
            Container(
              margin: const EdgeInsets.fromLTRB(6, 6, 6, 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: singleOption
                  ? Row(
                      children: [
                        Expanded(child: _updatedLabel(selected)),
                        const SizedBox(width: 8),
                        _priceText(
                          selected,
                          _commodityFor(selected),
                          amountSize: 19,
                          unitSize: 13,
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.layers_outlined, size: 21, color: orange),
                            const SizedBox(width: 8),
                            Text(
                              offers.length == 1
                                  ? '1 selling option'
                                  : '${offers.length} selling options',
                              style: type(18, color: priceColor, weight: FontWeight.w800),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        _updatedLabel(selected),
                      ],
                    ),
            ),
          if (expanded && selected != null) ...[
            const SizedBox(height: 4),
            if (singleOption)
              Container(
                margin: const EdgeInsets.fromLTRB(6, 0, 6, 0),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _priceText(
                            selected,
                            _commodityFor(selected),
                            amountSize: 19,
                            unitSize: 13,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _availability(selected),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _updatedLabel(selected),
                  ],
                ),
              )
            else ...[
              for (final offer in offers) _optionRow(offer, selected),
              _updatedRow(selected),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _openPriceHistory,
                      icon: const Icon(Icons.history, size: 21),
                      label: Text('Price History', style: type(15, color: surfaceColor, weight: FontWeight.w700)),
                      style: FilledButton.styleFrom(
                        backgroundColor: orange,
                        foregroundColor: surfaceColor,
                        minimumSize: const Size(0, 43),
                        tapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        sheet(
                          context,
                          ReportPanel(
                            store: widget.store,
                            offer: selected,
                            commodity: _commodityFor(selected),
                          ),
                                                  );
                      },
                      icon: const Icon(Icons.flag_outlined, size: 21),
                      label: Text('Report Listing', style: type(15, weight: FontWeight.w700)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ink,
                        side: const BorderSide(color: line, width: 1.25),
                        minimumSize: const Size(0, 43),
                        tapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class PriceHistoryPanel extends StatefulWidget {
  final ConsumerStore store;
  final Offer offer;
  final Commodity commodity;

  const PriceHistoryPanel({
    super.key,
    required this.store,
    required this.offer,
    required this.commodity,
  });

  @override
  State<PriceHistoryPanel> createState() => _PriceHistoryPanelState();
}

class _PriceHistoryPanelState extends State<PriceHistoryPanel> {
  late Future<List<Json>> history = _loadHistory();

  Future<List<Json>> _loadHistory() async {
    final rows = await widget.store.api.pages(
      'listings/${widget.offer.id}/history',
    );
    rows.sort(
      (a, b) => ('${b['recorded_at']}').compareTo('${a['recorded_at']}'),
    );
    return rows;
  }

  void _retryHistory() {
    final request = _loadHistory();
    setState(() {
      history = request;
    });
  }

  @override
  Widget build(BuildContext context) {
    final vendor = widget.store.vendor(widget.offer.vendorId);
    final basis = widget.offer.sellingBasis(widget.commodity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: orangeLight,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.history_rounded, color: orange, size: 23),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Price History', style: type(22, weight: FontWeight.w800)),
                  Text(
                    '${vendor?.name ?? 'Vendor'} · ${commodityTitle(widget.commodity)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type(15, color: muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Panel(
          padding: 12,
          radius: 15,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current posted price', style: type(14, color: muted)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(Icons.schedule_rounded, size: 15, color: muted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            relativeUpdateLabel(widget.offer),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type(14, color: muted, weight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: widget.offer.money,
                            style: type(19, color: priceColor, weight: FontWeight.w800),
                          ),
                          TextSpan(
                            text: ' / $basis',
                            style: type(14, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: FutureBuilder<List<Json>>(
            future: history,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Price history could not be loaded.',
                        textAlign: TextAlign.center,
                        style: type(15, color: muted),
                      ),
                      TextButton(
                        onPressed: _retryHistory,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                );
              }
              if (snapshot.data!.isEmpty) {
                return Center(
                  child: Text(
                    'No price history is available yet.',
                    textAlign: TextAlign.center,
                    style: type(15, color: muted),
                  ),
                );
              }
              return ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: snapshot.data!.length,
                separatorBuilder: (_, _) => const Divider(
                  height: 1,
                  color: line,
                ),
                itemBuilder: (context, index) => _PriceHistoryRow(
                  record: snapshot.data![index],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PriceHistoryRow extends StatelessWidget {
  final Json record;

  const _PriceHistoryRow({required this.record});

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse('${record['recorded_at']}');
    final label = _manilaDateTime(date).split(' · ');
    final now = DateTime.now().toUtc().add(const Duration(hours: 8));
    final local = date?.toUtc().add(const Duration(hours: 8));
    final today = local != null &&
        local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    final price = double.tryParse('${record['price']}');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  today ? 'Today' : label.first,
                  style: type(16, weight: FontWeight.w700),
                ),
                if (label.length > 1)
                  Text(label.last, style: type(14, color: muted)),
              ],
            ),
          ),
          Text(
            price == null ? 'Price unavailable' : '₱${price.toStringAsFixed(2)}',
            style: type(17, color: priceColor, weight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
