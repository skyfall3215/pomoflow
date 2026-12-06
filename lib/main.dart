import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/providers.dart';
import 'platform/android_timer_service.dart';
import 'platform/platform_timer_bridge.dart';
import 'platform/windows_tray_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr');
  final prefs = await SharedPreferences.getInstance();

  final PlatformTimerBridge bridge = Platform.isWindows
      ? WindowsTrayService()
      : Platform.isAndroid
          ? AndroidTimerService()
          : const NoopPlatformTimerBridge();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        platformTimerBridgeProvider.overrideWithValue(bridge),
      ],
      child: const PomoflowApp(),
    ),
  );
}
