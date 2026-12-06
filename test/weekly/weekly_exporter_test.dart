import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pomoflow/core/utils/week_range.dart';
import 'package:pomoflow/data/db/app_database.dart';
import 'package:pomoflow/features/weekly/domain/weekly_exporter.dart';
import 'package:pomoflow/features/weekly/domain/weekly_summary.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr');
  });

  test('exports CSV with proper escaping and Markdown with summary & notes', () {
    final week = WeekRange.containing(DateTime(2026, 12, 6));
    final start = DateTime(2026, 12, 6, 10, 0).toUtc();
    final end = start.add(const Duration(minutes: 40));

    final session = FocusSession(
      id: 's1',
      mode: 'flowtime',
      tagId: DefaultTags.mitolojiId,
      startedAt: start.millisecondsSinceEpoch,
      endedAt: end.millisecondsSinceEpoch,
      durationSeconds: 40 * 60,
      recommendedBreakSeconds: 8 * 60,
      actualBreakSeconds: 8 * 60,
      note: 'İlyada, "Bölüm 1" özeti',
      interruptionsInternal: 0,
      interruptionsExternal: 0,
      status: 'completed',
      pomodoroPreset: null,
      updatedAt: end.millisecondsSinceEpoch,
      deleted: false,
      syncDirty: true,
    );

    final summary = WeeklySummaryData.compute(week: week, sessions: [session]);
    final tags = {DefaultTags.mitolojiId: 'Mitoloji'};

    final csv = WeeklyExporter.toCsv(summary: summary, tagNamesById: tags);
    expect(csv, contains('tarih,baslangic,bitis,mod,etiket,sure_dk'));
    expect(csv, contains('flowtime,Mitoloji,40,completed,0,0,"İlyada, ""Bölüm 1"" özeti"'));

    final md = WeeklyExporter.toMarkdown(
      summary: summary,
      tagNamesById: tags,
      weeklyReflection: 'Verimli bir hafta oldu.',
    );
    expect(md, contains('# Pomoflow Haftalık Özet'));
    expect(md, contains('Verimli bir hafta oldu.'));
    expect(md, contains('**Mitoloji**'));
    expect(md, contains('40 dk (Flowtime)'));
  });
}
