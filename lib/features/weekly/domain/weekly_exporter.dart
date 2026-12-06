import 'package:intl/intl.dart';
import '../../../core/utils/duration_format.dart';
import 'weekly_summary.dart';

class WeeklyExporter {
  static String toCsv({
    required WeeklySummaryData summary,
    required Map<String, String> tagNamesById,
  }) {
    final buf = StringBuffer();
    buf.writeln(
      'tarih,baslangic,bitis,mod,etiket,sure_dk,durum,ic_kesinti,dis_kesinti,not',
    );

    final dateFmt = DateFormat('yyyy-MM-dd');
    final timeFmt = DateFormat('HH:mm');

    final chronological = [...summary.allSessions]
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

    for (final s in chronological) {
      final start =
          DateTime.fromMillisecondsSinceEpoch(s.startedAt, isUtc: true)
              .toLocal();
      final end =
          DateTime.fromMillisecondsSinceEpoch(s.endedAt, isUtc: true).toLocal();
      final tagName = s.tagId != null ? (tagNamesById[s.tagId!] ?? '') : '';
      final mins = secondsToDisplayMinutes(s.durationSeconds);

      final row = [
        dateFmt.format(start),
        timeFmt.format(start),
        timeFmt.format(end),
        s.mode,
        _csvEscape(tagName),
        mins.toString(),
        s.status,
        s.interruptionsInternal.toString(),
        s.interruptionsExternal.toString(),
        _csvEscape(s.note ?? ''),
      ];
      buf.writeln(row.join(','));
    }
    return buf.toString();
  }

  static String toMarkdown({
    required WeeklySummaryData summary,
    required Map<String, String> tagNamesById,
    String? weeklyReflection,
  }) {
    final buf = StringBuffer();
    final rangeFmt = DateFormat('d MMM yyyy', 'tr');
    final startStr = rangeFmt.format(summary.week.startLocal);
    final endStr = rangeFmt.format(summary.week.endInclusiveLocal);

    buf.writeln('# Pomoflow Haftalık Özet (${summary.week.isoWeekId})');
    buf.writeln('');
    buf.writeln('**Dönem:** $startStr – $endStr');
    buf.writeln(
      '**Toplam Süre:** ${_formatMinutes(summary.totalFocusSeconds)} | '
      '**Seans:** ${summary.completedCount} | '
      '**Ort. Akış:** ${_formatMinutes(summary.averageFlowSeconds)}',
    );
    buf.writeln('');

    if (weeklyReflection != null && weeklyReflection.trim().isNotEmpty) {
      buf.writeln('## Haftalık Değerlendirme');
      buf.writeln('');
      buf.writeln(weeklyReflection.trim());
      buf.writeln('');
    }

    buf.writeln('## Seanslar');
    buf.writeln('');

    final chronological = [...summary.allSessions]
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

    if (chronological.isEmpty) {
      buf.writeln('_Bu haftada kayıt bulunmuyor._');
      return buf.toString();
    }

    final dayFmt = DateFormat('d MMMM EEEE', 'tr');
    final timeFmt = DateFormat('HH:mm');
    String? currentDayKey;

    for (final s in chronological) {
      final start =
          DateTime.fromMillisecondsSinceEpoch(s.startedAt, isUtc: true)
              .toLocal();
      final end =
          DateTime.fromMillisecondsSinceEpoch(s.endedAt, isUtc: true).toLocal();
      final dayKey = '${start.year}-${start.month}-${start.day}';
      if (dayKey != currentDayKey) {
        currentDayKey = dayKey;
        buf.writeln('### ${dayFmt.format(start)}');
      }
      final tag = s.tagId != null ? tagNamesById[s.tagId!] : null;
      final modeLabel = s.mode == 'pomodoro' ? 'Pomodoro' : 'Flowtime';
      final mins = secondsToDisplayMinutes(s.durationSeconds);
      final voidSuffix = s.status == 'voided' ? ' _(iptal)_' : '';
      final tagPart = tag != null ? ' · **$tag**' : '';
      final notePart =
          (s.note != null && s.note!.trim().isNotEmpty) ? ' — ${s.note!.trim()}' : '';

      buf.writeln(
        '- `${timeFmt.format(start)}–${timeFmt.format(end)}` · $mins dk ($modeLabel)$tagPart$voidSuffix$notePart',
      );
    }

    return buf.toString();
  }

  static String _csvEscape(String value) {
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  static String _formatMinutes(int totalSeconds) {
    final totalMin = (totalSeconds / 60).round();
    final hours = totalMin ~/ 60;
    final mins = totalMin % 60;
    if (hours > 0) return '$hours sa $mins dk';
    return '$mins dk';
  }
}
