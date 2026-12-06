import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/pomoflow_theme.dart';
import '../../../core/theme/pomoflow_tokens.dart';
import '../../../data/providers.dart';
import '../../../data/sync/sync_controller.dart';
import '../../../l10n/app_localizations.dart';
import 'qr_scanner_screen.dart';

class SyncSection extends ConsumerWidget {
  const SyncSection({super.key});

  Future<void> _showThisDeviceDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final identity =
        await ref.read(syncControllerProvider.notifier).getOrCreateIdentity();
    if (!context.mounted) return;

    final qrPayload = identity.toQrPayload();
    final recoveryCode = identity.toRecoveryCode();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.syncShowDeviceAction),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tokens.border, width: 1),
                  ),
                  child: QrImageView(
                    data: qrPayload,
                    version: QrVersions.auto,
                    size: 200,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.syncRecoveryCodeLabel,
                    style: Theme.of(ctx).textTheme.labelMedium,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tokens.surface2,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tokens.border, width: 1),
                  ),
                  child: SelectableText(
                    recoveryCode,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      height: 1.5,
                      fontFeatures: PomoflowTheme.tabularFeatures,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.syncSecurityWarning,
                  style: TextStyle(fontSize: 12, color: tokens.muted),
                ),
              ],
            ),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: recoveryCode));
              if (ctx.mounted) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text(l10n.syncCodeCopied)),
                );
              }
            },
            child: Text(l10n.syncCopyCodeAction),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.actionCancel),
          ),
        ],
      ),
    );
  }

  Future<void> _showPairDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final ctrl = TextEditingController();
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.syncPairDeviceAction),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (Platform.isAndroid) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.qr_code_scanner, size: 18),
                      label: Text(l10n.syncScanQrAction),
                      onPressed: () async {
                        final scanned = await Navigator.of(ctx).push<String>(
                          MaterialPageRoute(
                            builder: (_) => const QrScannerScreen(),
                          ),
                        );
                        if (scanned != null && ctx.mounted) {
                          ctrl.text = scanned;
                          setDialogState(() => errorText = null);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                TextField(
                  controller: ctrl,
                  minLines: 2,
                  maxLines: 4,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.syncRecoveryCodeLabel,
                    hintText: l10n.syncRecoveryCodeHint,
                    errorText: errorText,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.syncSecurityWarning,
                  style: TextStyle(fontSize: 11, color: tokens.muted),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.actionCancel),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await ref
                      .read(syncControllerProvider.notifier)
                      .pairWithInput(ctrl.text);
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(l10n.syncPairedSuccess)),
                    );
                  }
                } on FormatException {
                  setDialogState(() => errorText = l10n.syncInvalidCode);
                } catch (e) {
                  setDialogState(() => errorText = e.toString());
                }
              },
              child: Text(l10n.syncPairConfirmAction),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final syncState = ref.watch(syncControllerProvider);

    final statusText = switch (syncState.status) {
      SyncStatus.notConfigured => l10n.syncStatusNotConfigured,
      SyncStatus.syncing => l10n.syncStatusSyncing,
      SyncStatus.error => l10n.syncStatusError(syncState.errorMessage ?? ''),
      SyncStatus.idle => syncState.lastSyncAtMs > 0
          ? l10n.syncStatusSuccess(
              DateFormat('HH:mm').format(
                DateTime.fromMillisecondsSinceEpoch(
                  syncState.lastSyncAtMs,
                  isUtc: true,
                ).toLocal(),
              ),
            )
          : l10n.syncStatusIdle,
    };

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: switch (syncState.status) {
                    SyncStatus.notConfigured => tokens.muted,
                    SyncStatus.syncing => tokens.focus,
                    SyncStatus.error => tokens.danger,
                    SyncStatus.idle => tokens.breakAccent,
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 13,
                    color: syncState.status == SyncStatus.error
                        ? tokens.danger
                        : tokens.text,
                    fontFeatures: PomoflowTheme.tabularFeatures,
                  ),
                ),
              ),
              if (syncState.status != SyncStatus.notConfigured)
                OutlinedButton(
                  onPressed: syncState.status == SyncStatus.syncing
                      ? null
                      : () =>
                          ref.read(syncControllerProvider.notifier).syncNow(),
                  child: Text(l10n.syncNowAction),
                ),
            ],
          ),
          if (syncState.status == SyncStatus.notConfigured) ...[
            const SizedBox(height: 8),
            Text(
              l10n.syncFirebaseConfigHint,
              style: TextStyle(fontSize: 12, color: tokens.muted),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.qr_code_2, size: 18),
                label: Text(l10n.syncShowDeviceAction),
                onPressed: () => _showThisDeviceDialog(context, ref),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.link, size: 18),
                label: Text(l10n.syncPairDeviceAction),
                onPressed: () => _showPairDialog(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
