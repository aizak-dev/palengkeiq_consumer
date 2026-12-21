import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/models/market.dart';
import '../../core/state/consumer_store.dart';
import '../../core/widgets/consumer_ui.dart';
import '../account/account_screens.dart';
import '../market/compare_screen.dart';
import '../market/market_widgets.dart';
import '../market/vendor_screen.dart';

String? _categoryImageAsset(String categoryName) {
  final category = categoryName.toLowerCase();
  if (category.contains('meat')) {
    return 'assets/commodities/pork_chop.png';
  }
  if (category.contains('vegetable')) {
    return 'assets/commodities/pechay.png';
  }
  if (category.contains('fish') || category.contains('seafood')) {
    return 'assets/commodities/milkfish.png';
  }
  if (category.contains('rice') ||
      category.contains('grain') ||
      category.contains('staple')) {
    return 'assets/commodities/ordinary_rice.png';
  }
  return null;
}

class DashboardShell extends StatefulWidget {
  final ConsumerStore store;
  final VoidCallback? onGuestSignIn;
  final Future<void> Function()? onGuestSignOut;

  const DashboardShell({
    super.key,
    required this.store,
    this.onGuestSignIn,
    this.onGuestSignOut,
  });
  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int tab = 0;
  String category = 'All', sort = 'A-Z';
  String subcategory = 'All';
  String get activeCategory => s.categories.contains(category) ? category : 'All';
  List<String> get subcategories => activeCategory == 'All' ? [] : (
    s.commodities.where((c) => c.category == activeCategory)
        .map((c) => c.subcategory).whereType<String>().toSet().toList()..sort()
  );
  String get activeSubcategory =>
      subcategories.contains(subcategory) ? subcategory : 'All';
  final search = TextEditingController();
  Timer? _searchActivity;

  void searchChanged(String value) {
    setState(() {});
    _searchActivity?.cancel();
    if (value.trim().isEmpty) return;
    _searchActivity = Timer(const Duration(milliseconds: 800), () {
      if (mounted && tab == 1) {
        unawaited(s.recordActivity('search', results.expand(s.groupListings)));
      }
    });
  }

  void searchSubmitted(String value) {
    _searchActivity?.cancel();
    if (value.trim().isEmpty) return;
    unawaited(s.recordActivity('search', results.expand(s.groupListings)));
  }

  Commodity? comparison;
  ConsumerStore get s => widget.store;

  double _scaledHeight(BuildContext context, double base, double perScale) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final extraScale = (scale - 1).clamp(0.0, 0.75).toDouble();
    return base + extraScale * perScale;
  }

  void go(int index) => setState(() => tab = index);
  void compare(Commodity c) => setState(() {
    comparison = c;
    tab = 2;
  });
  @override
  void dispose() {
    _searchActivity?.cancel();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (context, _) => PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) go(0);
      },
      child: Scaffold(
        body: Container(
          color: cream,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                if (s.loading) const LinearProgressIndicator(minHeight: 2),
                if (s.error != null)
                  Container(
                    color: cream,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${s.error}${s.offers.isNotEmpty ? ' Previously loaded data remains visible; refresh before relying on prices.' : ''}',
                            style: type(12, color: soldOutColor),
                          ),
                        ),
                        TextButton(
                          onPressed: s.loading ? null : s.refresh,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 840),
                      child: IndexedStack(
                        sizing: StackFit.expand,
                        index: tab,
                        children: [
                          home(),
                          browse(),
                          CompareScreen(
                            store: s,
                            initial: comparison,
                            active: tab == 2,
                          ),
                          favorites(),
                          AccountScreen(
                            store: s,
                            onFavorites: () => go(3),
                            onGuestSignIn: widget.onGuestSignIn,
                            onGuestSignOut: widget.onGuestSignOut,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: line)),
          ),
          child: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: go,
            destinations: [
              for (final item in const [
                ('home', 'Home'),
                ('search', 'Browse'),
                ('compare', 'Compare'),
                ('heart', 'Favorites'),
                ('user', 'Account'),
              ])
                NavigationDestination(
                  icon: Glyph(item.$1, color: muted),
                  selectedIcon: Glyph(item.$1, color: orange),
                  label: item.$2,
                ),
            ],
          ),
        ),
      ),
    ),
  );
  Widget home() {
    final highlights = s.commodityGroups.take(6).toList();

    return RefreshIndicator(
      onRefresh: s.refresh,
      child: ListView(
        key: const PageStorageKey('home-scroll'),
        padding: consumerPageInsets,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Open account',
                onPressed: () => go(4),
                padding: EdgeInsets.zero,
                icon: const DefaultProfileAvatar(size: 58),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Palengke '),
                          TextSpan(
                            text: 'IQ',
                            style: TextStyle(color: orange),
                          ),
                        ],
                      ),
                      style: type(21, weight: FontWeight.w800, height: 1.1),
                    ),
                    Row(
                      children: [
                        const Glyph('map', size: 14, color: muted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Calapan City Public Market',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type(
                              13,
                              color: muted,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Open notifications',
                onPressed: () => NotificationsPanel.open(
                  context,
                  s,
                  onSignIn: widget.onGuestSignIn,
                ),
                icon: BadgeIcon(
                  unread: s.notifications.any((n) => n['read_at'] == null),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            readOnly: true,
            onTap: () => go(1),
            style: type(13),
            decoration: InputDecoration(
              hintText: 'Search commodities or vendors',
              hintStyle: type(13, color: muted),
              prefixIcon: const Icon(Icons.search, size: 19, color: muted),
              filled: true,
              fillColor: surfaceColor,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: line),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(top: 12),
            height: _scaledHeight(
              context,
              ((MediaQuery.sizeOf(context).width -
                          consumerPageInsets.horizontal) *
                      .56)
                  .clamp(246.0, 260.0)
                  .toDouble(),
              560,
            ),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: shadowColor,
                  offset: Offset(0, 16),
                  blurRadius: 32,
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/consumer-hero.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          orangeLight.withValues(alpha: .98),
                          orangeLight.withValues(alpha: .88),
                          orangeLight.withValues(alpha: .12),
                          Colors.transparent,
                        ],
                        stops: const [0, .42, .7, 1],
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: MediaQuery.sizeOf(context).width < 360
                        ? .88
                        : MediaQuery.sizeOf(context).width < 420
                        ? .74
                        : .62,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 0, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(text: 'Shop smarter,\n'),
                                TextSpan(
                                  text: 'spend wisely.',
                                  style: const TextStyle(
                                    color: priceColor,
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                            style: type(
                              28,
                              color: ink,
                              weight: FontWeight.w800,
                              height: 1.12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Compare prices before\nyour market visit.',
                            maxLines: 2,
                            style: type(12, color: muted, height: 1.4),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: FilledButton(
                              onPressed: () => go(1),
                              style: FilledButton.styleFrom(
                                backgroundColor: orange,
                                minimumSize: const Size(0, 50),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Browse commodities',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (s.categories.isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Shop by category',
                    style: type(20, weight: FontWeight.w800, height: 1.1),
                  ),
                ),
                TextButton(
                  onPressed: () => go(1),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(0, 40),
                  ),
                  child: Text(
                    'View all',
                    style: type(14, color: orange, weight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: _scaledHeight(context, 130, 40),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: s.categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, index) {
                  final categoryName = s.categories[index];
                  final representative = s.commodities.firstWhere(
                    (commodity) => commodity.category == categoryName,
                  );
                  return SizedBox(
                    width: 96,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => setState(() {
                        category = categoryName;
                        subcategory = 'All';
                        tab = 1;
                      }),
                      child: Column(
                        children: [
                          SizedBox.square(
                            dimension: 82,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: line),
                              ),
                              child: ClipOval(
                                child: CommodityVisual(
                                  commodity: representative,
                                  height: 82,
                                  radius: 41,
                                  imageAsset: _categoryImageAsset(categoryName),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            categoryName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: type(16, weight: FontWeight.w700, height: 1.15),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 3,
                height: 24,
                decoration: BoxDecoration(
                  color: orange,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Market highlights',
                  style: type(19, weight: FontWeight.w800, height: 1.1),
                ),
              ),
              TextButton(
                onPressed: () => go(1),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(0, 36),
                ),
                child: Text(
                  'View all',
                  style: type(14, color: orange, weight: FontWeight.w700),
                ),
              ),
            ],
          ),

          const SizedBox(height: 4),
          if (highlights.isEmpty)
            const Empty(
              'No market highlights',
              'Refresh to load the latest approved commodities.',
            )
          else
            CommodityCardGrid(
              commodities: highlights,
              itemBuilder: (context, commodity) => MarketHighlightCard(
                store: s,
                commodity: commodity,
                onTap: () => openCommodity(context, s, commodity),
              ),
            ),
        ],
      ),
    );
  }

  List<Commodity> get results {
    final query = search.text.toLowerCase().trim();
    final list = s.commodityGroups.where((c) {
      final offers = s.groupListings(c);
      return (activeCategory == 'All' || c.category == activeCategory) &&
          (activeSubcategory == 'All' || c.subcategory == activeSubcategory) &&
          ('${c.name} ${c.local} ${c.categoryLabel} ${offers.map((o) => s.vendor(o.vendorId)?.name ?? '').join(' ')}')
              .toLowerCase()
              .contains(query);
    }).toList();
    list.sort((a, b) {
      final comparison = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return sort == 'Z-A' ? -comparison : comparison;
    });
    return list;
  }

  Widget browse() {
    final list = results;
    return RefreshIndicator(
      onRefresh: s.refresh,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        key: const PageStorageKey('browse-scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: consumerPageInsets,
        children: [
          const Heading.page('Browse commodities'),
          const SizedBox(height: 10),
          TextField(
            controller: search,
            onChanged: searchChanged,
            onSubmitted: searchSubmitted,
            textInputAction: TextInputAction.search,
            style: type(13),
            decoration: InputDecoration(
              hintText: 'Search commodities or vendors',
              hintStyle: type(13, color: muted),
              prefixIcon: const Icon(Icons.search, size: 19, color: muted),
              filled: true,
              fillColor: surfaceColor,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: line),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: _scaledHeight(context, 138, 40),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: s.categories.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final isAll = index == 0;
                final categoryName =
                    isAll ? 'All' : s.categories[index - 1];
                final selected = activeCategory == categoryName;
                final representative = isAll
                    ? null
                    : s.commodities.firstWhere(
                        (commodity) => commodity.category == categoryName,
                      );

                return SizedBox(
                  width: 96,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() {
                      category = categoryName;
                      subcategory = 'All';
                    }),
                    child: Column(
                      children: [
                        SizedBox.square(
                          dimension: 82,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected ? orange : line,
                                width: selected ? 2 : 1,
                              ),
                            ),
                            child: ClipOval(
                              child: isAll
                                  ? Container(
                                      color: orangeLight,
                                      alignment: Alignment.center,
                                      child: const Glyph(
                                        'stall',
                                        size: 36,
                                        color: orange,
                                      ),
                                    )
                                  : CommodityVisual(
                                      commodity: representative!,
                                      height: 82,
                                      radius: 41,
                                      imageAsset:
                                          _categoryImageAsset(categoryName),
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          categoryName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: type(
                            16,
                            color: selected ? orange : ink,
                            weight: selected
                                ? FontWeight.w800
                                : FontWeight.w700,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (subcategories.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 6),
              child: Text(
                'Subcategories',
                style: type(17, weight: FontWeight.w800),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final item in ['All', ...subcategories])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(item),
                          selected: activeSubcategory == item,
                          avatar: activeSubcategory == item
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: surfaceColor,
                                )
                              : null,
                          showCheckmark: false,
                          selectedColor: orange,
                          backgroundColor: surfaceColor,
                          side: BorderSide(
                            color: activeSubcategory == item ? orange : line,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          labelStyle: type(
                            15,
                            color: activeSubcategory == item
                                ? surfaceColor
                                : ink,
                            weight: FontWeight.w600,
                          ),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          onSelected: (_) =>
                              setState(() => subcategory = item),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeCategory == 'All'
                          ? 'All Commodities'
                          : activeCategory,
                      style: type(19, weight: FontWeight.w800),
                    ),
                    Text(
                      '${list.length} ${list.length == 1 ? 'commodity' : 'commodities'}',
                      style: type(15, color: muted),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(
                  () => sort = sort == 'A-Z' ? 'Z-A' : 'A-Z',
                ),
                icon: const Icon(
                  Icons.swap_vert_rounded,
                  size: 20,
                  color: muted,
                ),
                label: Text(
                  sort == 'Z-A' ? 'Z-A' : 'A-Z',
                  style: type(14, color: muted, weight: FontWeight.w700),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 40),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (list.isNotEmpty)
            CommodityCardGrid(
              commodities: list,
              itemBuilder: (context, commodity) => CommodityCard(
                store: s,
                commodity: commodity,
              ),
            ),
          if (list.isEmpty && !s.loading && s.commodities.isEmpty)
            const Empty(
              'No public listings yet',
              'Commodities appear when vendors have public listings. Pull down to refresh.',
            )
          else if (list.isEmpty && !s.loading)
            const Empty(
              'No matching commodities',
              'Change your search or category selection.',
            ),
        ],
      ),
    );
  }

  Widget favorites() {
    final savedVendors = s.favorites.map(s.vendor).whereType<Vendor>().toList();

    return ColoredBox(
      color: cream,
      child: ListView(
        key: const PageStorageKey('favorites-scroll'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            'Favorite vendors',
            style: type(22, weight: FontWeight.w800, height: 1.1),
          ),
          const SizedBox(height: 5),
          Text(
            'Check prices from your saved vendors.',
            style: type(13, color: muted),
          ),
          const SizedBox(height: 18),
          if (!s.signedIn)
            Panel(
              padding: 24,
              child: Column(
                children: [
                  const Glyph('heart', size: 36),
                  const SizedBox(height: 12),
                  Text(
                    'Sign in to save favorite vendors',
                    style: type(18, weight: FontWeight.w700),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Browsing, price comparison, and stall locations remain available to guests.',
                    textAlign: TextAlign.center,
                    style: type(13, color: muted),
                  ),
                  Primary(
                    'Sign in or create account',
                    () => sheet(context, AuthPanel(store: s)),
                  ),
                ],
              ),
            )
          else ...[
            for (final vendor in savedVendors) vendorTile(vendor),
            if (savedVendors.isEmpty)
              const Empty(
                'No favorite vendors yet',
                'Save a participating vendor from their profile or commodity offers.',
              ),
          ],
        ],
      ),
    );
  }

  Widget vendorTile(Vendor vendor) {
    final stall = vendor.stallNumber;
    final description = [
      ?optionalValue(vendor.data['category']),
      if (stall.isNotEmpty)
        stall.toLowerCase().startsWith('stall ') ? stall : 'Stall $stall'
      else if (vendor.location.isNotEmpty)
        vendor.location,
    ].join(' · ');
    final listingCount = s.offers.where((o) => o.vendorId == vendor.id).length;

    return Card(
      color: surfaceColor,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              decoration: BoxDecoration(
                color: orangeLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Glyph('stall', size: 32),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: InkWell(
                      onTap: () => openVendor(context, s, vendor),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vendor.name,
                            style: type(18, weight: FontWeight.w800),
                          ),
                          if (description.isNotEmpty)
                            Text(description, style: type(13, color: muted)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: surfaceColor,
                      shape: BoxShape.circle,
                    ),
                    child: FavoriteButton(store: s, vendor: vendor),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Divider(height: 1, color: line),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text(
                        '$listingCount ${listingCount == 1 ? 'listing' : 'listings'}',
                        style: type(14, color: muted, weight: FontWeight.w600),
                      ),
                      TextButton.icon(
                        onPressed: () => openVendor(context, s, vendor),
                        style: TextButton.styleFrom(
                          foregroundColor: orange,
                          textStyle: type(14, weight: FontWeight.w700),
                          padding: EdgeInsets.zero,
                        ),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.chevron_right, size: 21),
                        label: const Text('View profile'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  void historyDirectory() => sheet(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Heading('Historical prices', 'Choose a listing'),
        const SizedBox(height: 14),
        for (final o in s.offers)
          ListTile(
            title: Text(
              '${s.commodity(o.commodityId)?.name ?? 'Commodity'} · ${s.vendor(o.vendorId)?.name ?? 'Vendor'}',
              style: type(12),
            ),
            subtitle: Text(
              s.commodity(o.commodityId)?.basis ?? '',
              style: type(12),
            ),
            onTap: () {
              final commodity = s.commodity(o.commodityId);
              if (commodity == null) return;
              Navigator.pop(context);
              openPriceHistory(
                context,
                store: s,
                offer: o,
                commodity: commodity,
                recordDetail: true,
              );
            },
          ),
        if (s.offers.isEmpty)
          const Empty(
            'No listings',
            'Load market data to view recorded price history.',
          ),
      ],
    ),
  );
}

class BadgeIcon extends StatelessWidget {
  final bool unread;
  const BadgeIcon({super.key, required this.unread});
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const Glyph('bell', color: ink),
      if (unread)
        Positioned(
          right: 0,
          top: 0,
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: soldOutColor,
            ),
          ),
        ),
    ],
  );
}
