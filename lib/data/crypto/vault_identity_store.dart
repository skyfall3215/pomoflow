import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'vault_identity.dart';

/// Minimal abstraction over platform secure storage for testability.
abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  FlutterSecureKeyValueStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Persists [VaultIdentity] and Firebase Anonymous Auth refresh/id tokens
/// in Android Keystore / Windows Credential Manager.
class VaultIdentityStore {
  VaultIdentityStore(this._store);

  final SecureKeyValueStore _store;

  static const _kVaultId = 'pomoflow.vault_id_b64';
  static const _kVaultKey = 'pomoflow.vault_key_b64';
  static const _kRefreshToken = 'pomoflow.fb_refresh_token';
  static const _kIdToken = 'pomoflow.fb_id_token';
  static const _kIdTokenExpiry = 'pomoflow.fb_id_token_expiry_ms';

  Future<VaultIdentity?> loadIdentity() async {
    final idStr = await _store.read(_kVaultId);
    final keyStr = await _store.read(_kVaultKey);
    if (idStr == null || keyStr == null) return null;
    try {
      final idBytes = Uint8List.fromList(base64Decode(idStr));
      final keyBytes = Uint8List.fromList(base64Decode(keyStr));
      if (idBytes.length != 16 || keyBytes.length != 32) return null;
      return VaultIdentity(vaultIdBytes: idBytes, vaultKeyBytes: keyBytes);
    } catch (_) {
      return null;
    }
  }

  Future<VaultIdentity> getOrCreateIdentity() async {
    final existing = await loadIdentity();
    if (existing != null) return existing;
    final fresh = VaultIdentity.generate();
    await saveIdentity(fresh);
    return fresh;
  }

  Future<void> saveIdentity(VaultIdentity identity) async {
    await _store.write(_kVaultId, base64Encode(identity.vaultIdBytes));
    await _store.write(_kVaultKey, base64Encode(identity.vaultKeyBytes));
  }

  Future<({String? idToken, String? refreshToken, int expiryMs})>
      loadAuthTokens() async {
    final idToken = await _store.read(_kIdToken);
    final refreshToken = await _store.read(_kRefreshToken);
    final expiryStr = await _store.read(_kIdTokenExpiry);
    return (
      idToken: idToken,
      refreshToken: refreshToken,
      expiryMs: int.tryParse(expiryStr ?? '') ?? 0,
    );
  }

  Future<void> saveAuthTokens({
    required String idToken,
    required String refreshToken,
    required int expiryMs,
  }) async {
    await _store.write(_kIdToken, idToken);
    await _store.write(_kRefreshToken, refreshToken);
    await _store.write(_kIdTokenExpiry, expiryMs.toString());
  }

  Future<void> clearAuthTokens() async {
    await _store.delete(_kIdToken);
    await _store.delete(_kRefreshToken);
    await _store.delete(_kIdTokenExpiry);
  }
}
