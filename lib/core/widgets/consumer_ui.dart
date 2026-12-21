import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/consumer_theme.dart';

const consumerPageInsets = EdgeInsets.fromLTRB(12, 10, 12, 24);

const orange = ConsumerColors.primary,
    priceColor = ConsumerColors.price,
    ink = ConsumerColors.mainText,
    muted = ConsumerColors.secondaryText,
    line = ConsumerColors.divider,
    orangeLight = ConsumerColors.lightOrange,
    cream = ConsumerColors.backgroundColor,
    surfaceColor = ConsumerColors.surface,
    whiteText = ConsumerColors.whiteButtonText,
    shadowColor = ConsumerColors.shadow,
    orangeBorder = ConsumerColors.orangeBorder,
    availableColor = ConsumerColors.available,
    availableBackground = ConsumerColors.availableBackground,
    limitedColor = ConsumerColors.limited,
    limitedBackground = ConsumerColors.limitedBackground,
    soldOutColor = ConsumerColors.soldOut,
    soldOutBackground = ConsumerColors.soldOutBackground,
    lowestPriceColor = ConsumerColors.lowestPrice,
    lowestPriceBackground = ConsumerColors.lowestPriceBackground;
TextStyle type(
  double size, {
  Color color = ink,
  FontWeight weight = FontWeight.w400,
  double? height,
  double minimumSize = 12,
}) => TextStyle(
  fontFamily: 'Roboto',
  fontSize: size < minimumSize ? minimumSize : size,
  letterSpacing: size >= 20 ? -1 : null,
  color: color,
  fontWeight: weight,
  height: height ?? 1.35,
);

class Glyph extends StatelessWidget {
  final String name;
  final double size;
  final Color color;
  const Glyph(this.name, {super.key, this.size = 22, this.color = orange});
  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icons/$name.svg',
    width: size,
    height: size,
    colorFilter: name == 'brand'
        ? null
        : ColorFilter.mode(color, BlendMode.srcIn),
  );
}

class Panel extends StatelessWidget {
  final Widget child;
  final double padding, radius;
  final Color color;
  final EdgeInsetsGeometry? margin;
  const Panel({
    super.key,
    required this.child,
    this.padding = 16,
    this.radius = 20,
    this.color = surfaceColor,
    this.margin,
  });
  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: line),
      boxShadow: const [
        BoxShadow(
          color: ConsumerColors.shadow,
          offset: Offset(0, 3),
          blurRadius: 12,
        ),
      ],
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

class Primary extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const Primary(this.label, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 15),
    decoration: BoxDecoration(
      gradient: ConsumerColors.action,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: ConsumerColors.shadow,
          offset: Offset(0, 4),
          blurRadius: 22,
        ),
      ],
    ),
    child: TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: surfaceColor,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
      ),
      child: Text(
        label,
        style: type(13, color: surfaceColor, weight: FontWeight.w800),
      ),
    ),
  );
}

class Heading extends StatelessWidget {
  final String eyebrow, title, copy;
  final Widget? trailing;
  const Heading(
    this.eyebrow,
    this.title, {
    super.key,
    this.copy = '',
    this.trailing,
  });
  const Heading.page(this.title, {super.key, this.copy = '', this.trailing})
    : eyebrow = '';
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (eyebrow.isNotEmpty) ...[
              Text(
                eyebrow.toUpperCase(),
                style: type(11, color: muted, weight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
            ],
            Text(title, style: type(24, weight: FontWeight.w700, height: 1.15)),
            if (copy.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Text(copy, style: type(13, color: muted)),
              ),
          ],
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: 12), trailing!],
    ],
  );
}

class Note extends StatelessWidget {
  final String text;
  const Note(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: orangeLight,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Glyph('shield', size: 18),
        const SizedBox(width: 9),
        Expanded(
          child: Text(text, style: type(9, color: muted)),
        ),
      ],
    ),
  );
}

class Empty extends StatelessWidget {
  final String title, copy;
  const Empty(this.title, this.copy, {super.key});
  @override
  Widget build(BuildContext context) => Panel(
    padding: 24,
    child: Column(
      children: [
        const Glyph('search', size: 28, color: muted),
        const SizedBox(height: 10),
        Text(
          title,
          style: type(13, weight: FontWeight.w700),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          copy,
          style: type(9, color: muted),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class Chips extends StatelessWidget {
  final List<String> values;
  final String selected;
  final ValueChanged<String> onSelected;
  const Chips(this.values, this.selected, this.onSelected, {super.key});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      children: values
          .map(
            (v) => Padding(
              padding: const EdgeInsets.only(right: 7),
              child: OutlinedButton(
                onPressed: () => onSelected(v),
                style: OutlinedButton.styleFrom(
                  backgroundColor: v == selected ? orangeLight : surfaceColor,
                  foregroundColor: v == selected ? orange : muted,
                  side: BorderSide(color: v == selected ? orange : line),
                  minimumSize: const Size(0, 37),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                ),
                child: Text(
                  v,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          )
          .toList(),
    ),
  );
}

class StatusBadge extends StatelessWidget {
  final String text;
  const StatusBadge(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final available = text == 'Available' || text == 'Verified';
    final limited = text == 'Limited' || text == 'Limited Availability';
    final soldOut = text == 'Sold Out';
    final background = available
        ? availableBackground
        : limited
        ? limitedBackground
        : soldOut
        ? soldOutBackground
        : orangeLight;
    final foreground = available
        ? availableColor
        : limited
        ? limitedColor
        : soldOut
        ? soldOutColor
        : orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: type(
          14,
          color: foreground,
          weight: FontWeight.w700,
        ),
      ),
    );
  }
}

Future<void> attempt(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }
}

Future<T?> sheet<T>(
  BuildContext context,
  Widget child, {
  bool showCloseButton = true,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(29)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .9,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showCloseButton)
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Glyph('close'),
                  ),
                ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
String timeLabel(DateTime? date) {
  if (date == null) return 'Update time unavailable';
  final age = DateTime.now().difference(date);
  if (age.inMinutes < 1) return 'Just updated';
  if (age.inHours < 1) return '${age.inMinutes} min ago';
  if (age.inDays < 1) return '${age.inHours} hrs ago';
  return '${date.toLocal()}'.split('.').first;
}
