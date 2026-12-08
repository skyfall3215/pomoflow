import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/pomoflow_theme.dart';
import '../../../core/theme/pomoflow_tokens.dart';
import '../../../core/utils/duration_format.dart';
import '../../../core/utils/week_range.dart';
import '../../../data/db/app_database.dart';
import '../../../data/providers.dart';
import '../../../data/sync/sync_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/weekly_exporter.dart';
import '../domain/weekly_summary.dart';
import 'widgets/swiss_bar_chart.dart';

class WeeklyScreen extends ConsumerStatefulWidget {
  const WeeklyScreen({super.key});

  @override
  ConsumerState<WeeklyScreen> createState() => _WeeklyScreenState();
}

class _WeeklyScreenState extends ConsumerState<WeeklyScreen> {
  late WeekRange _selectedWeek;
  int? _selectedWeekdayFilter;

  final _reflectionController = TextEditingController();
  Timer? _reflectionDebounce;
  String? _loadedReviewWeekId;

  @override
  void initState() {
    super.initState();
    _selectedWeek = WeekRange.containing(ref.read(clockProvider).nowLocal());
  }

  @override
  void dispose() {
    _reflectionDebounce?.cancel();
    _reflectionController.dispose();
    super.dispose();
  }

  void _changeWeek(WeekRange next) {
    setState(() {
      _selectedWeek = next;
      _selectedWeekdayFilter = null;
      _loadedReviewWeekId = null;
    });
  }

  void _onReflectionChanged(String text) {
    _reflectionDebounce?.cancel();
    final week = _selectedWeek;
    _reflectionDebounce = Timer(const Duration(milliseconds: 500), () async {
      await ref.read(appDatabaseProvider).upsertWeeklyReview(
            isoWeekId: week.isoWeekId,
            weekStartUtcMs: week.startUtc.millisecondsSinceEpoch,
            reflection: text,
            updatedAtMs:
                ref.read(clockProvider).nowUtc().millisecondsSinceEpoch,
          );
    });
  }

  Future<void> _export({
    required bool asMarkdown,
    required WeeklySummaryData summary,
    required Map<String, String> tagNamesById,
    required String? reflection,
  }) async {
    final l10n = AppLocalizations.of(context);
    final ext = asMarkdown ? 'md' : 'csv';
    final fileName = 'pomoflow-${summary.week.isoWeekId}.$ext';
    final content = asMarkdown
        ? WeeklyExporter.toMarkdown(
            summary: summary,
            tagNamesById: tagNamesById,
            weeklyReflection: reflection,
          )
        : WeeklyExporter.toCsv(
            summary: summary,
            tagNamesById: tagNamesById,
          );

    try {
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        final savePath = await FilePicker.platform.saveFile(
          dialogTitle: fileName,
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: [ext],
        );
        if (savePath == null) return;
        await File(savePath).writeAsString(content);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.weeklyExportSuccess(savePath))),
          );
        }
      } else {
        final dir = await getTemporaryDirectory();
        final file = File(p.join(dir.path, fileName));
        await file.writeAsString(content);
        await Share.shareXFiles([XFile(file.path)], text: fileName);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.weeklyExportError)),
        );
      }
    }
  }

  Future<void> _editSessionDialog(
    BuildContext context,
    FocusSession session,
    List<Tag> tags,
  ) async {
    final l10n = AppLocalizations.of(context);
    final noteCtrl = TextEditingController(text: session.note ?? '');
    String? chosenTagId = session.tagId;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.sessionEditTitle),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String?>(
                  initialValue: tags.any((t) => t.id == chosenTagId)
                      ? chosenTagId
                      : null,
                  decoration: InputDecoration(labelText: l10n.tagSelectLabel),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(l10n.tagNone),
                    ),
                    for (final t in tags)
                      DropdownMenuItem<String?>(
                        value: t.id,
                        child: Text(t.name),
                      ),
                  ],
                  onChanged: (val) => setDialogState(() => chosenTagId = val),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: noteCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: l10n.sessionNoteLabel),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.actionCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.actionSave),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      await ref.read(appDatabaseProvider).updateSessionDetails(
            sessionId: session.id,
            tagId: chosenTagId,
            note: noteCtrl.text,
            updatedAtMs:
                ref.read(clockProvider).nowUtc().millisecondsSinceEpoch,
          );
    }
    noteCtrl.dispose();
  }

  Future<void> _confirmDeleteSession(
    BuildContext context,
    FocusSession session,
  ) async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.sessionDeleteConfirmTitle),
        content: Text(l10n.sessionDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: tokens.danger,
              foregroundColor: tokens.onColor(tokens.danger),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(appDatabaseProvider).softDeleteSession(
            session.id,
            ref.read(clockProvider).nowUtc().millisecondsSinceEpoch,
          );
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _triggerSync() async {
    final l10n = AppLocalizations.of(context);
    final beforeState = ref.read(syncControllerProvider);
    if (beforeState.status == SyncStatus.syncing) return;

    final config = ref.read(firebaseConfigProvider);
    if (!config.isConfigured &&
        beforeState.status == SyncStatus.notConfigured) {
      _showSnackBar(l10n.syncStatusNotConfigured);
      return;
    }

    await ref.read(syncControllerProvider.notifier).syncNow();
    if (!mounted) return;

    final afterState = ref.read(syncControllerProvider);
    switch (afterState.status) {
      case SyncStatus.notConfigured:
        _showSnackBar(l10n.syncStatusNotConfigured);
      case SyncStatus.error:
        _showSnackBar(l10n.syncStatusError(afterState.errorMessage ?? ''));
      case SyncStatus.idle:
        final timeMs = afterState.lastSyncAtMs > 0
            ? afterState.lastSyncAtMs
            : ref.read(clockProvider).nowUtc().millisecondsSinceEpoch;
        final formattedTime = DateFormat('HH:mm').format(
          DateTime.fromMillisecondsSinceEpoch(timeMs, isUtc: true).toLocal(),
        );
        _showSnackBar(l10n.syncStatusSuccess(formattedTime));
      case SyncStatus.syncing:
        break;
    }
  }

  String _formatDurationLabel(AppLocalizations l10n, int totalSeconds) {
    final totalMin = (totalSeconds / 60).round();
    final hours = totalMin ~/ 60;
    final mins = totalMin % 60;
    if (hours > 0) return l10n.durationHoursMinutes(hours, mins);
    return l10n.durationMinutesOnly(mins);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final db = ref.watch(appDatabaseProvider);
    final tags = ref.watch(activeTagsProvider).valueOrNull ?? const <Tag>[];
    final tagNamesById = {for (final t in tags) t.id: t.name};
    final syncState = ref.watch(syncControllerProvider);
    final firebaseConfig = ref.watch(firebaseConfigProvider);
    final isSyncing = syncState.status == SyncStatus.syncing;
    final isSyncConfigured = firebaseConfig.isConfigured ||
        syncState.status != SyncStatus.notConfigured;

    final currentWeek = WeekRange.containing(ref.read(clockProvider).nowLocal());
    final isCurrentWeek = _selectedWeek == currentWeek;
    final rangeFmt = DateFormat('d MMM', 'tr');
    final yearFmt = DateFormat('yyyy', 'tr');
    final rangeLabel =
        '${rangeFmt.format(_selectedWeek.startLocal)} – ${rangeFmt.format(_selectedWeek.endInclusiveLocal)} ${yearFmt.format(_selectedWeek.endInclusiveLocal)}';

    return StreamBuilder<List<FocusSession>>(
      stream: db.watchSessionsInRange(
        startUtcMs: _selectedWeek.startUtc.millisecondsSinceEpoch,
        endExclusiveUtcMs: _selectedWeek.endExclusiveUtc.millisecondsSinceEpoch,
      ),
      builder: (context, sessionsSnap) {
        final sessions = sessionsSnap.data ?? const <FocusSession>[];
        final summary = WeeklySummaryData.compute(
          week: _selectedWeek,
          sessions: sessions,
        );

        final filteredSessions = _selectedWeekdayFilter == null
            ? summary.allSessions
            : summary.allSessions.where((s) {
                final local = DateTime.fromMillisecondsSinceEpoch(
                  s.startedAt,
                  isUtc: true,
                ).toLocal();
                final diff = DateTime(local.year, local.month, local.day)
                    .difference(_selectedWeek.startLocal)
                    .inDays;
                return diff == _selectedWeekdayFilter;
              }).toList();

        return StreamBuilder<WeeklyReview?>(
          stream: db.watchWeeklyReview(_selectedWeek.isoWeekId),
          builder: (context, reviewSnap) {
            final review = reviewSnap.data;
            if (_loadedReviewWeekId != _selectedWeek.isoWeekId &&
                reviewSnap.connectionState != ConnectionState.waiting) {
              _loadedReviewWeekId = _selectedWeek.isoWeekId;
              _reflectionController.text = review?.reflection ?? '';
            }

            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: RefreshIndicator(
                  key: const Key('weekly_refresh_indicator'),
                  color: tokens.focus,
                  backgroundColor: tokens.surface,
                  onRefresh: _triggerSync,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    children: [
                      // Week selector + Sync + Export buttons
                      Row(
                        children: [
                          IconButton(
                            tooltip: l10n.weeklyPreviousWeek,
                            onPressed: () =>
                                _changeWeek(_selectedWeek.previous()),
                            icon: const Icon(Icons.chevron_left, size: 20),
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                rangeLabel,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.weeklyNextWeek,
                            onPressed: isCurrentWeek
                                ? null
                                : () => _changeWeek(_selectedWeek.next()),
                            icon: const Icon(Icons.chevron_right, size: 20),
                          ),
                          if (!isCurrentWeek) ...[
                            const SizedBox(width: 4),
                            OutlinedButton(
                              onPressed: () => _changeWeek(currentWeek),
                              child: Text(l10n.weeklyThisWeek),
                            ),
                          ],
                          const SizedBox(width: 4),
                          IconButton(
                            key: const Key('weekly_sync_button'),
                            tooltip: isSyncing
                                ? l10n.syncStatusSyncing
                                : l10n.syncNowAction,
                            onPressed: isSyncing ? null : _triggerSync,
                            icon: isSyncing
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: tokens.focus,
                                    ),
                                  )
                                : Icon(
                                    Icons.sync,
                                    size: 20,
                                    color: syncState.status == SyncStatus.error
                                        ? tokens.danger
                                        : isSyncConfigured
                                            ? tokens.text
                                            : tokens.muted,
                                  ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: l10n.weeklyExportTooltip,
                            icon: Icon(
                              Icons.download_outlined,
                              size: 20,
                              color: tokens.text,
                            ),
                            onSelected: (value) => _export(
                              asMarkdown: value == 'md',
                              summary: summary,
                              tagNamesById: tagNamesById,
                              reflection: _reflectionController.text,
                            ),
                            itemBuilder: (ctx) => [
                              PopupMenuItem(
                                value: 'md',
                                child: Text(l10n.weeklyExportMarkdown),
                              ),
                              PopupMenuItem(
                                value: 'csv',
                                child: Text(l10n.weeklyExportCsv),
                              ),
                            ],
                          ),
                        ],
                      ),

                    const SizedBox(height: 16),

                    // 3 calm KPI metrics
                    Row(
                      children: [
                        Expanded(
                          child: _MetricCard(
                            label: l10n.weeklyMetricTotalTime,
                            value: _formatDurationLabel(
                              l10n,
                              summary.totalFocusSeconds,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MetricCard(
                            label: l10n.weeklyMetricSessions,
                            value: summary.completedCount.toString(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MetricCard(
                            label: l10n.weeklyMetricAvgFlow,
                            value: _formatDurationLabel(
                              l10n,
                              summary.averageFlowSeconds,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Mon–Sun Swiss bar chart
                    SwissBarChart(
                      buckets: summary.dailyBuckets,
                      selectedWeekdayIndex: _selectedWeekdayFilter,
                      onSelectDay: (idx) =>
                          setState(() => _selectedWeekdayFilter = idx),
                    ),

                    const SizedBox(height: 24),

                    // Day-by-day chronological log
                    if (filteredSessions.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 36,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: tokens.border, width: 1),
                        ),
                        child: Column(
                          children: [
                            Text(
                              l10n.weeklyEmptyTitle,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.weeklyEmptySubtitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      )
                    else
                      ..._buildGroupedDayLists(
                        context: context,
                        sessions: filteredSessions,
                        tagNamesById: tagNamesById,
                        tags: tags,
                      ),

                    const SizedBox(height: 24),

                    // Weekly reflection note
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: tokens.border, width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.weeklyReflectionTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _reflectionController,
                            onChanged: _onReflectionChanged,
                            minLines: 2,
                            maxLines: 5,
                            decoration: InputDecoration(
                              hintText: l10n.weeklyReflectionHint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<Widget> _buildGroupedDayLists({
    required BuildContext context,
    required List<FocusSession> sessions,
    required Map<String, String> tagNamesById,
    required List<Tag> tags,
  }) {
    final tokens = context.tokens;
    final dayFmt = DateFormat('d MMMM EEEE', 'tr');
    final groups = <String, List<FocusSession>>{};

    for (final s in sessions) {
      final local =
          DateTime.fromMillisecondsSinceEpoch(s.startedAt, isUtc: true)
              .toLocal();
      final key = dayFmt.format(local);
      groups.putIfAbsent(key, () => []).add(s);
    }

    final widgets = <Widget>[];
    for (final entry in groups.entries) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Text(
            entry.key,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.muted,
              letterSpacing: 0.3,
            ),
          ),
        ),
      );
      widgets.add(
        Container(
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: tokens.border, width: 1),
          ),
          child: Column(
            children: [
              for (var i = 0; i < entry.value.length; i++) ...[
                if (i > 0) Divider(height: 1, color: tokens.border),
                _SessionLogTile(
                  session: entry.value[i],
                  tagName: entry.value[i].tagId != null
                      ? tagNamesById[entry.value[i].tagId!]
                      : null,
                  onEdit: () =>
                      _editSessionDialog(context, entry.value[i], tags),
                  onDelete: () =>
                      _confirmDeleteSession(context, entry.value[i]),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return widgets;
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: tokens.muted),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: tokens.text,
              fontFeatures: PomoflowTheme.tabularFeatures,
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionLogTile extends StatelessWidget {
  const _SessionLogTile({
    required this.session,
    required this.tagName,
    required this.onEdit,
    required this.onDelete,
  });

  final FocusSession session;
  final String? tagName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final timeFmt = DateFormat('HH:mm');
    final start =
        DateTime.fromMillisecondsSinceEpoch(session.startedAt, isUtc: true)
            .toLocal();
    final end =
        DateTime.fromMillisecondsSinceEpoch(session.endedAt, isUtc: true)
            .toLocal();
    final mins = secondsToDisplayMinutes(session.durationSeconds);
    final isVoided = session.status == 'voided';
    final totalInterruptions =
        session.interruptionsInternal + session.interruptionsExternal;

    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 84,
              child: Text(
                '${timeFmt.format(start)}–${timeFmt.format(end)}',
                style: TextStyle(
                  fontSize: 12,
                  color: tokens.muted,
                  fontFeatures: PomoflowTheme.tabularFeatures,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l10n.durationMinutesOnly(mins),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isVoided ? tokens.muted : tokens.text,
                          decoration:
                              isVoided ? TextDecoration.lineThrough : null,
                          fontFeatures: PomoflowTheme.tabularFeatures,
                        ),
                      ),
                      Text(
                        session.mode == 'pomodoro'
                            ? l10n.modePomodoro
                            : l10n.modeFlowtime,
                        style: TextStyle(fontSize: 12, color: tokens.muted),
                      ),
                      if (tagName != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surface2,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: tokens.border, width: 1),
                          ),
                          child: Text(
                            tagName!,
                            style: TextStyle(fontSize: 11, color: tokens.text),
                          ),
                        ),
                      if (isVoided)
                        Text(
                          l10n.sessionVoidedBadge,
                          style: TextStyle(
                            fontSize: 11,
                            color: tokens.danger,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      if (totalInterruptions > 0)
                        Text(
                          l10n.interruptionCount(totalInterruptions),
                          style: TextStyle(
                            fontSize: 11,
                            color: tokens.muted,
                            fontFeatures: PomoflowTheme.tabularFeatures,
                          ),
                        ),
                    ],
                  ),
                  if (session.note != null && session.note!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      session.note!,
                      style: TextStyle(fontSize: 13, color: tokens.text),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.actionDelete,
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              onPressed: onDelete,
              icon: Icon(Icons.close, color: tokens.muted),
            ),
          ],
        ),
      ),
    );
  }
}
