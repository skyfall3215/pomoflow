import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../l10n/app_localizations.dart';

/// Full-screen QR code scanner for pairing a device via `pomoflow://pair` URIs.
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({
    super.key,
    this.controller,
    this.isSupportedOverride,
  });

  /// Optional controller override for testing.
  final MobileScannerController? controller;

  /// Optional platform support override for testing.
  final bool? isSupportedOverride;

  /// Returns whether `mobile_scanner` supports live camera scanning on [platform].
  static bool isPlatformSupportedForTarget(
    TargetPlatform platform, {
    bool isWeb = kIsWeb,
  }) {
    if (isWeb) return true;
    return platform == TargetPlatform.android ||
        platform == TargetPlatform.iOS ||
        platform == TargetPlatform.macOS;
  }

  /// Returns whether live QR camera scanning is supported on the current platform.
  static bool get isPlatformSupported =>
      isPlatformSupportedForTarget(defaultTargetPlatform);

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen>
    with WidgetsBindingObserver {
  MobileScannerController? _controller;
  bool _ownsController = false;
  bool _isSupported = false;
  bool _captured = false;
  bool _disposed = false;
  bool _starting = false;
  Object? _unexpectedError;

  @override
  void initState() {
    super.initState();
    _isSupported =
        widget.isSupportedOverride ?? QrScannerScreen.isPlatformSupported;

    if (_isSupported) {
      WidgetsBinding.instance.addObserver(this);
      if (widget.controller != null) {
        _controller = widget.controller;
        _ownsController = false;
      } else {
        _controller = MobileScannerController(
          autoStart: false,
          detectionSpeed: DetectionSpeed.normal,
          facing: CameraFacing.back,
          formats: const [BarcodeFormat.qrCode],
        );
        _ownsController = true;
      }

      if (!_controller!.autoStart) {
        unawaited(_startScanner());
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (!_isSupported ||
        controller == null ||
        _disposed ||
        _captured ||
        _starting) {
      return;
    }

    if (!controller.value.hasCameraPermission) {
      if (state == AppLifecycleState.resumed &&
          controller.value.error?.errorCode ==
              MobileScannerErrorCode.permissionDenied) {
        unawaited(_startScanner(forceReset: true));
      }
      return;
    }

    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(_startScanner());
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
        unawaited(_stopControllerSafely());
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        break;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (_isSupported) {
      WidgetsBinding.instance.removeObserver(this);
    }
    final controller = _controller;
    super.dispose();
    if (controller != null) {
      if (_ownsController) {
        unawaited(
          Future<void>.microtask(() => _disposeOwnedController(controller)),
        );
      } else {
        unawaited(
          Future<void>.microtask(
            () => _stopControllerInstanceSafely(controller),
          ),
        );
      }
    }
  }

  Future<void> _disposeOwnedController(
    MobileScannerController controller,
  ) async {
    try {
      await controller.dispose();
    } catch (_) {
      // Ignore dispose errors during teardown.
    }
  }

  Future<void> _stopControllerSafely() async {
    final controller = _controller;
    if (controller == null) return;
    await _stopControllerInstanceSafely(controller);
  }

  Future<void> _stopControllerInstanceSafely(
    MobileScannerController controller,
  ) async {
    try {
      if (controller.value.isRunning) {
        await controller.stop();
      }
    } catch (_) {
      // Ignore stop errors if controller is already stopped/disposed.
    }
  }

  Future<void> _resetPlatformSafely() async {
    await _stopControllerSafely();
    try {
      await MobileScannerPlatform.instance.stop();
    } catch (_) {
      // Ignore if platform camera was already stopped.
    }
  }

  Future<void> _startScanner({bool forceReset = false}) async {
    final controller = _controller;
    if (!_isSupported ||
        controller == null ||
        _disposed ||
        _captured ||
        _starting) {
      return;
    }

    _starting = true;
    if (_unexpectedError != null && mounted) {
      setState(() => _unexpectedError = null);
    }

    try {
      if (forceReset) {
        await _resetPlatformSafely();
        if (_disposed || !mounted) return;
      }

      await controller.start();
      if (_disposed || !mounted) return;

      // Recover once if a stale singleton texture/camera session was left open.
      if (controller.value.error?.errorCode ==
          MobileScannerErrorCode.controllerAlreadyInitialized) {
        await _resetPlatformSafely();
        if (_disposed || !mounted) return;
        await controller.start();
      }
    } catch (error) {
      if (!_disposed && mounted) {
        setState(() => _unexpectedError = error);
      }
    } finally {
      _starting = false;
    }
  }

  Future<void> _retry() async {
    if (_disposed || _captured) return;
    await _startScanner(forceReset: true);
  }

  Future<void> _toggleTorch() async {
    final controller = _controller;
    if (controller == null || _disposed || !controller.value.isRunning) {
      return;
    }
    try {
      await controller.toggleTorch();
    } catch (_) {
      // Torch toggle failure should never break scanning.
    }
  }

  Future<void> _handleDetect(BarcodeCapture capture) async {
    if (_captured || _disposed) return;

    String? matchedValue;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value != null && value.startsWith('pomoflow://pair')) {
        matchedValue = value;
        break;
      }
    }
    if (matchedValue == null) return;

    _captured = true;
    await _stopControllerSafely();
    if (!mounted) return;
    Navigator.of(context).pop(matchedValue);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = _controller;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.syncScanQrAction),
        actions: [
          if (_isSupported && controller != null && _unexpectedError == null)
            ValueListenableBuilder<MobileScannerState>(
              valueListenable: controller,
              builder: (context, state, _) {
                if (!state.isInitialized ||
                    !state.isRunning ||
                    state.error != null ||
                    state.torchState == TorchState.unavailable) {
                  return const SizedBox.shrink();
                }
                final isOn = state.torchState == TorchState.on;
                return IconButton(
                  key: const Key('qr_scanner_torch_button'),
                  tooltip: isOn ? 'Flaşı kapat' : 'Flaşı aç',
                  icon: Icon(
                    isOn ? Icons.flash_on : Icons.flash_off,
                  ),
                  onPressed: () => unawaited(_toggleTorch()),
                );
              },
            ),
        ],
      ),
      body: _buildBody(context, l10n),
    );
  }

  Widget _buildBody(BuildContext context, AppLocalizations l10n) {
    if (!_isSupported || _controller == null) {
      return _ScannerStatusView(
        key: const Key('qr_scanner_unsupported_view'),
        icon: Icons.videocam_off_outlined,
        title: 'Bu cihazda QR tarama desteklenmiyor',
        message:
            'Kamera ile QR kod tarama yalnızca mobil cihazlarda desteklenir. Eşleştirme için diğer cihazdaki kurtarma kodunu yapıştırabilirsiniz.',
        primaryActionLabel: l10n.actionCancel,
        onPrimaryAction: () => Navigator.of(context).pop(),
      );
    }

    if (_unexpectedError != null) {
      return _ScannerStatusView(
        key: const Key('qr_scanner_error_view'),
        icon: Icons.error_outline,
        title: 'Kamera başlatılamadı',
        message:
            'QR tarayıcı açılırken beklenmeyen bir sorun oluştu. Tekrar deneyebilir veya kurtarma kodunu elle girebilirsiniz.',
        detailText: '$_unexpectedError',
        primaryActionKey: const Key('qr_scanner_retry_button'),
        primaryActionLabel: 'Tekrar dene',
        primaryActionIcon: Icons.refresh,
        onPrimaryAction: () => unawaited(_retry()),
        secondaryActionKey: const Key('qr_scanner_back_button'),
        secondaryActionLabel: l10n.actionCancel,
        onSecondaryAction: () => Navigator.of(context).pop(),
      );
    }

    return MobileScanner(
      controller: _controller,
      onDetect: (capture) => unawaited(_handleDetect(capture)),
      placeholderBuilder: (context, _) => const _ScannerLoadingView(),
      overlayBuilder: (context, constraints) =>
          _ScannerOverlay(constraints: constraints),
      errorBuilder: (context, error, _) =>
          _buildScannerError(context, l10n, error),
    );
  }

  Widget _buildScannerError(
    BuildContext context,
    AppLocalizations l10n,
    MobileScannerException error,
  ) {
    final (IconData icon, String title, String message) =
        switch (error.errorCode) {
      MobileScannerErrorCode.permissionDenied => (
          Icons.no_photography_outlined,
          'Kamera izni gerekli',
          'QR kodu taramak için kamera erişimine izin vermeniz gerekiyor. İzin daha önce reddedildiyse cihaz ayarlarından Pomoflow için kamera iznini açıp tekrar deneyin.',
        ),
      MobileScannerErrorCode.unsupported => (
          Icons.videocam_off_outlined,
          'Kamera kullanılamıyor',
          'Bu cihazda kullanılabilir bir kamera bulunamadı veya kamera açılamadı. Bunun yerine kurtarma kodunu manuel girebilirsiniz.',
        ),
      MobileScannerErrorCode.controllerAlreadyInitialized => (
          Icons.restart_alt,
          'Kamera zaten aktif',
          'Önceki kamera oturumu kapanmamış görünüyor. Tekrar dene butonuna dokunarak tarayıcıyı sıfırlayabilirsiniz.',
        ),
      MobileScannerErrorCode.controllerDisposed ||
      MobileScannerErrorCode.controllerUninitialized => (
          Icons.error_outline,
          'Kamera hazır değil',
          'Tarayıcı başlatılamadı. Lütfen tekrar deneyin.',
        ),
      MobileScannerErrorCode.genericError => (
          Icons.error_outline,
          'Kamera başlatılamadı',
          'QR tarayıcı açılırken bir hata oluştu. Tekrar deneyebilir veya kurtarma kodunu elle girebilirsiniz.',
        ),
    };

    final detailParts = <String>[
      'Hata kodu: ${error.errorCode.name}',
      if (error.errorDetails?.code case final String code when code.isNotEmpty)
        code,
      if (error.errorDetails?.message case final String details
          when details.isNotEmpty)
        details,
    ];

    return _ScannerStatusView(
      key: const Key('qr_scanner_error_view'),
      icon: icon,
      title: title,
      message: message,
      detailText: detailParts.join(' · '),
      primaryActionKey: const Key('qr_scanner_retry_button'),
      primaryActionLabel: 'Tekrar dene',
      primaryActionIcon: Icons.refresh,
      onPrimaryAction: () => unawaited(_retry()),
      secondaryActionKey: const Key('qr_scanner_back_button'),
      secondaryActionLabel: l10n.actionCancel,
      onSecondaryAction: () => Navigator.of(context).pop(),
    );
  }
}

class _ScannerLoadingView extends StatelessWidget {
  const _ScannerLoadingView();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 16),
            Text(
              'Kamera başlatılıyor...',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerOverlay extends StatelessWidget {
  const _ScannerOverlay({required this.constraints});

  final BoxConstraints constraints;

  @override
  Widget build(BuildContext context) {
    final shortest = constraints.biggest.shortestSide;
    final boxSize = (shortest * 0.65).clamp(180.0, 280.0);

    return IgnorePointer(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: boxSize,
            height: boxSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.85),
                width: 2.5,
              ),
            ),
          ),
          Positioned(
            bottom: 36,
            left: 24,
            right: 24,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Diğer cihazdaki Pomoflow QR kodunu çerçeveye hizalayın',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerStatusView extends StatelessWidget {
  const _ScannerStatusView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.primaryActionLabel,
    required this.onPrimaryAction,
    this.detailText,
    this.primaryActionKey,
    this.primaryActionIcon,
    this.secondaryActionKey,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? detailText;
  final Key? primaryActionKey;
  final String primaryActionLabel;
  final IconData? primaryActionIcon;
  final VoidCallback onPrimaryAction;
  final Key? secondaryActionKey;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: colorScheme.error),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (detailText != null && detailText!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    detailText!,
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  if (secondaryActionLabel != null && onSecondaryAction != null)
                    OutlinedButton(
                      key: secondaryActionKey,
                      onPressed: onSecondaryAction,
                      child: Text(secondaryActionLabel!),
                    ),
                  if (primaryActionIcon != null)
                    FilledButton.icon(
                      key: primaryActionKey,
                      onPressed: onPrimaryAction,
                      icon: Icon(primaryActionIcon, size: 18),
                      label: Text(primaryActionLabel),
                    )
                  else
                    FilledButton(
                      key: primaryActionKey,
                      onPressed: onPrimaryAction,
                      child: Text(primaryActionLabel),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
