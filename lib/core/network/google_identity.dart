import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'api_client.dart';

/// Obtains an ID token for the backend. The backend remains responsible for
/// validating the token and matching its Google subject to the consumer.
class ConsumerGoogleIdentity {
  ConsumerGoogleIdentity._();

  static const _webClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const _localConfig = MethodChannel(
    'com.palengkeiq.consumer/local_config',
  );
  static Future<void>? _initialization;

  static Future<({String idToken, String email})> authenticate() async {
    final clientId = _webClientId.isNotEmpty
        ? _webClientId
        : await _localConfig.invokeMethod<String>('googleWebClientId');
    if (clientId == null || clientId.isEmpty) {
      throw ApiException(0, 'Google sign-in is not configured for this build.');
    }

    final google = GoogleSignIn.instance;
    try {
      await (_initialization ??= google.initialize(serverClientId: clientId));
    } catch (_) {
      _initialization = null;
      rethrow;
    }
    if (!google.supportsAuthenticate()) {
      throw ApiException(0, 'Google sign-in is available in the Android app.');
    }

    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw ApiException(0, 'Google did not return a sign-in credential. Try again.');
    }
    return (idToken: idToken, email: account.email);
  }
}
