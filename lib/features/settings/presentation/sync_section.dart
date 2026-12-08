import 'dart:async';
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
import '../../../data/sync/sync_engine.dart';
import '../../../data/sync/synced_device.dart';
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

  Future<void> _showFirebaseConfigDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final settings = ref.read(settingsProvider);
    final hasCustomConfig =
        (settings.firebaseProjectId?.trim().isNotEmpty ?? false) &&
            (settings.firebaseApiKey?.trim().isNotEmpty ?? false);

    final projectIdCtrl =
        TextEditingController(text: settings.firebaseProjectId ?? '');
    final apiKeyCtrl =
        TextEditingController(text: settings.firebaseApiKey ?? '');
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.syncFirebaseDialogTitle),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.syncFirebaseDialogGuide,
                    style: TextStyle(fontSize: 12, color: tokens.muted),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    key: const Key('firebase_project_id_field'),
                    controller: projectIdCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.syncFirebaseProjectIdLabel,
                      hintText: l10n.syncFirebaseProjectIdHint,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('firebase_api_key_field'),
                    controller: apiKeyCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.syncFirebaseApiKeyLabel,
                      hintText: l10n.syncFirebaseApiKeyHint,
                    ),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorText!,
                      style: TextStyle(fontSize: 12, color: tokens.danger),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            if (hasCustomConfig)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: tokens.danger),
                onPressed: () async {
                  await ref.read(vaultIdentityStoreProvider).clearAuthTokens();
                  await ref
                      .read(settingsProvider.notifier)
                      .setFirebaseConfig(projectId: null, apiKey: null);
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(l10n.syncFirebaseClearedNotice)),
                    );
                  }
                },
                child: Text(l10n.syncFirebaseClearAction),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.actionCancel),
            ),
            FilledButton(
              key: const Key('firebase_save_button'),
              onPressed: () async {
                final projectId = projectIdCtrl.text.trim();
                final apiKey = apiKeyCtrl.text.trim();
                if (projectId.isEmpty || apiKey.isEmpty) {
                  setDialogState(
                    () => errorText = l10n.syncFirebaseFieldsRequired,
                  );
                  return;
                }

                final previousConfig = ref.read(firebaseConfigProvider);
                final projectChanged =
                    previousConfig.projectId != projectId;
                final configChanged = previousConfig.projectId != projectId ||
                    previousConfig.apiKey != apiKey;

                if (configChanged) {
                  await ref.read(vaultIdentityStoreProvider).clearAuthTokens();
                }
                if (projectChanged) {
                  await PrefsSyncCursorStore(
                    ref.read(sharedPreferencesProvider),
                  ).setLastPullAtMs(0);
                  await ref.read(appDatabaseProvider).markAllSyncDirty();
                }

                await ref.read(settingsProvider.notifier).setFirebaseConfig(
                      projectId: projectId,
                      apiKey: apiKey,
                    );

                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(l10n.syncFirebaseSavedNotice)),
                  );
                }
                unawaited(ref.read(syncControllerProvider.notifier).syncNow());
              },
              child: Text(l10n.syncFirebaseSaveAndTest),
            ),
          ],
        ),
      ),
    );
    projectIdCtrl.dispose();
    apiKeyCtrl.dispose();
  }

  IconData _platformIcon(String platform) => switch (platform) {
        'windows' || 'macos' || 'linux' => Icons.computer_outlined,
        'android' => Icons.phone_android_outlined,
        _ => Icons.devices_outlined,
      };

  String _platformLabel(AppLocalizations l10n, String platform) =>
      switch (platform) {
        'windows' => l10n.syncDevicePlatformWindows,
        'android' => l10n.syncDevicePlatformAndroid,
        'macos' => 'macOS',
        'linux' => 'Linux',
        _ => l10n.syncDevicePlatformOther,
      };

  Future<void> _showRenameDeviceDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final nextName = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDeviceDialog(initialName: currentName),
    );

    if (nextName != null && nextName.isNotEmpty && nextName != currentName) {
      await ref
          .read(deviceRegistryProvider.notifier)
          .renameLocalDevice(nextName);
      ref.read(syncControllerProvider.notifier).scheduleSync();
    }
  }

  Future<void> _confirmRemoveDevice(
    BuildContext context,
    WidgetRef ref,
    SyncedDevice device,
  ) async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.syncDeviceRemoveConfirmTitle),
        content: Text(l10n.syncDeviceRemoveConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: tokens.danger,
              foregroundColor: tokens.onColor(tokens.danger),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref
          .read(deviceRegistryProvider.notifier)
          .removeRemoteDevice(device.id);
      ref.read(syncControllerProvider.notifier).scheduleSync();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final syncState = ref.watch(syncControllerProvider);
    final registry = ref.watch(deviceRegistryProvider);
    final effectiveConfig = ref.watch(firebaseConfigProvider);
    final (savedProjectId, savedApiKey) = ref.watch(
      settingsProvider.select((s) => (s.firebaseProjectId, s.firebaseApiKey)),
    );
    final isUsingEnvFallback = effectiveConfig.isConfigured &&
        ((savedProjectId?.trim().isEmpty ?? true) ||
            (savedApiKey?.trim().isEmpty ?? true));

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
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('configure_firebase_button'),
              icon: const Icon(Icons.cloud_outlined, size: 18),
              label: Text(l10n.syncConfigureFirebaseAction),
              onPressed: () => _showFirebaseConfigDialog(context, ref),
            ),
          ] else if (isUsingEnvFallback) ...[
            const SizedBox(height: 6),
            Text(
              l10n.syncFirebaseEnvBadge,
              style: TextStyle(fontSize: 11, color: tokens.muted),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (syncState.status != SyncStatus.notConfigured)
                OutlinedButton.icon(
                  key: const Key('configure_firebase_button'),
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: Text(l10n.syncEditFirebaseAction),
                  onPressed: () => _showFirebaseConfigDialog(context, ref),
                ),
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
          const SizedBox(height: 16),
          Divider(height: 1, color: tokens.border),
          const SizedBox(height: 14),
          Text(
            l10n.syncConnectedDevicesTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Container(
            key: const Key('local_device_tile'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: tokens.bg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: tokens.border, width: 1),
            ),
            child: Row(
              children: [
                Icon(
                  _platformIcon(registry.localDevice.platform),
                  size: 18,
                  color: tokens.muted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          registry.localDevice.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: tokens.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surface2,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: tokens.border, width: 1),
                        ),
                        child: Text(
                          l10n.syncThisDeviceBadge,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: tokens.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('randomize_device_name_button'),
                  icon: const Icon(Icons.casino_outlined, size: 18),
                  color: tokens.muted,
                  tooltip: l10n.syncDeviceRandomizeTooltip,
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    await ref
                        .read(deviceRegistryProvider.notifier)
                        .randomizeLocalDeviceName();
                    ref.read(syncControllerProvider.notifier).scheduleSync();
                  },
                ),
                IconButton(
                  key: const Key('rename_device_button'),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  color: tokens.muted,
                  tooltip: l10n.actionEdit,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _showRenameDeviceDialog(
                    context,
                    ref,
                    registry.localDevice.name,
                  ),
                ),
              ],
            ),
          ),
          if (registry.remoteDevices.isEmpty) ...[
            const SizedBox(height: 10),
            Text(
              l10n.syncConnectedDevicesEmpty,
              style: TextStyle(fontSize: 12, color: tokens.muted),
            ),
          ] else ...[
            const SizedBox(height: 8),
            for (var i = 0; i < registry.remoteDevices.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _RemoteDeviceTile(
                device: registry.remoteDevices[i],
                platformIcon: _platformIcon(registry.remoteDevices[i].platform),
                platformLabel:
                    _platformLabel(l10n, registry.remoteDevices[i].platform),
                onRemove: () => _confirmRemoveDevice(
                  context,
                  ref,
                  registry.remoteDevices[i],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _RemoteDeviceTile extends StatelessWidget {
  const _RemoteDeviceTile({
    required this.device,
    required this.platformIcon,
    required this.platformLabel,
    required this.onRemove,
  });

  final SyncedDevice device;
  final IconData platformIcon;
  final String platformLabel;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final localTime = DateTime.fromMillisecondsSinceEpoch(
      device.lastSeenAtMs,
      isUtc: true,
    ).toLocal();
    final formattedTime = DateFormat('d MMM HH:mm', 'tr').format(localTime);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tokens.border, width: 1),
      ),
      child: Row(
        children: [
          Icon(platformIcon, size: 18, color: tokens.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: tokens.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$platformLabel · ${l10n.syncDeviceLastSeen(formattedTime)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: tokens.muted,
                    fontFeatures: PomoflowTheme.tabularFeatures,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('remove_device_${device.id}'),
            icon: const Icon(Icons.close, size: 18),
            color: tokens.muted,
            tooltip: l10n.actionDelete,
            visualDensity: VisualDensity.compact,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

class _RenameDeviceDialog extends StatefulWidget {
  const _RenameDeviceDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameDeviceDialog> createState() => _RenameDeviceDialogState();
}

class _RenameDeviceDialogState extends State<_RenameDeviceDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.syncDeviceRenameTitle),
      content: SizedBox(
        width: 360,
        child: TextField(
          key: const Key('rename_device_input'),
          controller: _ctrl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: l10n.syncDeviceRenameHint,
          ),
          onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const Key('rename_device_save_button'),
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          child: Text(l10n.actionSave),
        ),
      ],
    );
  }
}
