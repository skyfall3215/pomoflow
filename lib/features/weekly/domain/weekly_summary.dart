import 'package:flutter/foundation.dart';
import '../../../core/utils/week_range.dart';
import '../../../data/db/app_database.dart';

@immutable
class DailyDurationBucket {
  const DailyDurationBucket({
    required this.weekdayIndex, // 0 = Mon .. 6 = Sun
    required this.dateLocal,
    required this.totalSeconds,
    required this.sessionCount,
  });

  final int weekdayIndex;
  final DateTime dateLocal;
  final int totalSeconds;
  final int sessionCount;
}

@immutable
class WeeklySummaryData {
  const WeeklySummaryData({
    required this.week,
    required this.completedSessions,
    required this.allSessions,
    required this.totalFocusSeconds,
    required this.averageFlowSeconds,
    required this.dailyBuckets,
  });

  final WeekRange week;
  final List<FocusSession> completedSessions;
  final List<FocusSession> allSessions;
  final int totalFocusSeconds;
  final int averageFlowSeconds;
  final List<DailyDurationBucket> dailyBuckets;

  int get completedCount => completedSessions.length;

  int get maxDailySeconds => dailyBuckets.fold<int>(
        0,
        (maxVal, b) => b.totalSeconds > maxVal ? b.totalSeconds : maxVal,
      );

  static WeeklySummaryData compute({
    required WeekRange week,
    required List<FocusSession> sessions,
  }) {
    final completed =
        sessions.where((s) => s.status == 'completed' && !s.deleted).toList();
    final totalSeconds = completed.fold<int>(
      0,
      (sum, s) => sum + s.durationSeconds,
    );
    final avgSeconds =
        completed.isEmpty ? 0 : (totalSeconds / completed.length).round();

    final dayTotals = List<int>.filled(7, 0);
    final dayCounts = List<int>.filled(7, 0);

    for (final s in completed) {
      final localStart =
          DateTime.fromMillisecondsSinceEpoch(s.startedAt, isUtc: true)
              .toLocal();
      final diffDays = DateTime(
        localStart.year,
        localStart.month,
        localStart.day,
      ).difference(week.startLocal).inDays;
      if (diffDays >= 0 && diffDays < 7) {
        dayTotals[diffDays] += s.durationSeconds;
        dayCounts[diffDays] += 1;
      }
    }

    final buckets = List<DailyDurationBucket>.generate(
      7,
      (i) => DailyDurationBucket(
        weekdayIndex: i,
        dateLocal: week.dayAt(i),
        totalSeconds: dayTotals[i],
        sessionCount: dayCounts[i],
      ),
    );

    return WeeklySummaryData(
      week: week,
      completedSessions: completed,
      allSessions: sessions.where((s) => !s.deleted).toList(),
      totalFocusSeconds: totalSeconds,
      averageFlowSeconds: avgSeconds,
      dailyBuckets: buckets,
    );
  }
}
