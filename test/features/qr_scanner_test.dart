import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pomoflow/features/settings/presentation/qr_scanner_screen.dart';
import 'package:pomoflow/l10n/app_localizations.dart';

const _methodChannel = MethodChannel(
  'dev.steenbakker.mobile_scanner/scanner/method',
);
const _eventChannelName = 'dev.steenbakker.mobile_scanner/scanner/event';
const _eventMethodChannel = MethodChannel(_eventChannelName);

Future<void> _emitBarcodeEvent(String rawValue) async {
  final codec = const StandardMethodCodec();
  final payload = codec.encodeSuccessEnvelope(<String, Object?>{
    'name': 'barcode',
    'data': <Map<String, Object?>>[
      <String, Object?>{
        'rawValue': rawValue,
        'displayValue': rawValue,
        'format': BarcodeFormat.qrCode.rawValue,
        'type': BarcodeType.text.rawValue,
      },
    ],
    'image': <String, Object?>{
      'bytes': null,
      'width': 640.0,
      'height': 480.0,
    },
  });

  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(_eventChannelName, payload, (_) {});
}

Widget _wrapApp(Widget home) {
  return MaterialApp(
    locale: const Locale('tr'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> recordedCalls;
  late int permissionState;
  late bool permissionGrantResult;
  late Object? Function(int startAttempt) startBehavior;
  late int startAttempts;

  setUp(() {
    recordedCalls = <String>[];
    permissionState = 1; // authorized
    permissionGrantResult = true;
    startAttempts = 0;
    startBehavior = (_) => <String, Object?>{
          'textureId': 42,
          'size': <String, Object?>{'width': 640.0, 'height': 480.0},
          'currentTorchState': 0,
          'numberOfCameras': 2,
        };

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    messenger.setMockMethodCallHandler(_eventMethodChannel, (call) async {
      return null;
    });

    messenger.setMockMethodCallHandler(_methodChannel, (call) async {
      recordedCalls.add(call.method);
      switch (call.method) {
        case 'state':
          return permissionState;
        case 'request':
          if (permissionGrantResult) {
            permissionState = 1;
          }
          return permissionGrantResult;
        case 'start':
          startAttempts += 1;
          final outcome = startBehavior(startAttempts);
          if (outcome is PlatformException) {
            throw outcome;
          }
          return outcome;
        case 'stop':
        case 'pause':
        case 'toggleTorch':
        case 'updateScanWindow':
          return null;
        default:
          return null;
      }
    });
  });

  tearDown(() async {
    // Ensure singleton MethodChannelMobileScanner resets its _textureId between tests.
    await MobileScannerPlatform.instance.stop();

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_methodChannel, null);
    messenger.setMockMethodCallHandler(_eventMethodChannel, null);
  });

  test('isPlatformSupportedForTarget identifies supported and desktop targets',
      () {
    expect(
      QrScannerScreen.isPlatformSupportedForTarget(
        TargetPlatform.android,
        isWeb: false,
      ),
      isTrue,
    );
    expect(
      QrScannerScreen.isPlatformSupportedForTarget(
        TargetPlatform.iOS,
        isWeb: false,
      ),
      isTrue,
    );
    expect(
      QrScannerScreen.isPlatformSupportedForTarget(
        TargetPlatform.windows,
        isWeb: false,
      ),
      isFalse,
    );
    expect(
      QrScannerScreen.isPlatformSupportedForTarget(
        TargetPlatform.linux,
        isWeb: false,
      ),
      isFalse,
    );
    expect(
      QrScannerScreen.isPlatformSupportedForTarget(
        TargetPlatform.windows,
        isWeb: true,
      ),
      isTrue,
    );
  });

  testWidgets(
      'Shows Turkish unsupported message without calling native plugin on unsupported platform',
      (tester) async {
    await tester.pumpWidget(
      _wrapApp(
        const QrScannerScreen(isSupportedOverride: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('qr_scanner_unsupported_view')),
      findsOneWidget,
    );
    expect(find.textContaining('desteklenmiyor'), findsOneWidget);
    expect(recordedCalls, isEmpty);
  });

  testWidgets(
      'Shows actionable Turkish permission error and recovers on retry',
      variant: TargetPlatformVariant.only(TargetPlatform.android),
      (tester) async {
    permissionState = 2; // denied
    permissionGrantResult = false;

    await tester.pumpWidget(
      _wrapApp(
        const QrScannerScreen(isSupportedOverride: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('qr_scanner_error_view')), findsOneWidget);
    expect(find.text('Kamera izni gerekli'), findsOneWidget);
    expect(find.textContaining('permissionDenied'), findsOneWidget);
    expect(find.textContaining('An unexpected error'), findsNothing);

    // Grant permission and tap retry.
    permissionGrantResult = true;
    await tester.tap(find.byKey(const Key('qr_scanner_retry_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('qr_scanner_error_view')), findsNothing);
    expect(find.byKey(const Key('qr_scanner_torch_button')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      'Shows Turkish error view with details when camera fails to open',
      variant: TargetPlatformVariant.only(TargetPlatform.android),
      (tester) async {
    startBehavior = (_) => PlatformException(
          code: 'MOBILE_SCANNER_CAMERA_ERROR',
          message: 'CameraX binding failed',
        );

    await tester.pumpWidget(
      _wrapApp(
        const QrScannerScreen(isSupportedOverride: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('qr_scanner_error_view')), findsOneWidget);
    expect(find.text('Kamera başlatılamadı'), findsOneWidget);
    expect(find.textContaining('CameraX binding failed'), findsOneWidget);
    expect(find.byKey(const Key('qr_scanner_retry_button')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      'Automatically resets and recovers when native reports already started',
      variant: TargetPlatformVariant.only(TargetPlatform.android),
      (tester) async {
    startBehavior = (attempt) {
      if (attempt == 1) {
        return PlatformException(
          code: 'MOBILE_SCANNER_ALREADY_STARTED_ERROR',
          message: 'The scanner was already started.',
        );
      }
      return <String, Object?>{
        'textureId': 43,
        'size': <String, Object?>{'width': 640.0, 'height': 480.0},
        'currentTorchState': 0,
        'numberOfCameras': 2,
      };
    };

    await tester.pumpWidget(
      _wrapApp(
        const QrScannerScreen(isSupportedOverride: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(startAttempts, 2);
    expect(find.byKey(const Key('qr_scanner_error_view')), findsNothing);
    expect(find.byKey(const Key('qr_scanner_torch_button')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      'Ignores unrelated QR codes, stops controller before popping, and pops once on pomoflow://pair',
      variant: TargetPlatformVariant.only(TargetPlatform.android),
      (tester) async {
    final poppedResults = <String?>[];

    await tester.pumpWidget(
      _wrapApp(
        Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              key: const Key('open_scanner'),
              onPressed: () async {
                final result = await Navigator.of(context).push<String>(
                  MaterialPageRoute(
                    builder: (_) => const QrScannerScreen(
                      isSupportedOverride: true,
                    ),
                  ),
                );
                poppedResults.add(result);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('open_scanner')));
    await tester.pumpAndSettle();

    expect(find.byType(QrScannerScreen), findsOneWidget);

    // Emit an unrelated QR code — should NOT pop.
    await _emitBarcodeEvent('https://example.com/not-pomoflow');
    await tester.pump();
    expect(find.byType(QrScannerScreen), findsOneWidget);
    expect(poppedResults, isEmpty);

    // Emit a valid pomoflow://pair QR code twice rapidly — should stop and pop once.
    const validPayload = 'pomoflow://pair?v=1&k=ABCD1234';
    await _emitBarcodeEvent(validPayload);
    await _emitBarcodeEvent(validPayload);
    await tester.pumpAndSettle();

    expect(find.byType(QrScannerScreen), findsNothing);
    expect(poppedResults, [validPayload]);
    expect(recordedCalls, contains('stop'));
  });
}
