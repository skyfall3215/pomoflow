import 'package:flutter/material.dart';
import '../../../../core/theme/pomoflow_theme.dart';
import '../../../../core/theme/pomoflow_tokens.dart';
import '../../../../l10n/app_localizations.dart';

/// Quiet Swiss-chronometer linear scale showing Flowtime's 25 / 50 / 90 min
/// silent thresholds to prevent time blindness without breaking flow.
class FlowtimeScale extends StatelessWidget {
  const FlowtimeScale({
    super.key,
    required this.elapsedSeconds,
    required this.isActive,
  });

  final int elapsedSeconds;
  final bool isActive;

  static const _maxMinutes = 90;
  static const _thresholds = [25, 50, 90];

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final progress = (elapsedSeconds / (_maxMinutes * 60)).clamp(0.0, 1.0);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 18,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    // 1px baseline track
                    Container(
                      height: 2,
                      width: width,
                      color: tokens.border,
                    ),
                    // Calm progress bar
                    if (isActive && progress > 0)
                      Container(
                        height: 2,
                        width: width * progress,
                        color: tokens.focus,
                      ),
                    // Threshold ticks at 25 / 50 / 90 min
                    for (final minute in _thresholds)
                      Positioned(
                        left: (width * (minute / _maxMinutes)) - 1,
                        child: Container(
                          width: 2,
                          height: elapsedSeconds >= minute * 60 ? 12 : 8,
                          color: elapsedSeconds >= minute * 60
                              ? tokens.focus
                              : tokens.muted.withValues(alpha: 0.45),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return SizedBox(
                height: 18,
                width: width,
                child: Stack(
                  children: [
                    for (final minute in _thresholds)
                      Positioned(
                        left: ((width * (minute / _maxMinutes)) - 18)
                            .clamp(0.0, width - 38),
                        child: Text(
                          l10n.flowtimeThresholdMinutes(minute),
                          style: TextStyle(
                            fontSize: 11,
                            fontFeatures: PomoflowTheme.tabularFeatures,
                            color: elapsedSeconds >= minute * 60
                                ? tokens.focus
                                : tokens.muted,
                            fontWeight: elapsedSeconds >= minute * 60
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
