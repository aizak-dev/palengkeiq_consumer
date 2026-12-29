import 'dart:convert';

typedef Json = Map<String, dynamic>;

String value(dynamic v, [String fallback = 'Not provided']) =>
    v == null || '$v'.trim().isEmpty ? fallback : '$v';

String? optionalValue(dynamic v) {
  if (v == null) return null;
  final text = '$v'.trim();
  if (text.isEmpty) return null;
  final normalized = text.toLowerCase();
  if (normalized == 'not provided' ||
      normalized == 'not applicable' ||
      normalized == 'n/a' ||
      normalized == 'null') {
    return null;
  }
  return text;
}

String _norm(String v) => v.trim().toLowerCase();

class Vendor {
  final Json data;
  Vendor(this.data);

  String get id => '${data['id']}';
  String get name => value(data['business_name']);

  String? get profilePhotoPath {
    final url = optionalValue(data['profile_image_url']);
    if (url == null) return null;
    final match = RegExp(r'^/api/consumer/vendors/(\d+)/photo/(\d+)$')
        .firstMatch(url);
    if (match == null || match.group(1) != id) return null;
    return 'vendors/$id/photo/${match.group(2)}';
  }

  String get initials =>
      name.split(' ').take(2).map((e) => e.isEmpty ? '' : e[0]).join();
  Json get stall => (data['stall'] as Map?)?.cast<String, dynamic>() ?? {};

  String get location => [
    'building',
    'section',
    'block',
    'zone',
    'row',
    'stall_number',
  ].map((key) => optionalValue(stall[key])).whereType<String>().join(' · ');

  String get stallNumber => optionalValue(stall['stall_number']) ?? '';

  String get directions {
    for (final key in [
      'customer_directions',
      'public_directions',
      'directions',
      'business_information',
    ]) {
      final found = optionalValue(data[key]);
      if (found != null) return found;
    }
    return '';
  }

  String get verification =>
      value(data['verification_status'], 'Verification not provided');
}

class Commodity {
  final Json data;
  Commodity(this.data);

  String get id => '${data['id']}';
  String get name => value(data['standardized_name'] ?? data['official_name']);
  String? get localName => optionalValue(data['local_name']);
  String get local => localName ?? name;

  String ref(String key) =>
      value(data[key] is Map ? data[key]['name'] : data[key]);

  String? refOptional(String key) =>
      optionalValue(data[key] is Map ? data[key]['name'] : data[key]);

  String get category => ref('category');
  String? get subcategory => refOptional('subcategory');
  String get categoryLabel => [
    category,
    ?subcategory,
  ].join(' · ');

  String get basis => [
    refOptional('quantity_basis'),
    refOptional('unit'),
  ].whereType<String>().join(' ');

  String get identity => jsonEncode(
    [
      category,
      name,
      ref('variety'),
      ref('grade'),
      ref('size'),
      ref('unit'),
      ref('quantity_basis'),
    ].map(_norm).toList(),
  );

  /// Stable commodity grouping key; option quantity and attributes are
  /// intentionally excluded so one commodity can contain many selling options.
  String get groupKey =>
      jsonEncode([category, subcategory ?? '', name, local].map(_norm).toList());

  bool get complete =>
      refOptional('unit') != null && refOptional('quantity_basis') != null;

  String get description => [
    refOptional('variety'),
    refOptional('grade'),
    refOptional('size'),
  ].whereType<String>().join(' · ');
}

class Offer {
  final Json data;
  Offer(this.data);

  String get id => '${data['id']}';
  String get vendorId => '${data['vendor_profile_id']}';
  String get commodityId => '${data['commodity_master_id']}';
  double? get price => double.tryParse('${data['price']}');
  String? get vendorImageAttachmentId {
    final image = data['vendor_image'];
    return image is Map ? optionalValue(image['attachment_id']) : null;
  }

  String? get vendorImagePath {
    final attachmentId = vendorImageAttachmentId;
    if (attachmentId == null) return null;
    return 'listings/${Uri.encodeComponent(id)}/image/'
        '${Uri.encodeComponent(attachmentId)}';
  }

  String get availability => value(data['availability']);
  String get verification => value(data['verification_status']);

  DateTime? get updated =>
      DateTime.tryParse('${data['submitted_at'] ?? data['updated_at']}');

  DateTime? get expires => DateTime.tryParse('${data['eligible_until']}');

  /// Public freshness is defined by the backend's eligible_until value.
  /// The reason is also recognized for responses created just before expiry.
  bool isStale(DateTime now) {
    final reasons = ((data['exclusion_reasons'] as List?) ?? []).map(
      (reason) => '$reason'.toLowerCase(),
    );
    if (reasons.any((reason) => reason.contains('stale'))) return true;
    final deadline = expires;
    if (deadline != null) return !now.isBefore(deadline);
    final lastConfirmed = updated;
    return lastConfirmed != null &&
        !now.isBefore(lastConfirmed.add(const Duration(hours: 24)));
  }

  String? get explicitQuantityBasis {
    final direct = _optionalField(['quantity_basis', 'quantityBasis', 'basis']);
    if (direct != null) return direct;

    final specification = data['specification'];
    final basis = specification is Map ? specification['quantity_basis'] : null;
    if (basis is Map) {
      return optionalValue(basis['equivalent_label']) ??
          optionalValue(basis['name']);
    }
    return null;
  }

  String? get explicitUnit {
    final direct = _optionalField(['unit', 'unit_name']);
    if (direct != null) return direct;

    final specification = data['specification'];
    final unit = specification is Map ? specification['unit'] : null;
    return optionalValue(
      unit is Map ? (unit['abbreviation'] ?? unit['name']) : unit,
    );
  }

  String? get explicitQuantity =>
      _optionalField(['quantity', 'quantity_value']);

  String? get attributes {
    final values = [
      _selectedReference('variety') ?? _optionalField(['variety', 'variety_name']),
      _selectedReference('grade') ?? _optionalField(['grade', 'grade_name']),
      _selectedReference('size') ?? _optionalField(['size', 'size_name']),
    ].whereType<String>().toList();
    return values.isEmpty ? null : values.join(' · ');
  }

  String? _selectedReference(String key) {
    final selection = data['selling_selection'];
    if (selection is! Map) return null;
    final selected = selection[key];
    return optionalValue(selected is Map ? selected['name'] : selected);
  }

  String? _optionalField(List<String> keys) {
    for (final key in keys) {
      final raw = data[key];
      final candidate = raw is Map ? raw['name'] : raw;
      final found = optionalValue(candidate);
      if (found != null) return found;
    }
    return null;
  }

  /// The public catalog now supports only Kilogram and Per Tali/Bundle.
  /// Keep this guard in the client as well as the API so an older cached
  /// response cannot surface a retired pack or gram offer.
  bool supportsSellingBasisFor(Commodity? commodity) {
    if (data['selling_option_status'] == 'needs_update') return false;
    final specification = data['specification'];
    final unit = specification is Map ? specification['unit'] : null;
    final basis = specification is Map ? specification['quantity_basis'] : null;
    final terms = [
      explicitQuantityBasis,
      explicitUnit,
      unit is Map ? unit['name'] : unit,
      unit is Map ? unit['abbreviation'] : null,
      basis is Map ? basis['name'] : basis,
      basis is Map ? basis['equivalent_label'] : null,
      commodity?.refOptional('quantity_basis'),
      commodity?.refOptional('unit'),
    ].whereType<String>().join(' ').toLowerCase();
    if (terms.contains('pack') ||
        RegExp(r'(^|[^a-z])grams?([^a-z]|$)').hasMatch(terms) ||
        RegExp(r'(^|[^a-z])g([^a-z]|$)').hasMatch(terms)) {
      return false;
    }
    return terms.contains('kilogram') ||
        RegExp(r'(^|[^a-z])kg([^a-z]|$)').hasMatch(terms) ||
        terms.contains('bundle') ||
        terms.contains('tali');
  }

  bool get supportedSellingBasis => supportsSellingBasisFor(null);

  String sellingBasis(Commodity commodity) {
    final quantityBasis = explicitQuantityBasis;
    final unit = explicitUnit;
    final basisParts = <String>[
      ?quantityBasis,
      ?explicitQuantity,
      if (unit != null &&
          (quantityBasis == null ||
              !quantityBasis.toLowerCase().contains(unit.toLowerCase())))
        unit,
    ];
    return basisParts.isEmpty ? commodity.basis : basisParts.join(' ');
  }

  String optionLabel(Commodity commodity, int index) {
    final explicit = _optionalField(['option_label', 'selling_option']);
    if (explicit != null) return explicit;
    final basis = sellingBasis(commodity);
    final suffix =
        attributes ??
        (commodity.description.isEmpty ? null : commodity.description);
    final detail = [
      basis,
      suffix,
    ].whereType<String>().where((item) => item.isNotEmpty).join(' · ');
    return detail.isEmpty ? 'Option ${index + 1}' : detail;
  }

  List<String> exclusions(Commodity c, DateTime now) => {
    ...((data['exclusion_reasons'] as List?) ?? []).map((e) => '$e'),
    if (!supportsSellingBasisFor(c)) 'Unsupported selling option',
    if (!c.complete) 'Missing compatibility information',
    if (price == null || !price!.isFinite || price! <= 0) 'Missing valid price',
    if (availability == 'Sold Out') 'Sold out',
    if (![
      'Available',
      'Limited Availability',
      'Sold Out',
    ].contains(availability))
      'Availability not confirmed',
    if (verification != 'Verified') verification,
    if (updated == null || expires == null)
      'Freshness not confirmed'
    else if (now.isAfter(expires!))
      'Stale listing',
    if (data['comparison_eligible'] != true) 'Not eligible under market rules',
  }.toList();

  bool eligible(Commodity c, DateTime now) => exclusions(c, now).isEmpty;

  String get money =>
      price == null ? 'Price unavailable' : '₱${price!.toStringAsFixed(2)}';
}

List<Offer> rankedOffers(
  Commodity selected,
  Iterable<Commodity> catalog,
  Iterable<Offer> offers,
  DateTime now,
) {
  final compatible = catalog
      .where((c) => c.complete && c.identity == selected.identity)
      .map((c) => c.id)
      .toSet();
  return offers
      .where(
        (offer) =>
            compatible.contains(offer.commodityId) &&
            offer.eligible(selected, now),
      )
      .toList()
    ..sort((a, b) => a.price!.compareTo(b.price!));
}
