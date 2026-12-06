import 'package:flutter/material.dart';
import '../../../../core/theme/pomoflow_theme.dart';
import '../../../../core/theme/pomoflow_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/weekly_summary.dart';

/// Flat Swiss-style Mon–Sun bar chart: 1px baseline, no gradients, no shadows.
/// Tapping a column toggles filtering for that weekday.
class SwissBarChart extends StatelessWidget {
  const SwissBarChart({
    super.key,
    required this.buckets,
    required this.selectedWeekdayIndex,
    required this.onSelectDay,
  });

  final List<DailyDurationBucket> buckets;
  final int? selectedWeekdayIndex;
  final ValueChanged<int?> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final dayLabels = [
      l10n.weekdayMonShort,
      l10n.weekdayTueShort,
      l10n.weekdayWedShort,
      l10n.weekdayThuShort,
      l10n.weekdayFriShort,
      l10n.weekdaySatShort,
      l10n.weekdaySunShort,
    ];

    final maxSeconds = buckets.fold<int>(
      0,
      (m, b) => b.totalSeconds > m ? b.totalSeconds : m,
    );
    final effectiveMax = maxSeconds < 1800 ? 1800 : maxSeconds; // min 30m scale

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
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
              Text(
                l10n.weeklyChartTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              if (selectedWeekdayIndex != null)
                InkWell(
                  onTap: () => onSelectDay(null),
                  child: Text(
                    l10n.weeklyFilterClear,
                    style: TextStyle(
                      fontSize: 12,
                      color: tokens.focus,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                final bucket = buckets[i];
                final ratio = (bucket.totalSeconds / effectiveMax).clamp(0.0, 1.0);
                final mins = (bucket.totalSeconds / 60).round();
                final isSelected = selectedWeekdayIndex == i;
                final isDimmed =
                    selectedWeekdayIndex != null && selectedWeekdayIndex != i;

                final barColor = bucket.totalSeconds == 0
                    ? tokens.border
                    : isDimmed
                        ? tokens.focus.withValues(alpha: 0.28)
                        : tokens.focus;

                return Expanded(
                  child: InkWell(
                    onTap: () => onSelectDay(isSelected ? null : i),
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                            height: 16,
                            child: mins > 0
                                ? Text(
                                    '${mins}d',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: isSelected
                                          ? tokens.text
                                          : tokens.muted,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      fontFeatures:
                                          PomoflowTheme.tabularFeatures,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(height: 4),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor:
                                    bucket.totalSeconds == 0 ? 0.03 : ratio.clamp(0.06, 1.0),
                                widthFactor: 0.56,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: barColor,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(3),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Container(
                            height: 1,
                            color: tokens.border,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            dayLabels[i],
                            style: TextStyle(
                              fontSize: 11,
                              color: isSelected ? tokens.text : tokens.muted,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
