import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/models/market.dart';
import '../../core/state/consumer_store.dart';
import '../../core/widgets/consumer_ui.dart';
import 'compare_history_screen.dart';
import 'market_widgets.dart';

bool _hasComparablePrice(Offer offer, Commodity commodity, DateTime now) =>
    offer.eligible(commodity, now);

String _comparisonOptionLabel(
  ConsumerStore store,
  Commodity commodity,
  Offer offer,
) => optionTitle(offer, commodity, 0, 1, store);

String _comparisonOptionKey(
  ConsumerStore store,
  Commodity commodity,
  Offer offer,
) {
  final specification = optionalValue(offer.data['specification_key']);
  if (specification != null) return 'specification:$specification';
  final label = _comparisonOptionLabel(store, commodity, offer);
  return 'legacy:${offer.commodityId}:$label';
}

Set<String> compatibleComparisonOptions(
  ConsumerStore store,
  Commodity commodity,
  Iterable<Offer> offers,
  DateTime now,
) {
  final vendorsByOption = <String, Set<String>>{};
  for (final offer in offers) {
    final actual = store.commodity(offer.commodityId) ?? commodity;
    if (!_hasComparablePrice(offer, actual, now)) continue;
    final option = _comparisonOptionKey(store, commodity, offer);
    vendorsByOption.putIfAbsent(option, () => <String>{}).add(offer.vendorId);
  }
  return {
    for (final entry in vendorsByOption.entries)
      if (entry.value.length >= 2) entry.key,
  };
}

class CompareScreen extends StatefulWidget {
  final ConsumerStore store;
  final Commodity? initial;
  final bool active;
  final bool onlyCompatibleInitialOptions;

  const CompareScreen({
    super.key,
    required this.store,
    this.initial,
    this.active = true,
    this.onlyCompatibleInitialOptions = false,
  });

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  String? _commodityKey;
  String? _sellingOption;
  String? _viewedCommodity;
  bool _lowestFirst = true;

  @override
  void initState() {
    super.initState();
    _select(widget.initial);
  }

  @override
  void didUpdateWidget(CompareScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initial != widget.initial) _select(widget.initial);
  }

  void _select(Commodity? commodity) {
    _commodityKey = commodity?.groupKey;
    _sellingOption = null;
    _lowestFirst = true;
  }

  Future<void> _chooseCommodity() async {
    final selected = await showModalBottomSheet<Commodity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: surfaceColor,
      builder: (_) => _CommodityPicker(store: widget.store),
    );
    if (mounted && selected != null) setState(() => _select(selected));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final store = widget.store;
      final key = _commodityKey;
      final commodity = key == null ? null : store.commodityForGroupKey(key);
      if (commodity == null) return _emptyCompare();

      final now = DateTime.now();
      final offers = store.groupListings(commodity);
      if (widget.active && _viewedCommodity != commodity.groupKey) {
        _viewedCommodity = commodity.groupKey;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && widget.active) unawaited(store.recordActivity('view', offers));
        });
      }

      final compatible = compatibleComparisonOptions(store, commodity, offers, now);
      final compatibleOnly = widget.onlyCompatibleInitialOptions &&
          commodity.groupKey == widget.initial?.groupKey;
      final groups = <String, List<Offer>>{};
      final labels = <String, String>{};
      final optionsWithPrices = <String>{};
      for (final offer in offers) {
        final option = _comparisonOptionKey(store, commodity, offer);
        if (compatibleOnly && !compatible.contains(option)) continue;
        groups.putIfAbsent(option, () => []).add(offer);
        labels.putIfAbsent(
          option,
          () => _comparisonOptionLabel(store, commodity, offer),
        );
        final actual = store.commodity(offer.commodityId) ?? commodity;
        if (_hasComparablePrice(offer, actual, now)) optionsWithPrices.add(option);
      }
      final selected = groups.containsKey(_sellingOption)
          ? _sellingOption
          : compatible.firstOrNull ??
              optionsWithPrices.firstOrNull ??
              groups.keys.firstOrNull;
      final optionOffers = groups[selected] ?? const <Offer>[];
      final byVendor = <String, Offer>{};
      for (final offer in optionOffers) {
        final actual = store.commodity(offer.commodityId) ?? commodity;
        if (!_hasComparablePrice(offer, actual, now)) continue;
        final previous = byVendor[offer.vendorId];
        final updated = offer.updated?.millisecondsSinceEpoch ?? 0;
        final previousUpdated = previous?.updated?.millisecondsSinceEpoch ?? 0;
        if (previous == null ||
            updated > previousUpdated ||
            (updated == previousUpdated && offer.price! < previous.price!)) {
          byVendor[offer.vendorId] = offer;
        }
      }
      final ranked = byVendor.values.toList()
        ..sort((a, b) => a.price!.compareTo(b.price!));
      final ordered = _lowestFirst ? ranked : ranked.reversed.toList();
      final lowest = ranked.firstOrNull?.price;

      return ColoredBox(
        color: cream,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 15, 18, 22),
                children: [
                  _compareTitle(),
                  const SizedBox(height: 12),
                  CompareCommoditySummary(
                    commodity: commodity,
                    onChange: _chooseCommodity,
                  ),
                  if (groups.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text('Selling option', style: type(17, weight: FontWeight.w800)),
                    const SizedBox(height: 7),
                    _sellingOptions(labels, selected),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Vendor prices (${ranked.length})',
                            style: type(20, weight: FontWeight.w800)),
                      ),
                      if (ranked.length > 1)
                        IconButton(
                          tooltip: _lowestFirst ? 'Lowest first' : 'Highest first',
                          onPressed: () => setState(() => _lowestFirst = !_lowestFirst),
                          icon: Icon(
                            _lowestFirst
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_downward_rounded,
                            color: orange,
                          ),
                        ),
                    ],
                  ),
                  if (ranked.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text('No available listings',
                          style: type(15, color: muted)),
                    )
                  else ...[
                    for (final offer in ordered)
                      CompareVendorPriceRow(
                        store: store,
                        commodity: commodity,
                        offer: offer,
                        lowest: ranked.length > 1 ? lowest : null,
                      ),
                    if (ranked.length == 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('No comparison available.', style: type(15, color: muted)),
                      ),
                  ],
                ],
              ),
            ),
            if (selected != null && optionOffers.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CompareHistoryScreen(
                        store: store,
                        commodity: commodity,
                        option: labels[selected]!,
                        offers: optionOffers,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.show_chart),
                  label: const Text('View price history'),
                  style: FilledButton.styleFrom(
                    backgroundColor: orange,
                    foregroundColor: surfaceColor,
                    textStyle: type(16, weight: FontWeight.w700),
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _compareTitle() =>
      Text('Compare prices', style: type(24, weight: FontWeight.w800));

  Widget _emptyCompare() => ColoredBox(
    color: cream,
    child: LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 15, 18, 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: (constraints.maxHeight - 31).clamp(0.0, double.infinity)),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _compareTitle(),
                const Spacer(),
                const _CompareIllustration(),
                const SizedBox(height: 16),
                Text(
                  'What would you like\nto compare?',
                  textAlign: TextAlign.center,
                  style: type(22, weight: FontWeight.w800, height: 1.1),
                ),
                const SizedBox(height: 8),
                Text(
                  'Choose a commodity to see prices\nfrom different vendors.',
                  textAlign: TextAlign.center,
                  style: type(16, height: 1.25),
                ),
                const SizedBox(height: 16),
                Center(
                  child: SizedBox(
                    width: 245,
                    child: FilledButton(
                      onPressed: _chooseCommodity,
                      style: FilledButton.styleFrom(
                        backgroundColor: orange, foregroundColor: surfaceColor,
                        textStyle: type(16, weight: FontWeight.w700),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                      ),
                      child: const Text('Choose a commodity'),
                    ),
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _sellingOptions(Map<String, String> options, String? active) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final option in options.entries)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: OutlinedButton(
            onPressed: () => setState(() => _sellingOption = option.key),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 38),
              textStyle: type(14, weight: FontWeight.w700),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              backgroundColor: option.key == active ? orangeLight : surfaceColor,
              foregroundColor: option.key == active ? orange : ink,
              side: BorderSide(color: option.key == active ? orange : line),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              option.key == active ? '✓ ${option.value}' : option.value,
              textAlign: TextAlign.center,
            ),
          ),
        ),
    ],
  );
}

class _CommodityPicker extends StatefulWidget {
  final ConsumerStore store;
  const _CommodityPicker({required this.store});

  @override
  State<_CommodityPicker> createState() => _CommodityPickerState();
}

class _CommodityPickerState extends State<_CommodityPicker> {
  String? _category;
  String _query = '';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final items = widget.store.commodityGroups.toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      final categories = items.map((item) => item.category).toSet().toList()..sort();
      final visible = items.where((item) {
        if (_category != null && item.category != _category) return false;
        return [item.name, item.local, item.category].any(
          (value) => value.toLowerCase().contains(_query),
        );
      }).toList();
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .82,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Choose a commodity',
                          style: type(24, weight: FontWeight.w800))),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        tooltip: 'Close',
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  TextField(
                    style: type(15),
                    onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search commodities',
                      hintStyle: type(15, color: muted),
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: cream,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _chip('All', null),
                        for (final category in categories) _chip(category, category),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  Expanded(
                    child: visible.isEmpty
                        ? const Center(child: Text('No matching commodities'))
                        : ListView.separated(
                            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                            itemCount: visible.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = visible[index];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: SizedBox(
                                  width: 62,
                                  child: CommodityVisual(commodity: item, height: 48, radius: 9),
                                ),
                                title: Text(commodityTitle(item),
                                    style: type(17, weight: FontWeight.w800)),
                                subtitle: Text(item.category, style: type(14, color: muted)),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => Navigator.pop(context, item),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _chip(String label, String? category) {
    final selected = category == _category;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: orange,
        backgroundColor: surfaceColor,
        labelStyle: type(14, color: selected ? surfaceColor : ink, weight: FontWeight.w700),
        side: BorderSide(color: selected ? orange : line),
        shape: const StadiumBorder(),
        onSelected: (_) => setState(() => _category = category),
      ),
    );
  }
}

class _CompareIllustration extends StatelessWidget {
  const _CompareIllustration();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 220,
      height: 156,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 168,
          height: 120,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Positioned(
                top: 0,
                right: 35,
                child: Icon(
                  Icons.arrow_right_alt_rounded,
                  size: 42,
                  color: orangeBorder,
                ),
              ),
              _spark(8, 22, -.55, orangeBorder),
              _spark(1, 38, -1.55, orangeBorder),
              _spark(8, 54, .45, orangeBorder),
              Positioned(
                left: 27,
                top: 27,
                child: _tag(-.24, orangeBorder, orange),
              ),
              Positioned(
                right: 24,
                top: 34,
                child: _tag(.24, orange, surfaceColor),
              ),
              const Positioned(
                bottom: 0,
                left: 42,
                child: RotatedBox(
                  quarterTurns: 2,
                  child: Icon(
                    Icons.arrow_right_alt_rounded,
                    size: 42,
                    color: orange,
                  ),
                ),
              ),
              _spark(153, 62, .45, orangeBorder),
              _spark(159, 78, 1.55, orangeBorder),
              _spark(151, 94, -.45, orangeBorder),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _spark(double left, double top, double angle, Color color) =>
      Positioned(
        left: left,
        top: top,
        child: Transform.rotate(
          angle: angle,
          child: Container(
            width: 4,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      );

  Widget _tag(double angle, Color background, Color foreground) =>
      Transform.rotate(
        angle: angle,
        child: Container(
          width: 56,
          height: 66,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.circle,
                size: 7,
                color: surfaceColor.withValues(alpha: .8),
              ),
              Text(
                '₱',
                style: type(26, color: foreground, weight: FontWeight.w800),
              ),
            ],
          ),
        ),
      );
}
