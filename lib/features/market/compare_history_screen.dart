import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/models/market.dart';
import '../../core/state/consumer_store.dart';
import '../../core/widgets/consumer_ui.dart';
import 'market_widgets.dart';
import 'vendor_screen.dart';

String _money(double amount) => '₱${amount.toStringAsFixed(2)}';

class CompareCommoditySummary extends StatelessWidget {
  final Commodity commodity;
  final String? option;
  final VoidCallback? onChange;

  const CompareCommoditySummary({
    super.key,
    required this.commodity,
    this.option,
    this.onChange,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stacked =
          constraints.maxWidth < 300 ||
          MediaQuery.textScalerOf(context).scale(1) > 1.2;
      final details = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(commodityTitle(commodity), style: type(20, weight: FontWeight.w800)),
          Text(
            [commodity.category, ?option].join(' · '),
            maxLines: stacked ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: type(15, color: muted),
          ),
        ],
      );
      final change = onChange == null
          ? null
          : TextButton(
              onPressed: onChange,
              style: TextButton.styleFrom(
                foregroundColor: orange,
                textStyle: type(15, weight: FontWeight.w700),
              ),
              child: const Text('Change ›'),
            );

      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: orangeLight,
          borderRadius: BorderRadius.circular(15),
        ),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 82,
                        child: CommodityVisual(
                          commodity: commodity,
                          height: 60,
                          radius: 10,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: details),
                    ],
                  ),
                  if (change != null)
                    Align(alignment: Alignment.centerRight, child: change),
                ],
              )
            : Row(
                children: [
                  SizedBox(
                    width: 98,
                    child: CommodityVisual(
                      commodity: commodity,
                      height: 64,
                      radius: 10,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: details),
                  ?change,
                ],
              ),
      );
    },
  );
}

class CompareVendorPriceRow extends StatelessWidget {
  static const double _detailSize = 14;

  final ConsumerStore store;
  final Commodity commodity;
  final Offer offer;
  final double? lowest;

  const CompareVendorPriceRow({
    super.key,
    required this.store,
    required this.commodity,
    required this.offer,
    this.lowest,
  });

  @override
  Widget build(BuildContext context) {
    final vendor = store.vendor(offer.vendorId);
    final actual = store.commodity(offer.commodityId) ?? commodity;
    final difference = lowest == null ? null : offer.price! - lowest!;
    final isLowest = difference == 0;
    final radius = BorderRadius.circular(12);
    return Column(
      children: [
        const SizedBox(height: 4),
        InkWell(
          borderRadius: radius,
          onTap: vendor == null ? null : () => openVendor(context, store, vendor),
          child: Ink(
            decoration: isLowest
                ? BoxDecoration(
                    color: lowestPriceBackground,
                    borderRadius: radius,
                    border: Border.all(
                      color: lowestPriceColor.withValues(alpha: .25),
                    ),
                  )
                : null,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Row(
              children: [
                VendorProfilePhoto(
                  store: store,
                  vendor: vendor,
                  size: 60,
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(vendor?.name ?? 'Vendor unavailable',
                          style: type(17, weight: FontWeight.w800)),
                      _detail(Icons.schedule, relativeUpdateLabel(offer)),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text.rich(
                        TextSpan(children: [
                          TextSpan(text: offer.money,
                              style: type(19, color: priceColor, weight: FontWeight.w600)),
                          TextSpan(text: ' / ${offer.sellingBasis(actual)}',
                              style: type(_detailSize, color: muted)),
                        ]),
                        textAlign: TextAlign.right,
                      ),
                      if (isLowest)
                        Container(
                          margin: const EdgeInsets.only(top: 3),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text('Lowest price',
                              style: type(13, color: lowestPriceColor, weight: FontWeight.w700)),
                        )
                      else if (difference != null && difference > 0)
                        Text.rich(
                          TextSpan(
                            children: [
                              const WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Icon(
                                  Icons.arrow_upward_rounded,
                                  size: _detailSize,
                                  color: muted,
                                ),
                              ),
                              TextSpan(text: ' ${_money(difference)}'),
                            ],
                          ),
                          semanticsLabel: '${_money(difference)} above the lowest price',
                          textAlign: TextAlign.right,
                          style: type(_detailSize, color: muted),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isLowest)
          const SizedBox(height: 4)
        else
          const Divider(height: 1),
      ],
    );
  }

  Widget _detail(IconData icon, String label) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Row(
      children: [
        Icon(icon, size: 13, color: muted),
        const SizedBox(width: 4),
        Expanded(child: Text(label, style: type(_detailSize, color: muted))),
      ],
    ),
  );
}

class CompareHistoryScreen extends StatefulWidget {
  final ConsumerStore store;
  final Commodity commodity;
  final String option;
  final List<Offer> offers;

  const CompareHistoryScreen({
    super.key,
    required this.store,
    required this.commodity,
    required this.option,
    required this.offers,
  });

  @override
  State<CompareHistoryScreen> createState() => _CompareHistoryScreenState();
}

typedef _PriceSample = ({String vendorId, DateTime time, double price});
typedef _HistoryResult = ({List<_PriceSample> samples, int failed});

class _CompareHistoryScreenState extends State<CompareHistoryScreen> {
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _marketOffset = Duration(hours: 8);
  late final DateTime _today = _marketDay(DateTime.now());

  DateTime _marketDay(DateTime timestamp) {
    final local = timestamp.toUtc().add(_marketOffset);
    return DateTime.utc(local.year, local.month, local.day);
  }
  late Future<_HistoryResult> _history = _load();
  int _range = 7;
  DateTime? _selected;

  String _dateLabel(DateTime date) => '${_months[date.month - 1]} ${date.day}, ${date.year}';

  Future<_HistoryResult> _load() async {
    final offers = {for (final offer in widget.offers) offer.id: offer}.values.toList();
    final start = _today.subtract(const Duration(days: 29) + _marketOffset);
    final end = _today.add(const Duration(days: 1) - _marketOffset);
    final samples = <_PriceSample>[];
    var failed = 0;
    for (var i = 0; i < offers.length && mounted; i += 5) {
      await Future.wait(offers.skip(i).take(5).map((offer) async {
        try {
          final specification = optionalValue(offer.data['specification_key']);
          final rows = await widget.store.api.pages('listings/${offer.id}/history');
          for (final row in rows) {
            final historySpecification = optionalValue(row['specification_key']);
            if (specification != null && historySpecification != null &&
                specification != historySpecification) {
              continue;
            }
            if (row['availability'] == 'Sold Out') continue;
            final time = DateTime.tryParse('${row['recorded_at']}')?.toUtc();
            final price = double.tryParse('${row['price']}');
            if (time == null || time.isBefore(start) || !time.isBefore(end) ||
                price == null || !price.isFinite || price <= 0) {
              continue;
            }
            samples.add((vendorId: offer.vendorId, time: time, price: price));
          }
        } catch (_) {
          failed++;
        }
      }));
    }
    return (samples: samples, failed: failed);
  }

  void _retry() => setState(() => _history = _load());

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: surfaceColor,
    appBar: AppBar(
      backgroundColor: surfaceColor,
      title: const Text('Price history'),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          CompareCommoditySummary(commodity: widget.commodity, option: widget.option),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final range in [7, 14, 30]) ...[
                if (range != 7) const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      _range = range;
                      _selected = null;
                    }),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: _range == range ? orangeLight : surfaceColor,
                      foregroundColor: _range == range ? orange : ink,
                      side: BorderSide(color: _range == range ? orange : line),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      textStyle: type(15, weight: FontWeight.w700),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text('$range days'),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              Expanded(child: Text('Daily average', style: type(20, weight: FontWeight.w800))),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${_dateLabel(_today.subtract(Duration(days: _range - 1)))} – ${_dateLabel(_today)}',
                  textAlign: TextAlign.end,
                  style: type(13, color: muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('${widget.commodity.name} · ${widget.option}',
              style: type(15, color: muted)),
          const SizedBox(height: 16),
          FutureBuilder<_HistoryResult>(
            future: _history,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final data = snapshot.data;
              if (data == null || (data.failed > 0 && data.samples.isEmpty)) {
                return _historyMessage('Price history could not be loaded.', retry: true);
              }
              final grouped = <DateTime, Map<String, _PriceSample>>{};
              for (final sample in data.samples) {
                final day = _marketDay(sample.time);
                final vendors = grouped.putIfAbsent(day, () => {});
                final previous = vendors[sample.vendorId];
                if (previous == null || sample.time.isAfter(previous.time)) {
                  vendors[sample.vendorId] = sample;
                }
              }
              final window = List.generate(_range, (i) =>
                  _today.subtract(Duration(days: _range - i - 1)));
              final first = window.indexWhere(grouped.containsKey);
              if (first == -1) {
                return _historyMessage(
                  'No published price history for this period.',
                  retry: data.failed > 0,
                );
              }
              final lastWithPrices = window.lastIndexWhere(grouped.containsKey);
              final dates = window.sublist(first, lastWithPrices + 1);
              final daily = dates.map((date) => grouped[date]?.values.toList() ??
                  <_PriceSample>[]).toList();
              final averages = daily.map((prices) => prices.isEmpty ? null
                  : prices.fold<double>(0, (total, sample) => total + sample.price) / prices.length).toList();
              final last = dates.length - 1;
              final selected = _selected == null ? last : dates.indexOf(_selected!);
              final dayIndex = selected < 0 || averages[selected] == null ? last : selected;
              final dayPrices = daily[dayIndex]..sort((a, b) => a.price.compareTo(b.price));
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (data.failed > 0)
                    _historyMessage('Some vendor history could not be loaded.', retry: true),
                  _HistoryChart(
                    dates: dates,
                    averages: averages,
                    selectedIndex: dayIndex,
                    onSelect: (index) {
                      if (averages[index] != null) {
                        setState(() => _selected = dates[index]);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  Text('Tap a plotted date to see the price summary.', style: type(14, color: muted)),
                  const SizedBox(height: 14),
                  _summary(dates[dayIndex], dayPrices, averages[dayIndex]),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );

  Widget _historyMessage(String message, {required bool retry}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(message, style: type(14, color: muted)),
      if (retry) TextButton(onPressed: _retry, child: const Text('Retry')),
    ],
  );

  Widget _summary(DateTime date, List<_PriceSample> prices, double? average) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: orangeLight, borderRadius: BorderRadius.circular(14)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(_dateLabel(date), style: type(18, weight: FontWeight.w800))),
            Text('${prices.length} ${prices.length == 1 ? 'vendor' : 'vendors'}',
                style: type(14, color: orange, weight: FontWeight.w700)),
          ],
        ),
        const Divider(height: 20),
        if (prices.isEmpty)
          Text('No price records for this date.', style: type(13, color: muted))
        else
          Row(
            children: [
              _stat('Lowest', prices.first.price),
              _stat('Average', average!, highlighted: true),
              _stat('Highest', prices.last.price),
            ],
          ),
      ],
    ),
  );

  Widget _stat(String label, double price, {bool highlighted = false}) => Expanded(
    child: Column(
      children: [
        Text(label, style: type(14, color: muted)), 
        Text(_money(price), textAlign: TextAlign.center,
            style: type(17, color: highlighted ? priceColor : ink, weight: FontWeight.w800)),
      ],
    ),
  );
}

class _HistoryChart extends StatelessWidget {
  final List<DateTime> dates;
  final List<double?> averages;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _HistoryChart({
    required this.dates,
    required this.averages,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final prices = averages.whereType<double>();
    final minPrice = prices.reduce(math.min);
    final maxPrice = prices.reduce(math.max);
    final span = maxPrice - minPrice;
    final targetStep = span == 0
        ? math.max(maxPrice / 20, 0.01)
        : math.max(span / 4, 0.01);
    final magnitude = math.max(
      0.01,
      math.pow(10, (math.log(targetStep) / math.ln10).floor()).toDouble(),
    );
    final step = [1.0, 2.0, 5.0, 10.0]
        .map((factor) => factor * magnitude)
        .firstWhere(
          (candidate) => candidate >= targetStep,
          orElse: () => 10 * magnitude,
        );
    final lowerTick = math.max(0, (minPrice / step).floor() - (span == 0 ? 1 : 0));
    final upperTick = math.max(lowerTick + 1, (maxPrice / step).ceil() + (span == 0 ? 1 : 0));
    final divisions = upperTick - lowerTick;
    final lower = lowerTick * step;
    final upper = upperTick * step;
    final labelStep = (dates.length / 7).ceil();
    final axisTextHeight = MediaQuery.textScalerOf(context).scale(13) * 1.35;
    final dateAxisHeight = axisTextHeight + 6;
    final plotInset = axisTextHeight / 2;

    return SizedBox(
      height: math.max(195.0, axisTextHeight * (divisions + 1) + dateAxisHeight + 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: dateAxisHeight, right: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i <= divisions; i++)
                  Text('₱${((upperTick - i) * step).toStringAsFixed(step % 1 == 0 ? 0 : 2)}',
                      style: type(13, color: muted)),
              ],
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) => onSelect(
                        (details.localPosition.dx / constraints.maxWidth * dates.length)
                            .floor().clamp(0, dates.length - 1),
                      ),
                      child: CustomPaint(
                        painter: _HistoryPainter(averages, lower, upper, selectedIndex, divisions, plotInset),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: dateAxisHeight,
                  child: Row(
                    children: [
                      for (var i = 0; i < dates.length; i++)
                        Expanded(
                          child: Semantics(
                            button: averages[i] != null,
                            selected: selectedIndex == i,
                            label: MaterialLocalizations.of(context).formatFullDate(dates[i]),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: averages[i] == null ? null : () => onSelect(i),
                              child: Center(
                                child: i == selectedIndex ||
                                        (i % labelStep == 0 &&
                                            (i - selectedIndex).abs() >= labelStep)
                                    ? OverflowBox(
                                        minWidth: 0,
                                        maxWidth: axisTextHeight * 1.7,
                                        child: Text(
                                          '${dates[i].day}',
                                          maxLines: 1,
                                          style: type(13, color: selectedIndex == i ? orange : muted),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryPainter extends CustomPainter {
  final List<double?> values;
  final double lower, upper;
  final int selected, divisions;
  final double inset;

  _HistoryPainter(this.values, this.lower, this.upper, this.selected, this.divisions, this.inset);

  @override
  void paint(Canvas canvas, Size size) {
    final top = inset;
    final bottom = size.height - inset;
    for (var i = 0; i <= divisions; i++) {
      final y = top + (bottom - top) * i / divisions;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), Paint()..color = line);
    }
    final points = <Offset>[];
    final stroke = Paint()
      ..color = priceColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    void drawTrend() {
      if (points.length < 2) return;
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      final fill = Path.from(path)
        ..lineTo(points.last.dx, bottom)
        ..lineTo(points.first.dx, bottom)
        ..close();
      canvas.drawPath(fill, Paint()..color = orangeLight.withValues(alpha: .7));
      canvas.drawPath(path, stroke);
    }

    final dots = <int, Offset>{};
    for (var i = 0; i < values.length; i++) {
      final price = values[i];
      if (price == null) continue;
      final x = (i + .5) * size.width / values.length;
      final y = bottom - (bottom - top) * (price - lower) / (upper - lower);
      final point = Offset(x, y);
      points.add(point);
      dots[i] = point;
    }
    drawTrend();
    for (final entry in dots.entries) {
      canvas.drawCircle(entry.value, entry.key == selected ? 5 : 3.5, Paint()..color = priceColor);
      if (entry.key != selected) {
        canvas.drawCircle(entry.value, 1.7, Paint()..color = surfaceColor);
      }
    }
  }

  @override
  bool shouldRepaint(_HistoryPainter oldDelegate) =>
      values != oldDelegate.values || lower != oldDelegate.lower ||
      upper != oldDelegate.upper || selected != oldDelegate.selected ||
      divisions != oldDelegate.divisions || inset != oldDelegate.inset;
}
