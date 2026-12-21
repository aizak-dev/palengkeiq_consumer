import 'package:flutter/foundation.dart';

class ApiConfig {
  static const _override = String.fromEnvironment('API_BASE_URL');
  static const _port = int.fromEnvironment('API_PORT', defaultValue: 8000);

  // Android emulators reach the host machine through 10.0.2.2.
  // Physical devices can provide the PC LAN URL through API_BASE_URL.
  static String get baseUrl => resolveBaseUrl(
    override: _override,
    port: _port,
  );

  static String resolveBaseUrl({
    String override = '',
    int port = 8000,
    TargetPlatform? platform,
  }) {
    if (override.isNotEmpty) return override;
    final target = platform ?? defaultTargetPlatform;
    final host = target == TargetPlatform.android ? '10.0.2.2' : '127.0.0.1';
    return Uri(
      scheme: 'http',
      host: host,
      port: port,
      path: '/api/consumer',
    ).toString();
  }

  static Uri uri(String path) {
    final uri = Uri.parse('${baseUrl.replaceAll(RegExp(r'/$'), '')}/$path');
    if (!['https', 'http'].contains(uri.scheme) ||
        (!kDebugMode && uri.scheme != 'https')) {
      throw StateError('Release builds require an HTTPS API_BASE_URL.');
    }
    return uri;
  }
}
