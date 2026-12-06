import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../crypto/vault_identity.dart';
import 'sync_engine.dart';

enum SyncStatus {
  notConfigured,
  idle,
  syncing,
  error,
}

@immutable
class SyncUiState {
  const SyncUiState({
    required this.status,
    this.lastSyncAtMs = 0,
    this.errorMessage,
  });

  final SyncStatus status;
  final int lastSyncAtMs;
  final String? errorMessage;

  SyncUiState copyWith({
    SyncStatus? status,
    int? lastSyncAtMs,
    String? Function()? errorMessage,
  }) {
    return SyncUiState(
      status: status ?? this.status,
      lastSyncAtMs: lastSyncAtMs ?? this.lastSyncAtMs,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
    );
  }
}

class SyncController extends StateNotifier<SyncUiState> {
  SyncController(this._engine)
      : super(
          SyncUiState(
            status: _engine.isConfigured
                ? SyncStatus.idle
                : SyncStatus.notConfigured,
            lastSyncAtMs: _engine.lastSyncAtMs,
          ),
        );

  final SyncEngine _engine;
  Timer? _debounce;
  bool _inFlight = false;

  bool get isConfigured => _engine.isConfigured;

  Future<VaultIdentity> getOrCreateIdentity() => _engine.getOrCreateIdentity();

  Future<void> syncNow() async {
    if (!_engine.isConfigured || _inFlight) return;
    _inFlight = true;
    state = state.copyWith(
      status: SyncStatus.syncing,
      errorMessage: () => null,
    );
    try {
      await _engine.syncNow();
      state = state.copyWith(
        status: SyncStatus.idle,
        lastSyncAtMs: _engine.lastSyncAtMs,
        errorMessage: () => null,
      );
    } catch (e) {
      state = state.copyWith(
        status: SyncStatus.error,
        errorMessage: () => e.toString(),
      );
    } finally {
      _inFlight = false;
    }
  }

  void scheduleSync() {
    if (!_engine.isConfigured) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () {
      unawaited(syncNow());
    });
  }

  /// Parses QR URI or Base32 recovery code, switches vault identity, and merges.
  Future<void> pairWithInput(String rawInput) async {
    final identity = VaultIdentity.parse(rawInput);
    await _engine.pairWith(identity);
    if (_engine.isConfigured) {
      await syncNow();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
