import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'vault_identity.dart';

/// Ciphertext envelope stored in Firestore `/vaults/{vaultId}/entries/{entryId}`.
/// Contains zero plaintext metadata about session notes, tags, mode, or duration.
@immutable
class EncryptedEnvelope {
  const EncryptedEnvelope({
    required this.entryId,
    required this.ciphertextBase64,
    required this.nonceBase64,
    required this.updatedAtMs,
    required this.deleted,
    this.schemaVersion = 1,
  });

  final String entryId;
  final String ciphertextBase64;
  final String nonceBase64;
  final int updatedAtMs;
  final bool deleted;
  final int schemaVersion;
}

/// Zero-knowledge AEAD encryption using XChaCha20-Poly1305:
/// - 256-bit key ([VaultIdentity.vaultKeyBytes])
/// - Fresh 192-bit (24-byte) CSPRNG nonce per encryption
/// - AAD = UTF-8(`$vaultId:$entryId`) to prevent cross-document ciphertext swapping
class VaultCrypto {
  VaultCrypto({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  final _cipher = Xchacha20.poly1305Aead();

  static const _nonceLength = 24;
  static const _macLength = 16;

  Future<EncryptedEnvelope> encrypt({
    required VaultIdentity identity,
    required String entryId,
    required Map<String, dynamic> payload,
    required int updatedAtMs,
    required bool deleted,
  }) async {
    final nonce = List<int>.generate(_nonceLength, (_) => _random.nextInt(256));
    final secretKey = SecretKey(identity.vaultKeyBytes);
    final plaintext = utf8.encode(jsonEncode(payload));
    final aad = utf8.encode('${identity.vaultId}:$entryId');

    final box = await _cipher.encrypt(
      plaintext,
      secretKey: secretKey,
      nonce: nonce,
      aad: aad,
    );

    final combined = Uint8List(box.cipherText.length + box.mac.bytes.length);
    combined.setRange(0, box.cipherText.length, box.cipherText);
    combined.setRange(box.cipherText.length, combined.length, box.mac.bytes);

    return EncryptedEnvelope(
      entryId: entryId,
      ciphertextBase64: base64Encode(combined),
      nonceBase64: base64Encode(nonce),
      updatedAtMs: updatedAtMs,
      deleted: deleted,
      schemaVersion: 1,
    );
  }

  Future<Map<String, dynamic>> decrypt({
    required VaultIdentity identity,
    required EncryptedEnvelope envelope,
  }) async {
    final combined = base64Decode(envelope.ciphertextBase64);
    if (combined.length < _macLength) {
      throw const FormatException('Ciphertext too short');
    }
    final cipherText = combined.sublist(0, combined.length - _macLength);
    final macBytes = combined.sublist(combined.length - _macLength);
    final nonce = base64Decode(envelope.nonceBase64);
    if (nonce.length != _nonceLength) {
      throw const FormatException('Invalid XChaCha20 nonce length');
    }

    final secretKey = SecretKey(identity.vaultKeyBytes);
    final aad = utf8.encode('${identity.vaultId}:${envelope.entryId}');
    final box = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));

    final clearBytes = await _cipher.decrypt(
      box,
      secretKey: secretKey,
      aad: aad,
    );

    final decoded = jsonDecode(utf8.decode(clearBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Decrypted payload is not a JSON object');
    }
    return decoded;
  }
}
