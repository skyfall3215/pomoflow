import 'package:flutter/foundation.dart';

/// Firebase Spark project configuration supplied via `--dart-define`:
/// `--dart-define=FIREBASE_PROJECT_ID=... --dart-define=FIREBASE_API_KEY=...`
@immutable
class FirebaseConfig {
  const FirebaseConfig({
    required this.projectId,
    required this.apiKey,
  });

  factory FirebaseConfig.fromEnvironment() => const FirebaseConfig(
        projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
        apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
      );

  final String projectId;
  final String apiKey;

  bool get isConfigured => projectId.isNotEmpty && apiKey.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FirebaseConfig &&
          other.projectId == projectId &&
          other.apiKey == apiKey;

  @override
  int get hashCode => Object.hash(projectId, apiKey);
}
