import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/pomoflow_theme.dart';
import '../../../core/theme/pomoflow_tokens.dart';
import '../../../core/utils/duration_format.dart';
import '../../../data/db/app_database.dart';
import '../../../data/providers.dart';
import '../../../data/settings/app_settings.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/timer_controller.dart';
import '../domain/timer_state.dart';
import 'widgets/amoled_clock_stage.dart';
import 'widgets/flowtime_scale.dart';
import 'widgets/tag_manager_dialog.dart';
import 'widgets/tag_selector.dart';

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  final _noteController = TextEditingController();
  Timer? _noteDebounce;
  String? _activeNoteSessionId;
  bool _noteSavedIndicator = false;

  @override
  void dispose() {
    _noteDebounce?.cancel();
    _noteController.dispose();
    super.dispose();
  }

  void _syncNoteFieldForSession(TimerState state) {
    if (state.isBreaking && state.lastCompletedSessionId != _activeNoteSessionId) {
      _activeNoteSessionId = state.lastCompletedSessionId;
      _noteController.clear();
      _noteSavedIndicator = false;
    } else if (!state.isBreaking && _activeNoteSessionId != null) {
      _activeNoteSessionId = null;
      _noteController.clear();
      _noteSavedIndicator = false;
    }
  }

  void _onNoteChanged(String value) {
    _noteDebounce?.cancel();
    setState(() => _noteSavedIndicator = false);
    _noteDebounce = Timer(const Duration(milliseconds: 450), () async {
      await ref.read(timerControllerProvider.notifier).saveBreakNote(value);
      if (mounted) {
        setState(() => _noteSavedIndicator = value.trim().isNotEmpty);
      }
    });
  }

  Future<void> _flushNoteAndEndBreak() async {
    _noteDebounce?.cancel();
    if (_noteController.text.trim().isNotEmpty) {
      await ref
          .read(timerControllerProvider.notifier)
          .saveBreakNote(_noteController.text);
    }
    await ref.read(timerControllerProvider.notifier).endOrSkipBreak();
  }

  Future<void> _confirmVoidSession(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.voidSessionDialogTitle),
        content: Text(l10n.voidSessionDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.voidSessionKeepGoing),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: tokens.danger,
              foregroundColor: tokens.onColor(tokens.danger),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.voidSessionConfirm),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref
          .read(timerControllerProvider.notifier)
          .stopFocus(voided: true);
    }
  }

  Future<void> _showCustomPomodoroDialog(
    BuildContext context,
    AppSettings settings,
  ) async {
    final result = await showDialog<({int focusMinutes, int shortBreakMinutes})>(
      context: context,
      builder: (_) => _CustomPomodoroDialog(
        initialFocusMinutes: settings.effectivePomodoroFocusMinutes,
        initialShortBreakMinutes: settings.effectivePomodoroShortBreakMinutes,
      ),
    );
    if (result == null) return;
    await ref.read(settingsProvider.notifier).setCustomPomodoroDurations(
          focusMinutes: result.focusMinutes,
          shortBreakMinutes: result.shortBreakMinutes,
        );
    ref.read(timerControllerProvider.notifier).refreshIdleDuration();
  }

  Widget _buildAmoledView(
    BuildContext context, {
    required TimerState timer,
    required AppSettings settings,
    required AppLocalizations l10n,
    required int displaySeconds,
    required String phaseLabel,
    required Tag? activeTag,
  }) {
    final amoledPrimaryButtonStyle = OutlinedButton.styleFrom(
      backgroundColor: AmoledClockStage.subtleSurfaceColor,
      foregroundColor: AmoledClockStage.primaryClockColor,
      side: const BorderSide(
        color: AmoledClockStage.subtleBorderColor,
        width: 1,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
    final amoledSubtleButtonStyle = OutlinedButton.styleFrom(
      backgroundColor: Colors.black,
      foregroundColor: AmoledClockStage.mutedTextColor,
      side: const BorderSide(
        color: AmoledClockStage.subtleBorderColor,
        width: 1,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );

    Widget? subInfo;
    if (timer.isIdle && timer.lastSessionTooShort) {
      subInfo = Text(
        l10n.sessionTooShortNotice,
        style: const TextStyle(
          fontSize: 12,
          color: AmoledClockStage.mutedTextColor,
        ),
      );
    } else if (!timer.isBreaking && timer.mode == FocusMode.pomodoro) {
      final inBlock = timer.pomodoroCompletedCycles % 4;
      subInfo = Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(4, (i) {
          final filled = i < inBlock;
          return Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled
                  ? AmoledClockStage.focusAccentColor
                  : Colors.transparent,
              border: Border.all(
                color: filled
                    ? AmoledClockStage.focusAccentColor
                    : AmoledClockStage.subtleBorderColor,
                width: 1.2,
              ),
            ),
          );
        }),
      );
    }

    Widget controls;
    if (timer.isIdle) {
      controls = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _AmoledModeChip(
                label: l10n.modeFlowtime,
                selected: timer.mode == FocusMode.flowtime,
                onTap: () {
                  ref
                      .read(timerControllerProvider.notifier)
                      .setMode(FocusMode.flowtime);
                  ref
                      .read(settingsProvider.notifier)
                      .setDefaultMode(FocusMode.flowtime);
                },
              ),
              const SizedBox(width: 8),
              _AmoledModeChip(
                label: l10n.modePomodoro,
                selected: timer.mode == FocusMode.pomodoro,
                onTap: () {
                  ref
                      .read(timerControllerProvider.notifier)
                      .setMode(FocusMode.pomodoro);
                  ref
                      .read(settingsProvider.notifier)
                      .setDefaultMode(FocusMode.pomodoro);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 170,
            child: OutlinedButton(
              key: const Key('start_focus_button'),
              style: amoledPrimaryButtonStyle,
              onPressed: () =>
                  ref.read(timerControllerProvider.notifier).startFocus(),
              child: Text(l10n.actionStart),
            ),
          ),
        ],
      );
    } else if (timer.isFocusing) {
      controls = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 170,
            child: OutlinedButton(
              key: const Key('stop_focus_button'),
              style: amoledPrimaryButtonStyle,
              onPressed: () =>
                  ref.read(timerControllerProvider.notifier).stopFocus(),
              child: Text(l10n.actionStop),
            ),
          ),
          if (timer.mode == FocusMode.pomodoro) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton(
                  style: amoledSubtleButtonStyle,
                  onPressed: () => ref
                      .read(timerControllerProvider.notifier)
                      .recordInternalInterruption(),
                  child: Text(
                    timer.interruptionsInternal > 0
                        ? '+ ${l10n.interruptionInternal} (${timer.interruptionsInternal})'
                        : '+ ${l10n.interruptionInternal}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontFeatures: PomoflowTheme.tabularFeatures,
                    ),
                  ),
                ),
                OutlinedButton(
                  style: amoledSubtleButtonStyle,
                  onPressed: () => ref
                      .read(timerControllerProvider.notifier)
                      .recordExternalInterruption(),
                  child: Text(
                    timer.interruptionsExternal > 0
                        ? '+ ${l10n.interruptionExternal} (${timer.interruptionsExternal})'
                        : '+ ${l10n.interruptionExternal}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontFeatures: PomoflowTheme.tabularFeatures,
                    ),
                  ),
                ),
              ],
            ),
            if (timer.interruptionsExternal > 0) ...[
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => _confirmVoidSession(context),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF9E5650),
                ),
                child: Text(
                  l10n.voidSessionAction,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ],
        ],
      );
    } else {
      controls = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton(
                style: amoledSubtleButtonStyle,
                onPressed: () => ref
                    .read(timerControllerProvider.notifier)
                    .adjustBreakMinutes(-2),
                child: Text(l10n.breakAdjustMinus),
              ),
              OutlinedButton(
                style: amoledSubtleButtonStyle,
                onPressed: () => ref
                    .read(timerControllerProvider.notifier)
                    .adjustBreakMinutes(2),
                child: Text(l10n.breakAdjustPlus),
              ),
              OutlinedButton(
                key: const Key('skip_break_button'),
                style: amoledPrimaryButtonStyle.copyWith(
                  foregroundColor: const WidgetStatePropertyAll(
                    AmoledClockStage.breakClockColor,
                  ),
                ),
                onPressed: _flushNoteAndEndBreak,
                child: Text(l10n.actionSkipBreak),
              ),
            ],
          ),
        ],
      );
    }

    return AmoledClockStage(
      timeText: formatChronometer(displaySeconds),
      phaseLabel: phaseLabel,
      isBreaking: timer.isBreaking,
      isIdle: timer.isIdle,
      tagName: !timer.isIdle ? activeTag?.name : null,
      onPhaseLabelTap: (timer.isIdle && timer.mode == FocusMode.pomodoro)
          ? () => _showCustomPomodoroDialog(context, settings)
          : null,
      phaseLabelButtonKey: const Key('focus_pomodoro_duration_button'),
      subInfoWidget: subInfo,
      controlsWidget: controls,
      exitLabel: l10n.amoledExitAction,
      onExitAmoled: () =>
          ref.read(settingsProvider.notifier).setAmoledMode(false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final timer = ref.watch(timerControllerProvider);
    final settings = ref.watch(settingsProvider);
    final tagsAsync = ref.watch(activeTagsProvider);
    final tags = tagsAsync.valueOrNull ?? const <Tag>[];

    _syncNoteFieldForSession(timer);

    final activeTag = tags.where((t) => t.id == timer.tagId).firstOrNull;
    final accent = timer.isBreaking ? tokens.breakAccent : tokens.focus;

    final displaySeconds = switch (timer.phase) {
      TimerPhase.idle => timer.mode == FocusMode.flowtime
          ? 0
          : timer.plannedDurationSeconds,
      TimerPhase.focusing => timer.mode == FocusMode.flowtime
          ? timer.elapsedSeconds
          : timer.remainingSeconds,
      TimerPhase.breaking => timer.remainingSeconds,
    };

    final phaseLabel = switch (timer.phase) {
      TimerPhase.idle => timer.mode == FocusMode.flowtime
          ? l10n.modeFlowtime
          : '${l10n.modePomodoro} · ${settings.effectivePomodoroLabel}',
      TimerPhase.focusing => l10n.phaseFocus,
      TimerPhase.breaking =>
        timer.isLongBreak ? l10n.phaseLongBreak : l10n.phaseBreak,
    };

    if (settings.amoledMode) {
      return _buildAmoledView(
        context,
        timer: timer,
        settings: settings,
        l10n: l10n,
        displaySeconds: displaySeconds,
        phaseLabel: phaseLabel,
        activeTag: activeTag,
      );
    }

    final isEditablePomodoroPill =
        timer.isIdle && timer.mode == FocusMode.pomodoro;
    final phaseIndicatorRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: timer.isIdle ? tokens.muted : accent,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          phaseLabel.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w600,
            color: timer.isIdle ? tokens.muted : accent,
          ),
        ),
        if (isEditablePomodoroPill) ...[
          const SizedBox(width: 6),
          Icon(
            Icons.edit_outlined,
            size: 13,
            color: tokens.muted,
          ),
        ],
        if (!timer.isIdle && activeTag != null) ...[
          const SizedBox(width: 8),
          Text(
            '· ${activeTag.name}',
            style: TextStyle(
              fontSize: 12,
              color: tokens.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );

    return Stack(
      children: [
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 56, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Mode switcher (only when idle)
                  if (timer.isIdle) ...[
                    _ModeSegmentedControl(
                      mode: timer.mode,
                      onChanged: (mode) {
                        ref
                            .read(timerControllerProvider.notifier)
                            .setMode(mode);
                        ref
                            .read(settingsProvider.notifier)
                            .setDefaultMode(mode);
                      },
                    ),
                    const SizedBox(height: 28),
                  ],

                  // Phase indicator pill (calm, flat, 1px hairline; tappable in idle Pomodoro)
                  if (isEditablePomodoroPill)
                    InkWell(
                      key: const Key('focus_pomodoro_duration_button'),
                      onTap: () => _showCustomPomodoroDialog(context, settings),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: tokens.border, width: 1),
                        ),
                        child: phaseIndicatorRow,
                      ),
                    )
                  else
                    phaseIndicatorRow,

              const SizedBox(height: 20),

              // Main Chronometer readout (tabular-nums)
              Text(
                formatChronometer(displaySeconds),
                key: const Key('chronometer_display'),
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: MediaQuery.sizeOf(context).width < 480 ? 64 : 84,
                      color: timer.isBreaking ? tokens.breakAccent : tokens.text,
                      fontFeatures: PomoflowTheme.tabularFeatures,
                    ),
              ),

              const SizedBox(height: 20),

              // Mode-specific quiet indicator
              if (!timer.isBreaking && timer.mode == FocusMode.flowtime)
                FlowtimeScale(
                  elapsedSeconds: timer.elapsedSeconds,
                  isActive: timer.isFocusing,
                )
              else if (!timer.isBreaking && timer.mode == FocusMode.pomodoro)
                _PomodoroCycleIndicator(
                  completedCycles: timer.pomodoroCompletedCycles,
                ),

              // Too short notice
              if (timer.isIdle && timer.lastSessionTooShort) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.sessionTooShortNotice,
                  style: TextStyle(fontSize: 12, color: tokens.muted),
                ),
              ],

              const SizedBox(height: 32),

              // Tag selector (idle only)
              if (timer.isIdle) ...[
                TagSelector(
                  tags: tags,
                  selectedTagId: timer.tagId,
                  onSelected: (id) {
                    ref.read(timerControllerProvider.notifier).setTagId(id);
                    ref.read(settingsProvider.notifier).setSelectedTagId(id);
                  },
                  onManageTags: () => showTagManagerDialog(context),
                ),
                const SizedBox(height: 36),
              ],

              // Primary Controls
              if (timer.isIdle)
                SizedBox(
                  width: 180,
                  child: FilledButton(
                    key: const Key('start_focus_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.focus,
                      foregroundColor: tokens.onColor(tokens.focus),
                    ),
                    onPressed: () =>
                        ref.read(timerControllerProvider.notifier).startFocus(),
                    child: Text(l10n.actionStart),
                  ),
                )
              else if (timer.isFocusing) ...[
                SizedBox(
                  width: 180,
                  child: FilledButton(
                    key: const Key('stop_focus_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.text,
                      foregroundColor: tokens.bg,
                    ),
                    onPressed: () =>
                        ref.read(timerControllerProvider.notifier).stopFocus(),
                    child: Text(l10n.actionStop),
                  ),
                ),
                if (timer.mode == FocusMode.pomodoro) ...[
                  const SizedBox(height: 24),
                  _PomodoroInterruptionBar(
                    internalCount: timer.interruptionsInternal,
                    externalCount: timer.interruptionsExternal,
                    onInternal: () => ref
                        .read(timerControllerProvider.notifier)
                        .recordInternalInterruption(),
                    onExternal: () => ref
                        .read(timerControllerProvider.notifier)
                        .recordExternalInterruption(),
                    onVoid: () => _confirmVoidSession(context),
                  ),
                ],
              ] else if (timer.isBreaking) ...[
                // Break adjustment controls (-2 dk / +2 dk / Skip)
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: () => ref
                          .read(timerControllerProvider.notifier)
                          .adjustBreakMinutes(-2),
                      child: Text(l10n.breakAdjustMinus),
                    ),
                    OutlinedButton(
                      onPressed: () => ref
                          .read(timerControllerProvider.notifier)
                          .adjustBreakMinutes(2),
                      child: Text(l10n.breakAdjustPlus),
                    ),
                    FilledButton(
                      key: const Key('skip_break_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.breakAccent,
                        foregroundColor: tokens.onColor(tokens.breakAccent),
                      ),
                      onPressed: _flushNoteAndEndBreak,
                      child: Text(l10n.actionSkipBreak),
                    ),
                  ],
                ),

                const SizedBox(height: 36),

                // Frictionless "Bu X dakikada ne yaptın?" reflection box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tokens.border, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.breakReflectionPrompt(
                                secondsToDisplayMinutes(
                                  timer.lastCompletedFocusSeconds,
                                ),
                              ),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          if (_noteSavedIndicator)
                            Text(
                              l10n.breakReflectionSaved,
                              style: TextStyle(
                                fontSize: 11,
                                color: tokens.breakAccent,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('break_note_field'),
                        controller: _noteController,
                        onChanged: _onNoteChanged,
                        maxLines: 3,
                        minLines: 2,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) async {
                          _noteDebounce?.cancel();
                          await ref
                              .read(timerControllerProvider.notifier)
                              .saveBreakNote(_noteController.text);
                          if (mounted) {
                            setState(() => _noteSavedIndicator =
                                _noteController.text.trim().isNotEmpty);
                          }
                        },
                        decoration: InputDecoration(
                          hintText: l10n.breakReflectionHint,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
        ),
        Positioned(
          top: 12,
          right: 16,
          child: Tooltip(
            message: l10n.amoledToggleTooltip,
            child: InkWell(
              key: const Key('focus_amoled_toggle'),
              onTap: () =>
                  ref.read(settingsProvider.notifier).setAmoledMode(true),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: tokens.border, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.nightlight_outlined,
                      size: 15,
                      color: tokens.muted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'AMOLED',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.4,
                        color: tokens.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ModeSegmentedControl extends StatelessWidget {
  const _ModeSegmentedControl({
    required this.mode,
    required this.onChanged,
  });

  final FocusMode mode;
  final ValueChanged<FocusMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.surface2,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: tokens.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegmentButton(
            label: l10n.modeFlowtime,
            selected: mode == FocusMode.flowtime,
            onTap: () => onChanged(FocusMode.flowtime),
          ),
          _SegmentButton(
            label: l10n.modePomodoro,
            selected: mode == FocusMode.pomodoro,
            onTap: () => onChanged(FocusMode.pomodoro),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? tokens.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          border: selected
              ? Border.all(color: tokens.border, width: 1)
              : Border.all(color: Colors.transparent, width: 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? tokens.text : tokens.muted,
          ),
        ),
      ),
    );
  }
}

class _PomodoroCycleIndicator extends StatelessWidget {
  const _PomodoroCycleIndicator({required this.completedCycles});

  final int completedCycles;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final inBlock = completedCycles % 4;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(4, (i) {
            final filled = i < inBlock;
            return Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? tokens.focus : Colors.transparent,
                border: Border.all(
                  color: filled ? tokens.focus : tokens.border,
                  width: 1.5,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.pomodoroCycleLabel(inBlock + 1, 4),
          style: TextStyle(
            fontSize: 11,
            color: tokens.muted,
            fontFeatures: PomoflowTheme.tabularFeatures,
          ),
        ),
      ],
    );
  }
}

class _PomodoroInterruptionBar extends StatelessWidget {
  const _PomodoroInterruptionBar({
    required this.internalCount,
    required this.externalCount,
    required this.onInternal,
    required this.onExternal,
    required this.onVoid,
  });

  final int internalCount;
  final int externalCount;
  final VoidCallback onInternal;
  final VoidCallback onExternal;
  final VoidCallback onVoid;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return Column(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            OutlinedButton(
              onPressed: onInternal,
              child: Text(
                internalCount > 0
                    ? '+ ${l10n.interruptionInternal} ($internalCount)'
                    : '+ ${l10n.interruptionInternal}',
                style: const TextStyle(
                  fontSize: 12,
                  fontFeatures: PomoflowTheme.tabularFeatures,
                ),
              ),
            ),
            OutlinedButton(
              onPressed: onExternal,
              child: Text(
                externalCount > 0
                    ? '+ ${l10n.interruptionExternal} ($externalCount)'
                    : '+ ${l10n.interruptionExternal}',
                style: const TextStyle(
                  fontSize: 12,
                  fontFeatures: PomoflowTheme.tabularFeatures,
                ),
              ),
            ),
          ],
        ),
        if (externalCount > 0) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: onVoid,
            style: TextButton.styleFrom(foregroundColor: tokens.danger),
            child: Text(
              l10n.voidSessionAction,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ],
    );
  }
}

class _AmoledModeChip extends StatelessWidget {
  const _AmoledModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? AmoledClockStage.subtleSurfaceColor
                : Colors.black,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: selected
                  ? AmoledClockStage.mutedTextColor
                  : AmoledClockStage.subtleBorderColor,
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected
                  ? AmoledClockStage.primaryClockColor
                  : AmoledClockStage.mutedTextColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomPomodoroDialog extends StatefulWidget {
  const _CustomPomodoroDialog({
    required this.initialFocusMinutes,
    required this.initialShortBreakMinutes,
  });

  final int initialFocusMinutes;
  final int initialShortBreakMinutes;

  @override
  State<_CustomPomodoroDialog> createState() => _CustomPomodoroDialogState();
}

class _CustomPomodoroDialogState extends State<_CustomPomodoroDialog> {
  static const int _minFocus = 5;
  static const int _maxFocus = 120;
  static const int _minBreak = 1;
  static const int _maxBreak = 45;

  late final TextEditingController _focusController;
  late final TextEditingController _breakController;

  @override
  void initState() {
    super.initState();
    _focusController = TextEditingController(
      text: widget.initialFocusMinutes.clamp(_minFocus, _maxFocus).toString(),
    );
    _breakController = TextEditingController(
      text: widget.initialShortBreakMinutes
          .clamp(_minBreak, _maxBreak)
          .toString(),
    );
  }

  @override
  void dispose() {
    _focusController.dispose();
    _breakController.dispose();
    super.dispose();
  }

  int _parseClamped(String text, int fallback, int min, int max) {
    final parsed = int.tryParse(text.trim());
    if (parsed == null) return fallback.clamp(min, max);
    return parsed.clamp(min, max);
  }

  void _step(
    TextEditingController controller,
    int delta,
    int fallback,
    int min,
    int max,
  ) {
    final current = _parseClamped(controller.text, fallback, min, max);
    final next = (current + delta).clamp(min, max);
    controller.text = next.toString();
  }

  void _submit() {
    final focus = _parseClamped(
      _focusController.text,
      widget.initialFocusMinutes,
      _minFocus,
      _maxFocus,
    );
    final shortBreak = _parseClamped(
      _breakController.text,
      widget.initialShortBreakMinutes,
      _minBreak,
      _maxBreak,
    );
    Navigator.of(context).pop((
      focusMinutes: focus,
      shortBreakMinutes: shortBreak,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return AlertDialog(
      title: Text(l10n.pomodoroCustomDialogTitle),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${l10n.settingsPomodoroFocusMinutesLabel} ($_minFocus–$_maxFocus)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: tokens.muted,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                OutlinedButton(
                  onPressed: () => _step(
                    _focusController,
                    -5,
                    widget.initialFocusMinutes,
                    _minFocus,
                    _maxFocus,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(40, 44),
                    padding: EdgeInsets.zero,
                  ),
                  child: const Icon(Icons.remove, size: 16),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: const Key('custom_pomodoro_focus_input'),
                    controller: _focusController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(
                      fontFeatures: PomoflowTheme.tabularFeatures,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => _step(
                    _focusController,
                    5,
                    widget.initialFocusMinutes,
                    _minFocus,
                    _maxFocus,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(40, 44),
                    padding: EdgeInsets.zero,
                  ),
                  child: const Icon(Icons.add, size: 16),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '${l10n.settingsPomodoroShortBreakMinutesLabel} ($_minBreak–$_maxBreak)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: tokens.muted,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                OutlinedButton(
                  onPressed: () => _step(
                    _breakController,
                    -1,
                    widget.initialShortBreakMinutes,
                    _minBreak,
                    _maxBreak,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(40, 44),
                    padding: EdgeInsets.zero,
                  ),
                  child: const Icon(Icons.remove, size: 16),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: const Key('custom_pomodoro_break_input'),
                    controller: _breakController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(
                      fontFeatures: PomoflowTheme.tabularFeatures,
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => _step(
                    _breakController,
                    1,
                    widget.initialShortBreakMinutes,
                    _minBreak,
                    _maxBreak,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(40, 44),
                    padding: EdgeInsets.zero,
                  ),
                  child: const Icon(Icons.add, size: 16),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const Key('custom_pomodoro_save_button'),
          onPressed: _submit,
          child: Text(l10n.actionSave),
        ),
      ],
    );
  }
}
