/// Represents a local ISO week (Monday 00:00:00 through Sunday 23:59:59.999).
class WeekRange {
  const WeekRange({
    required this.startLocal,
    required this.endExclusiveLocal,
  });

  final DateTime startLocal;
  final DateTime endExclusiveLocal;

  factory WeekRange.containing(DateTime localDate) {
    final dayStart = DateTime(localDate.year, localDate.month, localDate.day);
    final diffToMonday = dayStart.weekday - DateTime.monday;
    final monday = dayStart.subtract(Duration(days: diffToMonday));
    return WeekRange(
      startLocal: monday,
      endExclusiveLocal: monday.add(const Duration(days: 7)),
    );
  }

  DateTime get endInclusiveLocal =>
      endExclusiveLocal.subtract(const Duration(milliseconds: 1));

  DateTime get startUtc => startLocal.toUtc();
  DateTime get endExclusiveUtc => endExclusiveLocal.toUtc();

  WeekRange previous() => WeekRange(
        startLocal: startLocal.subtract(const Duration(days: 7)),
        endExclusiveLocal: startLocal,
      );

  WeekRange next() => WeekRange(
        startLocal: endExclusiveLocal,
        endExclusiveLocal: endExclusiveLocal.add(const Duration(days: 7)),
      );

  /// Stable ISO-8601 week key such as `2026-W49` for LWW syncing across devices.
  String get isoWeekId {
    // ISO week year is determined by the Thursday of the week.
    final thursday = startLocal.add(const Duration(days: 3));
    final firstJan = DateTime(thursday.year, 1, 1);
    final daysSinceFirstJan = thursday.difference(firstJan).inDays;
    final weekNumber = (daysSinceFirstJan ~/ 7) + 1;
    return '${thursday.year}-W${weekNumber.toString().padLeft(2, '0')}';
  }

  /// Returns local DateTime for day offset 0 (Mon) .. 6 (Sun).
  DateTime dayAt(int weekdayIndex) =>
      startLocal.add(Duration(days: weekdayIndex));

  @override
  bool operator ==(Object other) =>
      other is WeekRange &&
      other.startLocal == startLocal &&
      other.endExclusiveLocal == endExclusiveLocal;

  @override
  int get hashCode => Object.hash(startLocal, endExclusiveLocal);
}
