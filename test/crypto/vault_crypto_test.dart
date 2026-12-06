import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pomoflow/data/crypto/vault_crypto.dart';
import 'package:pomoflow/data/crypto/vault_identity.dart';

void main() {
  group('VaultIdentity QR & Recovery Code', () {
    test('QR URI round-trips cleanly', () {
      final id = VaultIdentity.generate();
      final qr = id.toQrPayload();
      expect(qr, startsWith('pomoflow://pair?v=1&id='));

      final parsed = VaultIdentity.parse(qr);
      expect(parsed, id);
    });

    test('Base32 recovery code round-trips and detects single-char typo', () {
      final id = VaultIdentity.generate();
      final code = id.toRecoveryCode();

      // 80 Base32 chars grouped in 20 blocks of 4 separated by 19 hyphens = 99 chars
      expect(code.length, 99);
      expect(VaultIdentity.parse(code), id);
      expect(VaultIdentity.parse(code.toLowerCase().replaceAll('-', ' ')), id);

      // Flip last character -> checksum must reject
      final lastChar = code[code.length - 1];
      final flipped = lastChar == 'A' ? 'B' : 'A';
      final corrupted = '${code.substring(0, code.length - 1)}$flipped';
      expect(
        () => VaultIdentity.parse(corrupted),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('VaultCrypto (XChaCha20-Poly1305 + AAD)', () {
    final crypto = VaultCrypto();

    test('encrypt/decrypt round-trips Turkish UTF-8 payload with unique nonces',
        () async {
      final identity = VaultIdentity.generate();
      final payload = {
        'type': 'session',
        'data': {
          'id': 's-1',
          'note': 'Mitoloji okuması — İlyada 3. bölüm bitti.',
          'durationSeconds': 2400,
        },
      };

      final env1 = await crypto.encrypt(
        identity: identity,
        entryId: 'session_s-1',
        payload: payload,
        updatedAtMs: 1700000000000,
        deleted: false,
      );
      final env2 = await crypto.encrypt(
        identity: identity,
        entryId: 'session_s-1',
        payload: payload,
        updatedAtMs: 1700000000000,
        deleted: false,
      );

      // Fresh 192-bit nonce per encryption -> distinct nonces and ciphertexts
      expect(env1.nonceBase64, isNot(env2.nonceBase64));
      expect(env1.ciphertextBase64, isNot(env2.ciphertextBase64));
      expect(base64Decode(env1.nonceBase64).length, 24);

      final decrypted = await crypto.decrypt(identity: identity, envelope: env1);
      expect(decrypted, payload);
    });

    test('rejects wrong key, tampered ciphertext, and AAD entryId swap',
        () async {
      final idA = VaultIdentity.generate();
      final idB = VaultIdentity.generate();
      final env = await crypto.encrypt(
        identity: idA,
        entryId: 'session_1',
        payload: {'type': 'session', 'data': {'note': 'Gizli'}},
        updatedAtMs: 100,
        deleted: false,
      );

      // Wrong key
      await expectLater(
        () => crypto.decrypt(identity: idB, envelope: env),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );

      // Cross-document AAD swap
      final swapped = EncryptedEnvelope(
        entryId: 'session_2',
        ciphertextBase64: env.ciphertextBase64,
        nonceBase64: env.nonceBase64,
        updatedAtMs: env.updatedAtMs,
        deleted: env.deleted,
      );
      await expectLater(
        () => crypto.decrypt(identity: idA, envelope: swapped),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );

      // Tampered ciphertext byte
      final bytes = base64Decode(env.ciphertextBase64);
      bytes[0] ^= 0xFF;
      final tampered = EncryptedEnvelope(
        entryId: env.entryId,
        ciphertextBase64: base64Encode(bytes),
        nonceBase64: env.nonceBase64,
        updatedAtMs: env.updatedAtMs,
        deleted: env.deleted,
      );
      await expectLater(
        () => crypto.decrypt(identity: idA, envelope: tampered),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    });
  });
}
