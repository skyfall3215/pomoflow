import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/pomoflow_theme.dart';

/// Pure-black (#000000) AMOLED focus stage with periodic burn-in protection.
///
/// Every [shiftInterval], the clock cluster smoothly drifts to a new safe
/// screen alignment and gently scales within [0.86, 1.12] so static pixels
/// never dwell in one place while remaining crisp and readable at all sizes.
class AmoledClockStage extends StatefulWidget {
  const AmoledClockStage({
    super.key,
    required this.timeText,
    required this.phaseLabel,
    required this.isBreaking,
    required this.onExitAmoled,
    required this.exitLabel,
    this.isIdle = true,
    this.tagName,
    this.onPhaseLabelTap,
    this.phaseLabelButtonKey,
    this.subInfoWidget,
    this.controlsWidget,
    this.shiftInterval = const Duration(minutes: 1),
    this.transitionDuration = const Duration(milliseconds: 1400),
  });

  /// Safe, well-distributed screen alignments that keep the clock cluster
  /// comfortably inside viewport bounds across phones, tablets, and desktops.
  static const List<Alignment> burnInAlignments = <Alignment>[
    Alignment(0.0, 0.0),
    Alignment(-0.38, -0.28),
    Alignment(0.36, -0.22),
    Alignment(-0.32, 0.24),
    Alignment(0.34, 0.20),
    Alignment(0.0, -0.30),
    Alignment(-0.22, 0.05),
    Alignment(0.24, -0.05),
  ];

  /// Gentle, always-readable scale factors strictly within [0.86, 1.12].
  static const List<double> burnInScales = <double>[
    1.0,
    0.90,
    1.08,
    0.88,
    1.12,
    0.94,
    1.04,
    0.86,
  ];

  /// Soft off-white primary clock color (~84% luminance) to reduce OLED wear.
  static const Color primaryClockColor = Color(0xFFD6D6D6);

  /// Dimmed sage tint for break countdowns on pure black.
  static const Color breakClockColor = Color(0xFF7FA68F);

  /// Dimmed warm terracotta dot when focusing.
  static const Color focusAccentColor = Color(0xFFA8644B);

  /// Low-contrast muted label color for secondary elements.
  static const Color mutedTextColor = Color(0xFF787878);

  /// Low-contrast border color for OLED-safe buttons.
  static const Color subtleBorderColor = Color(0xFF2A2A2A);

  /// Low-contrast fill color for OLED-safe buttons.
  static const Color subtleSurfaceColor = Color(0xFF101010);

  final String timeText;
  final String phaseLabel;
  final bool isBreaking;
  final bool isIdle;
  final String? tagName;
  final VoidCallback? onPhaseLabelTap;
  final Key? phaseLabelButtonKey;
  final Widget? subInfoWidget;
  final Widget? controlsWidget;
  final VoidCallback onExitAmoled;
  final String exitLabel;
  final Duration shiftInterval;
  final Duration transitionDuration;

  @override
  State<AmoledClockStage> createState() => _AmoledClockStageState();
}

class _AmoledClockStageState extends State<AmoledClockStage> {
  Timer? _shiftTimer;
  int _stepIndex = 0;

  Alignment get _currentAlignment =>
      AmoledClockStage.burnInAlignments[_stepIndex %
          AmoledClockStage.burnInAlignments.length];

  double get _currentScale =>
      AmoledClockStage.burnInScales[_stepIndex %
          AmoledClockStage.burnInScales.length];

  @override
  void initState() {
    super.initState();
    _startShiftTimer();
  }

  @override
  void didUpdateWidget(covariant AmoledClockStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shiftInterval != widget.shiftInterval) {
      _startShiftTimer();
    }
  }

  @override
  void dispose() {
    _shiftTimer?.cancel();
    super.dispose();
  }

  void _startShiftTimer() {
    _shiftTimer?.cancel();
    if (widget.shiftInterval <= Duration.zero) return;
    _shiftTimer = Timer.periodic(widget.shiftInterval, (_) {
      if (!mounted) return;
      setState(() {
        _stepIndex = (_stepIndex + 1) % AmoledClockStage.burnInAlignments.length;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final baseClockSize = screenWidth < 480 ? 64.0 : 82.0;
    final clockColor = widget.isBreaking
        ? AmoledClockStage.breakClockColor
        : AmoledClockStage.primaryClockColor;
    final dotColor = widget.isIdle
        ? AmoledClockStage.mutedTextColor
        : (widget.isBreaking
            ? AmoledClockStage.breakClockColor
            : AmoledClockStage.focusAccentColor);

    return ColoredBox(
      key: const Key('amoled_clock_stage'),
      color: Colors.black,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Reserve headroom for the max 1.12x burn-in scale factor so the
              // drifting cluster never clips or overflows on any viewport.
              final safeMaxWidth =
                  (constraints.maxWidth / 1.15).clamp(160.0, 520.0);
              final safeMaxHeight =
                  (constraints.maxHeight / 1.15).clamp(120.0, 560.0);

              return AnimatedAlign(
                key: const Key('amoled_clock_align'),
                alignment: _currentAlignment,
                duration: widget.transitionDuration,
                curve: Curves.easeInOutCubic,
                child: AnimatedScale(
                  key: const Key('amoled_clock_scale'),
                  scale: _currentScale,
                  duration: widget.transitionDuration,
                  curve: Curves.easeInOutCubic,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: safeMaxWidth,
                      maxHeight: safeMaxHeight,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _buildPhaseHeader(dotColor),
                          const SizedBox(height: 14),
                          Text(
                            widget.timeText,
                            key: const Key('chronometer_display'),
                            style: TextStyle(
                              fontSize: baseClockSize,
                              fontWeight: FontWeight.w400,
                              letterSpacing: -2.0,
                              height: 1.05,
                              color: clockColor,
                              fontFeatures: PomoflowTheme.tabularFeatures,
                            ),
                          ),
                          if (widget.subInfoWidget != null) ...[
                            const SizedBox(height: 14),
                            widget.subInfoWidget!,
                          ],
                          if (widget.controlsWidget != null) ...[
                            const SizedBox(height: 24),
                            widget.controlsWidget!,
                          ],
                          const SizedBox(height: 20),
                          _AmoledExitPill(
                            label: widget.exitLabel,
                            onTap: widget.onExitAmoled,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPhaseHeader(Color dotColor) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          widget.phaseLabel.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w600,
            color: dotColor,
          ),
        ),
        if (widget.onPhaseLabelTap != null) ...[
          const SizedBox(width: 6),
          const Icon(
            Icons.edit_outlined,
            size: 13,
            color: AmoledClockStage.mutedTextColor,
          ),
        ],
        if (widget.tagName != null) ...[
          const SizedBox(width: 8),
          Text(
            '· ${widget.tagName}',
            style: const TextStyle(
              fontSize: 12,
              color: AmoledClockStage.mutedTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );

    if (widget.onPhaseLabelTap == null) {
      return content;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: widget.phaseLabelButtonKey,
        onTap: widget.onPhaseLabelTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AmoledClockStage.subtleSurfaceColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AmoledClockStage.subtleBorderColor,
              width: 1,
            ),
          ),
          child: content,
        ),
      ),
    );
  }
}

class _AmoledExitPill extends StatelessWidget {
  const _AmoledExitPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('amoled_exit_button'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AmoledClockStage.subtleBorderColor,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.nightlight_outlined,
                size: 14,
                color: AmoledClockStage.mutedTextColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AmoledClockStage.mutedTextColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
