import 'dart:math';
import 'dart:convert';
import 'package:crypto/crypto.dart' as hash_crypto;
import 'package:flutter/foundation.dart';

/// Holds a device's zero-knowledge vault identity:
/// - 128-bit random [vaultIdBytes] (Firestore path namespace)
/// - 256-bit random [vaultKeyBytes] (XChaCha20-Poly1305 symmetric key)
@immutable
class VaultIdentity {
  VaultIdentity({
    required Uint8List vaultIdBytes,
    required Uint8List vaultKeyBytes,
  })  : assert(vaultIdBytes.length == 16, 'vaultId must be 16 bytes'),
        assert(vaultKeyBytes.length == 32, 'vaultKey must be 32 bytes'),
        vaultIdBytes = Uint8List.fromList(vaultIdBytes),
        vaultKeyBytes = Uint8List.fromList(vaultKeyBytes);

  final Uint8List vaultIdBytes;
  final Uint8List vaultKeyBytes;

  static const _base32Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

  static VaultIdentity generate([Random? random]) {
    final rng = random ?? Random.secure();
    final id = Uint8List.fromList(List.generate(16, (_) => rng.nextInt(256)));
    final key = Uint8List.fromList(List.generate(32, (_) => rng.nextInt(256)));
    return VaultIdentity(vaultIdBytes: id, vaultKeyBytes: key);
  }

  /// URL-safe Firestore document ID (22 chars, no padding).
  String get vaultId => _encodeBase64UrlNoPad(vaultIdBytes);

  String get vaultKeyBase64Url => _encodeBase64UrlNoPad(vaultKeyBytes);

  /// QR payload URI: `pomoflow://pair?v=1&id=<id>&k=<key>`
  String toQrPayload() => 'pomoflow://pair?v=1&id=$vaultId&k=$vaultKeyBase64Url';

  /// High-entropy RFC4648 Base32 recovery code (50 bytes = 80 chars, 4-char groups)
  /// containing vaultId (16B) + vaultKey (32B) + SHA-256 checksum (2B).
  String toRecoveryCode() {
    final combined = Uint8List(50);
    combined.setRange(0, 16, vaultIdBytes);
    combined.setRange(16, 48, vaultKeyBytes);
    final check = _checksum2(combined.sublist(0, 48));
    combined[48] = check[0];
    combined[49] = check[1];

    final raw = _base32Encode(combined);
    final groups = <String>[];
    for (var i = 0; i < raw.length; i += 4) {
      groups.add(raw.substring(i, min(i + 4, raw.length)));
    }
    return groups.join('-');
  }

  /// Parses either a `pomoflow://pair?...` QR URI or a grouped Base32 recovery code.
  static VaultIdentity parse(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Empty pairing payload');
    }

    if (trimmed.startsWith('pomoflow://')) {
      final uri = Uri.tryParse(trimmed);
      if (uri == null || uri.host != 'pair') {
        throw const FormatException('Invalid QR URI');
      }
      final idStr = uri.queryParameters['id'];
      final keyStr = uri.queryParameters['k'];
      if (idStr == null || keyStr == null) {
        throw const FormatException('Missing id or key in QR URI');
      }
      final idBytes = _decodeBase64UrlNoPad(idStr);
      final keyBytes = _decodeBase64UrlNoPad(keyStr);
      if (idBytes.length != 16 || keyBytes.length != 32) {
        throw const FormatException('Invalid key lengths in QR URI');
      }
      return VaultIdentity(vaultIdBytes: idBytes, vaultKeyBytes: keyBytes);
    }

    // Parse Base32 recovery code
    final cleaned =
        trimmed.toUpperCase().replaceAll(RegExp(r'[\s\-]'), '');
    if (cleaned.length != 80) {
      throw const FormatException('Invalid recovery code length');
    }
    final bytes = _base32Decode(cleaned);
    if (bytes.length != 50) {
      throw const FormatException('Decoded recovery code must be 50 bytes');
    }
    final payload = bytes.sublist(0, 48);
    final expectedCheck = _checksum2(payload);
    if (bytes[48] != expectedCheck[0] || bytes[49] != expectedCheck[1]) {
      throw const FormatException('Recovery code checksum mismatch');
    }
    return VaultIdentity(
      vaultIdBytes: bytes.sublist(0, 16),
      vaultKeyBytes: bytes.sublist(16, 48),
    );
  }

  static List<int> _checksum2(Uint8List data) {
    final digest = hash_crypto.sha256.convert(data).bytes;
    return [digest[0], digest[1]];
  }

  static String _encodeBase64UrlNoPad(Uint8List bytes) =>
      base64UrlEncode(bytes).replaceAll('=', '');

  static Uint8List _decodeBase64UrlNoPad(String value) {
    final mod = value.length % 4;
    final padded = mod == 0 ? value : value + ('=' * (4 - mod));
    return Uint8List.fromList(base64Url.decode(padded));
  }

  static String _base32Encode(Uint8List data) {
    final out = StringBuffer();
    var buffer = 0;
    var bitsLeft = 0;
    for (final b in data) {
      buffer = (buffer << 8) | b;
      bitsLeft += 8;
      while (bitsLeft >= 5) {
        bitsLeft -= 5;
        out.write(_base32Alphabet[(buffer >> bitsLeft) & 0x1F]);
      }
    }
    if (bitsLeft > 0) {
      out.write(_base32Alphabet[(buffer << (5 - bitsLeft)) & 0x1F]);
    }
    return out.toString();
  }

  static Uint8List _base32Decode(String input) {
    final out = <int>[];
    var buffer = 0;
    var bitsLeft = 0;
    for (var i = 0; i < input.length; i++) {
      final idx = _base32Alphabet.indexOf(input[i]);
      if (idx < 0) {
        throw FormatException('Invalid Base32 character: ${input[i]}');
      }
      buffer = (buffer << 5) | idx;
      bitsLeft += 5;
      if (bitsLeft >= 8) {
        bitsLeft -= 8;
        out.add((buffer >> bitsLeft) & 0xFF);
      }
    }
    return Uint8List.fromList(out);
  }

  @override
  bool operator ==(Object other) =>
      other is VaultIdentity &&
      listEquals(vaultIdBytes, other.vaultIdBytes) &&
      listEquals(vaultKeyBytes, other.vaultKeyBytes);

  @override
  int get hashCode => Object.hash(
        Object.hashAll(vaultIdBytes),
        Object.hashAll(vaultKeyBytes),
      );
}
