import 'dart:io';
import 'package:flutter/material.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import '../core/utils/duration_format.dart';
import '../data/settings/app_settings.dart';
import '../features/timer/domain/timer_state.dart';
import 'platform_timer_bridge.dart';

/// Windows desktop integration:
/// - Clean window defaults (960x680, min 420x600)
/// - Close-to-tray support (configurable in Settings)
/// - Live tray tooltip showing active Flowtime / Pomodoro / Break readout
/// - Tray context menu for quick control without opening the window
class WindowsTrayService
    with TrayListener, WindowListener
    implements PlatformTimerBridge {
  VoidCallback? _onStartFlowtime;
  VoidCallback? _onStopFocus;
  VoidCallback? _onSkipBreak;
  bool Function()? _shouldCloseToTray;

  bool _initialized = false;
  String _lastTooltip = '';
  TimerPhase? _lastMenuPhase;

  static const _kShowHide = 'show_hide';
  static const _kStartFlowtime = 'start_flowtime';
  static const _kStopFocus = 'stop_focus';
  static const _kSkipBreak = 'skip_break';
  static const _kQuit = 'quit';

  @override
  Future<void> initialize({
    required VoidCallback onStartFlowtime,
    required VoidCallback onStopFocus,
    required VoidCallback onSkipBreak,
    required bool Function() shouldCloseToTray,
  }) async {
    if (!Platform.isWindows || _initialized) return;
    _onStartFlowtime = onStartFlowtime;
    _onStopFocus = onStopFocus;
    _onSkipBreak = onSkipBreak;
    _shouldCloseToTray = shouldCloseToTray;

    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      size: Size(960, 680),
      minimumSize: Size(420, 600),
      center: true,
      title: 'Pomoflow',
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
    await windowManager.setPreventClose(true);
    windowManager.addListener(this);

    await trayManager.setIcon('windows/runner/resources/app_icon.ico');
    await trayManager.setToolTip('Pomoflow');
    await _rebuildMenu(TimerPhase.idle);
    trayManager.addListener(this);

    _initialized = true;
  }

  @override
  Future<void> onTimerStateChanged(TimerState state) async {
    if (!_initialized) return;

    final tooltip = switch (state.phase) {
      TimerPhase.idle => 'Pomoflow',
      TimerPhase.focusing => state.mode == FocusMode.flowtime
          ? 'Pomoflow · Flowtime ${formatChronometer(state.elapsedSeconds)}'
          : 'Pomoflow · Pomodoro ${formatChronometer(state.remainingSeconds)}',
      TimerPhase.breaking =>
        'Pomoflow · Mola ${formatChronometer(state.remainingSeconds)}',
    };

    if (tooltip != _lastTooltip) {
      _lastTooltip = tooltip;
      await trayManager.setToolTip(tooltip);
    }

    if (state.phase != _lastMenuPhase) {
      await _rebuildMenu(state.phase);
    }
  }

  Future<void> _rebuildMenu(TimerPhase phase) async {
    _lastMenuPhase = phase;
    final items = <MenuItem>[
      MenuItem(key: _kShowHide, label: 'Göster / Gizle'),
      MenuItem.separator(),
      if (phase == TimerPhase.idle)
        MenuItem(key: _kStartFlowtime, label: 'Flowtime başlat'),
      if (phase == TimerPhase.focusing)
        MenuItem(key: _kStopFocus, label: 'Bitir ve molaya geç'),
      if (phase == TimerPhase.breaking)
        MenuItem(key: _kSkipBreak, label: 'Molayı atla'),
      MenuItem.separator(),
      MenuItem(key: _kQuit, label: 'Çıkış'),
    ];
    await trayManager.setContextMenu(Menu(items: items));
  }

  Future<void> _toggleWindowVisibility() async {
    final visible = await windowManager.isVisible();
    if (visible) {
      await windowManager.hide();
    } else {
      await windowManager.show();
      await windowManager.focus();
    }
  }

  @override
  void onTrayIconMouseDown() {
    _toggleWindowVisibility();
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case _kShowHide:
        _toggleWindowVisibility();
      case _kStartFlowtime:
        _onStartFlowtime?.call();
      case _kStopFocus:
        _onStopFocus?.call();
      case _kSkipBreak:
        _onSkipBreak?.call();
      case _kQuit:
        windowManager.destroy();
    }
  }

  @override
  Future<void> onWindowClose() async {
    final closeToTray = _shouldCloseToTray?.call() ?? true;
    if (closeToTray) {
      await windowManager.hide();
    } else {
      await windowManager.destroy();
    }
  }

  @override
  Future<void> notifyPomodoroCompleted() async {
    if (!_initialized) return;
    await windowManager.show();
    await windowManager.focus();
  }

  @override
  Future<void> notifyBreakCompleted() async {
    if (!_initialized) return;
    await windowManager.show();
    await windowManager.focus();
  }

  @override
  Future<void> dispose() async {
    if (!_initialized) return;
    trayManager.removeListener(this);
    windowManager.removeListener(this);
    await trayManager.destroy();
    _initialized = false;
  }
}
