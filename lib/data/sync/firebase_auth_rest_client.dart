import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/clock/clock.dart';
import '../crypto/vault_identity_store.dart';
import 'firebase_config.dart';

class FirebaseAuthException implements Exception {
  FirebaseAuthException(this.message, [this.statusCode]);
  final String message;
  final int? statusCode;

  @override
  String toString() => 'FirebaseAuthException($statusCode): $message';
}

/// Pure Dart REST client for Firebase Anonymous Authentication.
/// Avoids native C++ Firebase SDK dependencies on Windows.
class FirebaseAuthRestClient {
  FirebaseAuthRestClient({
    required this._config,
    required VaultIdentityStore identityStore,
    required this._clock,
    http.Client? httpClient,
  })  : _store = identityStore,
        _http = httpClient ?? http.Client();

  final FirebaseConfig _config;
  final VaultIdentityStore _store;
  final Clock _clock;
  final http.Client _http;

  Future<String> getValidIdToken({bool forceRefresh = false}) async {
    if (!_config.isConfigured) {
      throw FirebaseAuthException('Firebase config is missing');
    }

    final nowMs = _clock.nowUtc().millisecondsSinceEpoch;
    final cached = await _store.loadAuthTokens();

    // Reuse cached idToken if still valid with 60s safety buffer.
    if (!forceRefresh &&
        cached.idToken != null &&
        cached.idToken!.isNotEmpty &&
        cached.expiryMs > nowMs + 60000) {
      return cached.idToken!;
    }

    // Try refreshing existing anonymous session first.
    if (cached.refreshToken != null && cached.refreshToken!.isNotEmpty) {
      try {
        return await _refreshIdToken(cached.refreshToken!, nowMs);
      } catch (_) {
        // Fall through to fresh anonymous sign-up if refresh token revoked.
        await _store.clearAuthTokens();
      }
    }

    return _signInAnonymously(nowMs);
  }

  Future<String> _signInAnonymously(int nowMs) async {
    final uri = Uri.https(
      'identitytoolkit.googleapis.com',
      '/v1/accounts:signUp',
      {'key': _config.apiKey},
    );
    final res = await _http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'returnSecureToken': true}),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw FirebaseAuthException(
        'Anonymous sign-in failed: ${res.body}',
        res.statusCode,
      );
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final idToken = body['idToken'] as String?;
    final refreshToken = body['refreshToken'] as String?;
    final expiresInSec = int.tryParse('${body['expiresIn'] ?? 3600}') ?? 3600;
    if (idToken == null || refreshToken == null) {
      throw FirebaseAuthException('Malformed anonymous auth response');
    }

    await _store.saveAuthTokens(
      idToken: idToken,
      refreshToken: refreshToken,
      expiryMs: nowMs + (expiresInSec * 1000),
    );
    return idToken;
  }

  Future<String> _refreshIdToken(String refreshToken, int nowMs) async {
    final uri = Uri.https(
      'securetoken.googleapis.com',
      '/v1/token',
      {'key': _config.apiKey},
    );
    final res = await _http.post(
      uri,
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'grant_type': 'refresh_token',
        'refresh_token': refreshToken,
      },
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw FirebaseAuthException(
        'Token refresh failed: ${res.body}',
        res.statusCode,
      );
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final idToken = body['id_token'] as String?;
    final nextRefresh = body['refresh_token'] as String? ?? refreshToken;
    final expiresInSec = int.tryParse('${body['expires_in'] ?? 3600}') ?? 3600;
    if (idToken == null) {
      throw FirebaseAuthException('Malformed token refresh response');
    }

    await _store.saveAuthTokens(
      idToken: idToken,
      refreshToken: nextRefresh,
      expiryMs: nowMs + (expiresInSec * 1000),
    );
    return idToken;
  }
}
