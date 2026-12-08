import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/pomoflow_tokens.dart';
import '../../../data/providers.dart';
import '../../../data/settings/app_settings.dart';
import '../../../l10n/app_localizations.dart';
import '../settings/presentation/settings_screen.dart';
import '../timer/domain/timer_controller.dart';
import '../timer/domain/timer_state.dart';
import '../timer/presentation/focus_screen.dart';
import '../weekly/presentation/weekly_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(syncControllerProvider.notifier).syncNow();
      unawaited(
        ref.read(platformTimerBridgeProvider).initialize(
              onStartFlowtime: () {
                final ctrl = ref.read(timerControllerProvider.notifier);
                ctrl.setMode(FocusMode.flowtime);
                ctrl.startFocus();
              },
              onStopFocus: () =>
                  unawaited(ref.read(timerControllerProvider.notifier).stopFocus()),
              onSkipBreak: () => unawaited(
                ref.read(timerControllerProvider.notifier).endOrSkipBreak(),
              ),
              shouldCloseToTray: () => ref.read(settingsProvider).closeToTray,
            ),
      );
    });
  }

  static const _pages = <Widget>[
    FocusScreen(),
    WeeklyScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    ref.listen<TimerState>(timerControllerProvider, (_, next) {
      unawaited(
        ref.read(platformTimerBridgeProvider).onTimerStateChanged(next),
      );
    });

    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 680;
    final isAmoledFocus = settings.amoledMode && _selectedIndex == 0;

    final labels = [l10n.navFocus, l10n.navWeekly, l10n.navSettings];
    const icons = [
      Icons.timer_outlined,
      Icons.bar_chart_outlined,
      Icons.tune_outlined,
    ];

    final Widget scaffold;
    if (isWide) {
      scaffold = Scaffold(
        backgroundColor: isAmoledFocus ? Colors.black : null,
        body: Column(
          children: [
            if (!isAmoledFocus)
              Container(
                decoration: BoxDecoration(
                  color: tokens.bg,
                  border: Border(
                    bottom: BorderSide(color: tokens.border, width: 1),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Text(
                          l10n.appTitle,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3,
                            color: tokens.text,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: tokens.surface2,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: tokens.border, width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(3, (i) {
                              final selected = _selectedIndex == i;
                              return InkWell(
                                key: Key('nav_tab_$i'),
                                onTap: () =>
                                    setState(() => _selectedIndex = i),
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? tokens.surface
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(6),
                                    border: selected
                                        ? Border.all(
                                            color: tokens.border,
                                            width: 1,
                                          )
                                        : Border.all(
                                            color: Colors.transparent,
                                            width: 1,
                                          ),
                                  ),
                                  child: Text(
                                    labels[i],
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color:
                                          selected ? tokens.text : tokens.muted,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(width: 72),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(
              child: SafeArea(
                top: false,
                bottom: !isAmoledFocus,
                left: !isAmoledFocus,
                right: !isAmoledFocus,
                child: IndexedStack(
                  index: _selectedIndex,
                  children: _pages,
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      scaffold = Scaffold(
        backgroundColor: isAmoledFocus ? Colors.black : null,
        body: SafeArea(
          top: !isAmoledFocus,
          bottom: !isAmoledFocus,
          left: !isAmoledFocus,
          right: !isAmoledFocus,
          child: IndexedStack(
            index: _selectedIndex,
            children: _pages,
          ),
        ),
        bottomNavigationBar: isAmoledFocus
            ? null
            : Container(
                decoration: BoxDecoration(
                  color: tokens.surface,
                  border:
                      Border(top: BorderSide(color: tokens.border, width: 1)),
                ),
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    height: 60,
                    child: Row(
                      children: List.generate(3, (i) {
                        final selected = _selectedIndex == i;
                        return Expanded(
                          child: InkWell(
                            key: Key('nav_tab_$i'),
                            onTap: () => setState(() => _selectedIndex = i),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  icons[i],
                                  size: 20,
                                  color: selected ? tokens.focus : tokens.muted,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  labels[i],
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color:
                                        selected ? tokens.text : tokens.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
      );
    }

    if (isAmoledFocus) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.black,
          systemNavigationBarColor: Colors.black,
        ),
        child: scaffold,
      );
    }
    return scaffold;
  }
}
