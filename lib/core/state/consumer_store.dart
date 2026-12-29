import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/widgets.dart';

import '../models/market.dart';
import '../network/api_client.dart';

class ConsumerStore extends ChangeNotifier with WidgetsBindingObserver {
  final ApiClient api;
  final FlutterSecureStorage storage;
  ConsumerStore({ApiClient? api, FlutterSecureStorage? storage})
    : api = api ?? ApiClient(),
      storage = storage ?? const FlutterSecureStorage();
  List<Commodity> commodities = [];
  List<Vendor> vendors = [];
  List<Offer> _offers = [];

  List<Offer> get offers {
    final now = DateTime.now();
    return _offers.where((offer) => !offer.isStale(now)).toList();
  }

  set offers(List<Offer> value) {
    _offers = value;
    if (_observingLifecycle) _scheduleOfferExpiry();
  }
  List<String> categories = [];
  Json? user;
  bool initialized = false;
  bool loading = true;
  bool notificationsLoading = false;
  String? error;
  String? notificationsError;
  Json local = {};
  int _notificationRequestId = 0;
  Timer? _freshness;
  Timer? _offerExpiry;
  DateTime? _lastMarketRefresh;
  bool _visibilityRefreshInFlight = false;
  bool _observingLifecycle = false;
  final Map<String, DateTime> _recordedActivity = {};

  Future<void> recordActivity(String type, Iterable<Offer> listings) async {
    if (type != 'search') return;
    final now = DateTime.now();
    _recordedActivity.removeWhere(
      (_, time) => now.difference(time).inSeconds >= 30,
    );
    final ids = listings
        .map((o) => o.id)
        .toSet()
        .where((id) => !_recordedActivity.containsKey('$type:$id'))
        .toList();
    for (var start = 0; start < ids.length; start += 100) {
      final batch = ids.skip(start).take(100).toList();
      for (final id in batch) {
        _recordedActivity['$type:$id'] = now;
      }
      try {
        await api.request(
          'activity',
          method: 'POST',
          data: {
            'type': type,
            'listing_ids': batch,
            'event_key': activityKey(),
          },
        );
      } catch (e) {
        for (final id in batch) {
          _recordedActivity.remove('$type:$id');
        }
        // Activity reporting must not prevent consumers from browsing.
        debugPrint('Consumer activity could not be recorded: $e');
      }
    }
  }

  static String activityKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> recordDetailOpening(Offer offer, String eventKey) async {
    // A retry uses the same event key; the database deduplicates it.
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        await api.request(
          'activity',
          method: 'POST',
          data: {
            'type': 'detail_view',
            'listing_ids': [offer.id],
            'event_key': eventKey,
          },
        );
        return;
      } catch (_) {
        // Tracking never interrupts browsing and never runs from build().
      }
    }
  }

  bool get signedIn => user != null;
  String get scope => user == null ? 'guest' : 'consumer-${user!['id']}';
  String get storageKey => 'palengkeiq:$scope';
  Set<String> get favorites =>
      ((local['favorites'] as List?) ?? []).map((e) => '$e').toSet();
  List<String> get recent =>
      ((local['recent'] as List?) ?? []).map((e) => '$e').toList();
  List<Json> get notifications => ((local['notifications'] as List?) ?? [])
      .map((e) => (e as Map).cast<String, dynamic>())
      .toList();
  Json get preferences =>
      (local['preferences'] as Map?)?.cast<String, dynamic>() ??
      {'price': true, 'availability': true, 'vendor': true};
  Future<void> initialize() async {
    if (!_observingLifecycle) {
      WidgetsBinding.instance.addObserver(this);
      _observingLifecycle = true;
    }
    try {
      api.token = await storage.read(key: 'consumer-token');
      if (api.token != null) {
        try {
          final restored = (await api.request('me'))['user'];
          if (restored is! Map || restored['role'] != 'consumer') {
            throw ApiException(403, 'Only consumer accounts can use this app.');
          }
          user = restored.cast<String, dynamic>();
        } on ApiException catch (e) {
          if (e.status != 401 && e.status != 403) rethrow;
          await storage.delete(key: 'consumer-token');
          api.token = null;
        }
      }
      api.onUnauthorized = () {
        unawaited(expireSession());
      };
      await readLocal();
      await refresh();
      _freshness = Timer.periodic(const Duration(minutes: 1), (_) {
        notifyListeners();
        _refreshMarketIfDue();
      });
    } catch (e) {
      error = '$e';
      loading = false;
    } finally {
      initialized = true;
      notifyListeners();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && initialized && !loading) {
      unawaited(refresh());
    }
  }

  void _scheduleOfferExpiry() {
    _offerExpiry?.cancel();
    final now = DateTime.now();
    DateTime? nextExpiry;
    for (final offer in _offers) {
      final deadline = offer.expires;
      if (deadline != null &&
          deadline.isAfter(now) &&
          (nextExpiry == null || deadline.isBefore(nextExpiry))) {
        nextExpiry = deadline;
      }
    }
    if (nextExpiry == null) return;
    _offerExpiry = Timer(nextExpiry.difference(now), () {
      _scheduleOfferExpiry();
      notifyListeners();
    });
  }

  void _refreshMarketIfDue() {
    final now = DateTime.now();
    // An empty feed can gain listings when vendors publish or clear verification.
    if (loading || _visibilityRefreshInFlight) return;
    final lastRefresh = _lastMarketRefresh;
    if (lastRefresh != null &&
        now.difference(lastRefresh) < const Duration(minutes: 5)) {
      return;
    }
    _visibilityRefreshInFlight = true;
    unawaited(refresh().whenComplete(() => _visibilityRefreshInFlight = false));
  }

  Future<void> readLocal() async {
    final raw = await storage.read(key: storageKey);
    local = raw == null ? {} : (jsonDecode(raw) as Map).cast<String, dynamic>();
  }

  Future<void> persist() async {
    await storage.write(key: storageKey, value: jsonEncode(local));
    notifyListeners();
  }

  Future<void> refresh() async {
    _lastMarketRefresh = DateTime.now();
    loading = true;
    error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        api.request('catalog'),
        api.pages('listings'),
        api.pages('vendors'),
      ]);
      final catalog = results[0] as Json;
      final commodityCatalog = (catalog['commodities'] as List)
          .map((e) => Commodity(Map<String, dynamic>.from(e)))
          .toList();
      final commoditiesById = {
        for (final commodity in commodityCatalog) commodity.id: commodity,
      };
      final now = DateTime.now();
      final postedOffers = (results[1] as List<Json>)
          .map(Offer.new)
          .where((offer) {
            final commodity = commoditiesById[offer.commodityId];
            return commodity != null &&
                !offer.isStale(now) &&
                offer.supportsSellingBasisFor(commodity);
          })
          .toList();
      final postedCommodityIds = postedOffers.map((o) => o.commodityId).toSet();
      commodities = commodityCatalog
          .where((c) => postedCommodityIds.contains(c.id))
          .toList();
      // Use classifications of current public products. Legacy active reference
      // categories without products must not become empty Browse filters.
      categories = commodities.map((c) => c.category).toSet().toList()..sort();
      offers = postedOffers;
      vendors = (results[2] as List<Json>).map(Vendor.new).toList();
      if (signedIn) {
        await refreshNotifications();
        local['favorites'] = (await api.request('favorites'))['vendor_ids'];
        local['preferences'] = (await api.request(
          'preferences',
        ))['preferences'];
        await persist();
      }
    } catch (e) {
      error = '$e';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> refreshNotifications() async {
    if (!signedIn) return;
    final requestScope = scope;
    final requestId = ++_notificationRequestId;
    notificationsLoading = true;
    notificationsError = null;
    notifyListeners();
    try {
      final records = await api.pages('notifications');
      if (signedIn &&
          scope == requestScope &&
          requestId == _notificationRequestId) {
        local['notifications'] = records;
        await persist();
      }
    } catch (_) {
      if (signedIn &&
          scope == requestScope &&
          requestId == _notificationRequestId) {
        notificationsError =
            'We could not load notifications. Check your connection and try again.';
      }
    } finally {
      if (requestId == _notificationRequestId) {
        notificationsLoading = false;
        notifyListeners();
      }
    }
  }

  Vendor? vendor(String id) {
    for (final v in vendors) {
      if (v.id == id) return v;
    }
    return null;
  }

  Commodity? commodity(String id) {
    for (final c in commodities) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Offer> listings(Commodity c) =>
      offers.where((o) => o.commodityId == c.id).toList();

  /// Returns the canonical commodity rows shown in Browse. Multiple approved
  /// masters can share a public commodity name while representing options.
  List<Commodity> get commodityGroups {
    final seen = <String>{};
    final groups = <Commodity>[];
    for (final commodity in commodities) {
      if (seen.add(commodity.groupKey)) groups.add(commodity);
    }
    return groups;
  }

  List<Commodity> commodityGroupMembers(Commodity commodity) =>
      commodities.where((c) => c.groupKey == commodity.groupKey).toList();

  List<Offer> groupListings(Commodity commodity) {
    final ids = commodityGroupMembers(commodity).map((c) => c.id).toSet();
    return offers.where((o) => ids.contains(o.commodityId)).toList();
  }

  Commodity? commodityForGroupKey(String key) {
    for (final commodity in commodityGroups) {
      if (commodity.groupKey == key) return commodity;
    }
    return null;
  }

  List<Offer> ranked(Commodity c) =>
      rankedOffers(c, commodities, offers, DateTime.now());
  Future<Json> submitReport({
    required Offer offer,
    required String reportType,
    required String description,
    required String requestId,
    double? consumerReportedPrice,
    String? vendorImageAttachmentId,
    List<int>? evidenceBytes,
    String? evidenceFileName,
  }) async {
    if (!signedIn) {
      throw ApiException(401, 'Sign in to submit a report and track its status.');
    }
    final observedPrice = offer.price;
    if (observedPrice == null || !observedPrice.isFinite || observedPrice <= 0) {
      throw ApiException(422, 'This listing does not have a valid posted price.');
    }
    final updatedAt = offer.data['updated_at'] ?? offer.data['submitted_at'];
    final fields = <String, String>{
      'listing_id': offer.id,
      'request_id': requestId,
      'report_type': reportType,
      'description': description.trim(),
      'observed_price': observedPrice.toStringAsFixed(2),
      'observed_specification_key': '${offer.data['specification_key'] ?? ''}',
      'observed_listing_version': '${offer.data['version'] ?? 1}',
    };
    if (updatedAt != null) fields['observed_updated_at'] = '$updatedAt';
    if (vendorImageAttachmentId != null) {
      fields['vendor_image_attachment_id'] = vendorImageAttachmentId;
    }
    if (reportType == 'Price Discrepancy' && consumerReportedPrice != null) {
      fields['consumer_reported_price'] = consumerReportedPrice.toStringAsFixed(2);
    }
    final result = await api.requestMultipart(
      'reports',
      fields: fields,
      attachmentBytes: evidenceBytes,
      attachmentFileName: evidenceFileName,
    );
    final report = result['report'];
    if (report is! Map || report['id'] == null) {
      throw ApiException(0, 'Server did not confirm the report.');
    }
    return report.cast<String, dynamic>();
  }

  Future<List<Json>> consumerReports() async {
    if (!signedIn) {
      throw ApiException(401, 'Sign in to view your reports.');
    }
    return api.pages('reports');
  }

  Future<Json> consumerReport(String id) async {
    if (!signedIn) {
      throw ApiException(401, 'Sign in to view your reports.');
    }
    return api.request('reports/$id');
  }

  Future<Uint8List> consumerReportAsset(
    String id, {
    required String asset,
  }) async {
    if (!signedIn) {
      throw ApiException(401, 'Sign in to view your reports.');
    }
    return api.bytes('reports/$id/$asset');
  }

  Future<Uint8List> listingVendorImage(Offer offer) async {
    final path = offer.vendorImagePath;
    if (path == null) {
      throw ApiException(404, 'This listing has no vendor-uploaded image.');
    }
    return api.bytes(path);
  }

  Future<void> favorite(String id) async {
    if (!signedIn) {
      throw ApiException(401, 'Sign in to save favorite vendors.');
    }
    final ids = favorites;
    final remove = ids.contains(id);
    await api.request('favorites/$id', method: remove ? 'DELETE' : 'PUT');
    remove ? ids.remove(id) : ids.add(id);
    local['favorites'] = ids.toList();
    await persist();
  }

  Future<void> viewed(String id) async {
    local['recent'] = [id, ...recent.where((v) => v != id)].take(30).toList();
    await persist();
  }

  Future<void> setPreference(String key, bool enabled) async {
    final next = {...preferences, key: enabled};
    if (signedIn) {
      await api.request('preferences', method: 'PATCH', data: next);
    }
    local['preferences'] = next;
    await persist();
  }

  Future<void> readNotifications([String? id]) async {
    if (signedIn) {
      await api.request(
        id == null ? 'notifications/read' : 'notifications/$id/read',
        method: 'POST',
      );
    }
    local['notifications'] = notifications
        .map(
          (n) => id == null || '${n['id']}' == id
              ? {...n, 'read_at': DateTime.now().toIso8601String()}
              : n,
        )
        .toList();
    await persist();
  }

  Future<void> authenticate(
    String mode,
    Json data, {
    bool persistSession = true,
  }) async {
    final result = await api.request(mode, method: 'POST', data: data);
    if (result['token'] == null || result['user'] == null) {
      throw ApiException(0, 'Server did not return a consumer session.');
    }
    final authenticatedUser = (result['user'] as Map).cast<String, dynamic>();
    if (authenticatedUser['role'] != 'consumer') {
      throw ApiException(403, 'Only consumer accounts can use this app.');
    }
    if (persistSession) {
      await storage.write(key: 'consumer-token', value: result['token']);
    } else {
      await storage.delete(key: 'consumer-token');
    }
    api.token = '${result['token']}';
    user = authenticatedUser;
    await readLocal();
    await refresh();
  }

  Future<void> expireSession() async {
    await storage.delete(key: 'consumer-token');
    api.token = null;
    user = null;
    local = {};
    await readLocal();
    notifyListeners();
  }

  Future<void> signOut() async {
    String? failure;
    try {
      if (api.token != null) await api.request('logout', method: 'POST');
    } catch (e) {
      failure = '$e';
    }
    await storage.delete(key: storageKey);
    await expireSession();
    if (failure != null) {
      throw ApiException(
        0,
        'Signed out on this device. Server session revocation could not be confirmed: $failure',
      );
    }
  }

  Future<void> changePassword(String current, String password, String confirmation) async {
    if (!signedIn) throw ApiException(401, 'Sign in to change your password.');
    final result = await api.request('password', method: 'PATCH', data: {
      'current_password': current,
      'password': password,
      'password_confirmation': confirmation,
    });
    if (result['user'] is Map) {
      user = (result['user'] as Map).cast<String, dynamic>();
      notifyListeners();
    }
  }

  Future<void> saveProfile(Json data) async {
    if (!signedIn) {
      throw ApiException(401, 'Sign in to update your profile.');
    }
    user = (await api.request('profile', method: 'PATCH', data: data))['user'];
    notifyListeners();
  }

  Future<void> clearLocal() async {
    await storage.delete(key: storageKey);
    local = {};
    notifyListeners();
  }

  @override
  void dispose() {
    _freshness?.cancel();
    _offerExpiry?.cancel();
    if (_observingLifecycle) WidgetsBinding.instance.removeObserver(this);
    api.client.close();
    super.dispose();
  }
}
