import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/utils/duration_format.dart';
import '../data/settings/app_settings.dart';
import '../features/timer/domain/timer_state.dart';
import 'platform_timer_bridge.dart';

@pragma('vm:entry-point')
void pomoflowForegroundCallback() {
  FlutterForegroundTask.setTaskHandler(_PomoflowTaskHandler());
}

class _PomoflowTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp) async {}

  @override
  void onNotificationButtonPressed(String id) {
    FlutterForegroundTask.sendDataToMain({'action': id});
  }
}

/// Android foreground service & notification integration:
/// - Silent ongoing foreground notification during active Flowtime / Pomodoro / Break
/// - Quick notification actions (`Bitir` / `Molayı atla`)
/// - Calm completion notification ONLY for Pomodoro end and Break end (Flowtime stays silent)
class AndroidTimerService implements PlatformTimerBridge {
  final _localNotifs = FlutterLocalNotificationsPlugin();

  VoidCallback? _onStopFocus;
  VoidCallback? _onSkipBreak;

  bool _initialized = false;
  bool _permissionRequested = false;
  String _lastNotificationBody = '';

  static const _kActionStop = 'stop_focus';
  static const _kActionSkipBreak = 'skip_break';
  static const _kAlertChannelId = 'pomoflow_timer_alerts';
  static const _kAlertChannelName = 'Pomoflow Zamanlayıcı';

  @override
  Future<void> initialize({
    required VoidCallback onStartFlowtime,
    required VoidCallback onStopFocus,
    required VoidCallback onSkipBreak,
    required bool Function() shouldCloseToTray,
  }) async {
    if (!Platform.isAndroid || _initialized) return;
    _onStopFocus = onStopFocus;
    _onSkipBreak = onSkipBreak;

    FlutterForegroundTask.initCommunicationPort();
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'pomoflow_timer_ongoing',
        channelName: 'Pomoflow Aktif Sayaç',
        channelDescription: 'Aktif odak ve mola sayacını sessizce gösterir.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        onlyAlertOnce: true,
        playSound: false,
        enableVibration: false,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: false,
      ),
    );

    FlutterForegroundTask.addTaskDataCallback(_onTaskData);

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _localNotifs.initialize(
      const InitializationSettings(android: androidInit),
    );

    _initialized = true;
  }

  void _onTaskData(Object data) {
    if (data is Map && data['action'] == _kActionStop) {
      _onStopFocus?.call();
    } else if (data is Map && data['action'] == _kActionSkipBreak) {
      _onSkipBreak?.call();
    }
  }

  Future<void> _ensureNotificationPermission() async {
    if (_permissionRequested) return;
    _permissionRequested = true;
    final perm = await FlutterForegroundTask.checkNotificationPermission();
    if (perm != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }
  }

  @override
  Future<void> onTimerStateChanged(TimerState state) async {
    if (!_initialized) return;

    if (state.isIdle) {
      _lastNotificationBody = '';
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.stopService();
      }
      return;
    }

    await _ensureNotificationPermission();

    final title = switch (state.phase) {
      TimerPhase.focusing => state.mode == FocusMode.flowtime
          ? 'Flowtime devam ediyor'
          : 'Pomodoro devam ediyor',
      TimerPhase.breaking =>
        state.isLongBreak ? 'Uzun mola' : 'Mola devam ediyor',
      TimerPhase.idle => 'Pomoflow',
    };

    final timeText = switch (state.phase) {
      TimerPhase.focusing => state.mode == FocusMode.flowtime
          ? formatChronometer(state.elapsedSeconds)
          : formatChronometer(state.remainingSeconds),
      TimerPhase.breaking => formatChronometer(state.remainingSeconds),
      TimerPhase.idle => '00:00',
    };

    final key = '$title|$timeText';
    if (key == _lastNotificationBody) return;
    _lastNotificationBody = key;

    final buttons = state.isFocusing
        ? [const NotificationButton(id: _kActionStop, text: 'Bitir')]
        : [const NotificationButton(id: _kActionSkipBreak, text: 'Molayı atla')];

    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.updateService(
        notificationTitle: title,
        notificationText: timeText,
        notificationButtons: buttons,
      );
    } else {
      await FlutterForegroundTask.startService(
        serviceId: 4021,
        notificationTitle: title,
        notificationText: timeText,
        notificationButtons: buttons,
        callback: pomoflowForegroundCallback,
      );
    }
  }

  @override
  Future<void> notifyPomodoroCompleted() async {
    if (!_initialized) return;
    await _showCalmAlert(
      id: 4022,
      title: 'Pomodoro tamamlandı',
      body: 'Mola başladı — bu seansta ne yaptığını not edebilirsin.',
    );
  }

  @override
  Future<void> notifyBreakCompleted() async {
    if (!_initialized) return;
    await _showCalmAlert(
      id: 4023,
      title: 'Mola bitti',
      body: 'Yeni bir odak seansına hazırsın.',
    );
  }

  Future<void> _showCalmAlert({
    required int id,
    required String title,
    required String body,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _kAlertChannelId,
        _kAlertChannelName,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );
    await _localNotifs.show(id, title, body, details);
  }

  @override
  Future<void> dispose() async {
    if (!_initialized) return;
    FlutterForegroundTask.removeTaskDataCallback(_onTaskData);
    _initialized = false;
  }
}
