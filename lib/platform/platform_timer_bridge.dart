import 'package:flutter/foundation.dart';
import '../features/timer/domain/timer_state.dart';

/// Platform abstraction for Windows system tray and Android foreground service /
/// notifications. Tests and unsupported platforms use [NoopPlatformTimerBridge].
abstract class PlatformTimerBridge {
  Future<void> initialize({
    required VoidCallback onStartFlowtime,
    required VoidCallback onStopFocus,
    required VoidCallback onSkipBreak,
    required bool Function() shouldCloseToTray,
  });

  Future<void> onTimerStateChanged(TimerState state);

  /// Fires a calm completion notification when a Pomodoro focus block finishes.
  /// Never called during Flowtime.
  Future<void> notifyPomodoroCompleted();

  /// Fires a calm completion notification when a break finishes.
  Future<void> notifyBreakCompleted();

  Future<void> dispose();
}

class NoopPlatformTimerBridge implements PlatformTimerBridge {
  const NoopPlatformTimerBridge();

  @override
  Future<void> initialize({
    required VoidCallback onStartFlowtime,
    required VoidCallback onStopFocus,
    required VoidCallback onSkipBreak,
    required bool Function() shouldCloseToTray,
  }) async {}

  @override
  Future<void> onTimerStateChanged(TimerState state) async {}

  @override
  Future<void> notifyPomodoroCompleted() async {}

  @override
  Future<void> notifyBreakCompleted() async {}

  @override
  Future<void> dispose() async {}
}
