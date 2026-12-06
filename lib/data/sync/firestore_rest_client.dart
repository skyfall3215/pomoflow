import 'dart:convert';
import 'package:http/http.dart' as http;
import '../crypto/vault_crypto.dart';
import 'firebase_config.dart';

class FirestoreRestException implements Exception {
  FirestoreRestException(this.message, [this.statusCode]);
  final String message;
  final int? statusCode;

  @override
  String toString() => 'FirestoreRestException($statusCode): $message';
}

/// Thin pure-Dart Firestore REST API client for `/vaults/{vaultId}/entries/{entryId}`.
class FirestoreRestClient {
  FirestoreRestClient({
    required this._config,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final FirebaseConfig _config;
  final http.Client _http;

  String get _docsBasePath =>
      '/v1/projects/${_config.projectId}/databases/(default)/documents';

  Future<void> upsertEntry({
    required String idToken,
    required String vaultId,
    required EncryptedEnvelope envelope,
  }) async {
    final uri = Uri.https(
      'firestore.googleapis.com',
      '$_docsBasePath/vaults/$vaultId/entries/${envelope.entryId}',
    );

    final body = {
      'fields': {
        'ciphertext': {'stringValue': envelope.ciphertextBase64},
        'nonce': {'stringValue': envelope.nonceBase64},
        'updatedAt': {'integerValue': envelope.updatedAtMs.toString()},
        'deleted': {'booleanValue': envelope.deleted},
        'schemaVersion': {'integerValue': envelope.schemaVersion.toString()},
      },
    };

    final res = await _http.patch(
      uri,
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw FirestoreRestException(
        'Firestore upsert failed: ${res.body}',
        res.statusCode,
      );
    }
  }

  /// Queries all encrypted entries in `/vaults/{vaultId}/entries` with
  /// `updatedAt > sinceUpdatedAtMs`, ordered ascending by `updatedAt`.
  Future<List<EncryptedEnvelope>> queryEntriesSince({
    required String idToken,
    required String vaultId,
    required int sinceUpdatedAtMs,
    int limit = 500,
  }) async {
    final uri = Uri.https(
      'firestore.googleapis.com',
      '$_docsBasePath/vaults/$vaultId:runQuery',
    );

    final query = {
      'structuredQuery': {
        'from': [
          {'collectionId': 'entries'},
        ],
        'where': {
          'fieldFilter': {
            'field': {'fieldPath': 'updatedAt'},
            'op': 'GREATER_THAN',
            'value': {'integerValue': sinceUpdatedAtMs.toString()},
          },
        },
        'orderBy': [
          {
            'field': {'fieldPath': 'updatedAt'},
            'direction': 'ASCENDING',
          },
        ],
        'limit': limit,
      },
    };

    final res = await _http.post(
      uri,
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(query),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw FirestoreRestException(
        'Firestore query failed: ${res.body}',
        res.statusCode,
      );
    }

    final decoded = jsonDecode(res.body);
    if (decoded is! List) return const [];

    final envelopes = <EncryptedEnvelope>[];
    for (final row in decoded) {
      if (row is! Map<String, dynamic>) continue;
      final doc = row['document'];
      if (doc is! Map<String, dynamic>) continue;
      final name = doc['name'] as String?;
      final fields = doc['fields'] as Map<String, dynamic>?;
      if (name == null || fields == null) continue;

      final entryId = name.split('/').last;
      final ciphertext =
          (fields['ciphertext'] as Map<String, dynamic>?)?['stringValue']
              as String?;
      final nonce =
          (fields['nonce'] as Map<String, dynamic>?)?['stringValue'] as String?;
      final updatedAtRaw =
          (fields['updatedAt'] as Map<String, dynamic>?)?['integerValue'];
      final deleted =
          (fields['deleted'] as Map<String, dynamic>?)?['booleanValue']
              as bool? ??
          false;
      final schemaRaw =
          (fields['schemaVersion'] as Map<String, dynamic>?)?['integerValue'];

      if (ciphertext == null || nonce == null || updatedAtRaw == null) {
        continue;
      }

      envelopes.add(
        EncryptedEnvelope(
          entryId: entryId,
          ciphertextBase64: ciphertext,
          nonceBase64: nonce,
          updatedAtMs: int.parse('$updatedAtRaw'),
          deleted: deleted,
          schemaVersion: int.tryParse('${schemaRaw ?? 1}') ?? 1,
        ),
      );
    }

    return envelopes;
  }
}
