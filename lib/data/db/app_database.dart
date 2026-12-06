import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class Tags extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  BoolColumn get syncDirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class FocusSessions extends Table {
  TextColumn get id => text()();
  TextColumn get mode => text()(); // 'flowtime' | 'pomodoro'
  TextColumn get tagId => text().nullable()();
  IntColumn get startedAt => integer()(); // UTC epoch ms
  IntColumn get endedAt => integer()(); // UTC epoch ms
  IntColumn get durationSeconds => integer()();
  IntColumn get recommendedBreakSeconds => integer()();
  IntColumn get actualBreakSeconds => integer().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get interruptionsInternal =>
      integer().withDefault(const Constant(0))();
  IntColumn get interruptionsExternal =>
      integer().withDefault(const Constant(0))();
  TextColumn get status =>
      text().withDefault(const Constant('completed'))(); // completed | voided
  TextColumn get pomodoroPreset => text().nullable()();
  IntColumn get updatedAt => integer()(); // UTC epoch ms
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  BoolColumn get syncDirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class WeeklyReviews extends Table {
  TextColumn get id => text()(); // ISO week id e.g. '2026-W49'
  IntColumn get weekStartUtc => integer()();
  TextColumn get reflection => text()();
  IntColumn get updatedAt => integer()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  BoolColumn get syncDirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Deterministic UUIDs for default tags so paired devices converge via LWW
/// without creating duplicates.
class DefaultTags {
  static const mitolojiId = '00000000-0000-4000-8000-000000000001';
  static const areasId = '00000000-0000-4000-8000-000000000002';
  static const okumaId = '00000000-0000-4000-8000-000000000003';
  static const genelId = '00000000-0000-4000-8000-000000000004';

  static const entries = <(String id, String name, int order)>[
    (mitolojiId, 'Mitoloji', 0),
    (areasId, 'Areas', 1),
    (okumaId, 'Okuma', 2),
    (genelId, 'Genel', 3),
  ];
}

@DriftDatabase(tables: [Tags, FocusSessions, WeeklyReviews])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'pomoflow');
  }

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _seedDefaultTags();
        },
      );

  Future<void> _seedDefaultTags() async {
    // Seed with epoch 0 so default tags never overwrite user edits/deletions
    // synced from another paired device via LWW.
    await batch((b) {
      for (final (id, name, order) in DefaultTags.entries) {
        b.insert(
          tags,
          TagsCompanion.insert(
            id: id,
            name: name,
            sortOrder: Value(order),
            updatedAt: 0,
            deleted: const Value(false),
            syncDirty: const Value(false),
          ),
          mode: InsertMode.insertOrIgnore,
        );
      }
    });
  }

  // --- Tags ---

  Stream<List<Tag>> watchActiveTags() {
    return (select(tags)
          ..where((t) => t.deleted.equals(false))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.name),
          ]))
        .watch();
  }

  Future<List<Tag>> getActiveTags() {
    return (select(tags)
          ..where((t) => t.deleted.equals(false))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.name),
          ]))
        .get();
  }

  Future<void> upsertTag({
    required String id,
    required String name,
    required int sortOrder,
    required int updatedAtMs,
  }) async {
    await into(tags).insertOnConflictUpdate(
      TagsCompanion.insert(
        id: id,
        name: name.trim(),
        sortOrder: Value(sortOrder),
        updatedAt: updatedAtMs,
        deleted: const Value(false),
        syncDirty: const Value(true),
      ),
    );
  }

  Future<void> softDeleteTag(String id, int updatedAtMs) async {
    await (update(tags)..where((t) => t.id.equals(id))).write(
      TagsCompanion(
        deleted: const Value(true),
        updatedAt: Value(updatedAtMs),
        syncDirty: const Value(true),
      ),
    );
  }

  // --- Focus Sessions ---

  Future<void> insertSession(FocusSessionsCompanion entry) async {
    await into(focusSessions).insertOnConflictUpdate(entry);
  }

  Future<void> updateSessionNote({
    required String sessionId,
    required String? note,
    required int updatedAtMs,
  }) async {
    final trimmed = note?.trim();
    await (update(focusSessions)..where((s) => s.id.equals(sessionId))).write(
      FocusSessionsCompanion(
        note: Value(trimmed == null || trimmed.isEmpty ? null : trimmed),
        updatedAt: Value(updatedAtMs),
        syncDirty: const Value(true),
      ),
    );
  }

  Future<void> updateSessionDetails({
    required String sessionId,
    required String? tagId,
    required String? note,
    required int updatedAtMs,
  }) async {
    final trimmed = note?.trim();
    await (update(focusSessions)..where((s) => s.id.equals(sessionId))).write(
      FocusSessionsCompanion(
        tagId: Value(tagId),
        note: Value(trimmed == null || trimmed.isEmpty ? null : trimmed),
        updatedAt: Value(updatedAtMs),
        syncDirty: const Value(true),
      ),
    );
  }

  Future<void> updateSessionBreakTaken({
    required String sessionId,
    required int actualBreakSeconds,
    required int updatedAtMs,
  }) async {
    await (update(focusSessions)..where((s) => s.id.equals(sessionId))).write(
      FocusSessionsCompanion(
        actualBreakSeconds: Value(actualBreakSeconds),
        updatedAt: Value(updatedAtMs),
        syncDirty: const Value(true),
      ),
    );
  }

  Future<void> softDeleteSession(String sessionId, int updatedAtMs) async {
    await (update(focusSessions)..where((s) => s.id.equals(sessionId))).write(
      FocusSessionsCompanion(
        deleted: const Value(true),
        updatedAt: Value(updatedAtMs),
        syncDirty: const Value(true),
      ),
    );
  }

  Stream<List<FocusSession>> watchSessionsInRange({
    required int startUtcMs,
    required int endExclusiveUtcMs,
  }) {
    return (select(focusSessions)
          ..where(
            (s) =>
                s.deleted.equals(false) &
                s.startedAt.isBiggerOrEqualValue(startUtcMs) &
                s.startedAt.isSmallerThanValue(endExclusiveUtcMs),
          )
          ..orderBy([(s) => OrderingTerm.desc(s.startedAt)]))
        .watch();
  }

  Future<List<FocusSession>> getSessionsInRange({
    required int startUtcMs,
    required int endExclusiveUtcMs,
  }) {
    return (select(focusSessions)
          ..where(
            (s) =>
                s.deleted.equals(false) &
                s.startedAt.isBiggerOrEqualValue(startUtcMs) &
                s.startedAt.isSmallerThanValue(endExclusiveUtcMs),
          )
          ..orderBy([(s) => OrderingTerm.desc(s.startedAt)]))
        .get();
  }

  // --- Weekly Reviews ---

  Stream<WeeklyReview?> watchWeeklyReview(String isoWeekId) {
    return (select(weeklyReviews)
          ..where((r) => r.id.equals(isoWeekId) & r.deleted.equals(false)))
        .watchSingleOrNull();
  }

  Future<WeeklyReview?> getWeeklyReview(String isoWeekId) {
    return (select(weeklyReviews)
          ..where((r) => r.id.equals(isoWeekId) & r.deleted.equals(false)))
        .getSingleOrNull();
  }

  Future<void> upsertWeeklyReview({
    required String isoWeekId,
    required int weekStartUtcMs,
    required String reflection,
    required int updatedAtMs,
  }) async {
    await into(weeklyReviews).insertOnConflictUpdate(
      WeeklyReviewsCompanion.insert(
        id: isoWeekId,
        weekStartUtc: weekStartUtcMs,
        reflection: reflection,
        updatedAt: updatedAtMs,
        deleted: const Value(false),
        syncDirty: const Value(true),
      ),
    );
  }

  // --- Sync Helpers (LWW + Tombstones) ---

  Future<List<Tag>> getDirtyTags() =>
      (select(tags)..where((t) => t.syncDirty.equals(true))).get();

  Future<void> clearTagDirty(String id, int expectedUpdatedAt) async {
    await (update(tags)
          ..where(
            (t) => t.id.equals(id) & t.updatedAt.equals(expectedUpdatedAt),
          ))
        .write(const TagsCompanion(syncDirty: Value(false)));
  }

  Future<bool> mergeRemoteTag(TagsCompanion remote) async {
    final existing = await (select(tags)
          ..where((t) => t.id.equals(remote.id.value)))
        .getSingleOrNull();
    if (existing != null && existing.updatedAt >= remote.updatedAt.value) {
      return false;
    }
    await into(tags).insertOnConflictUpdate(remote);
    return true;
  }

  Future<List<FocusSession>> getDirtySessions() =>
      (select(focusSessions)..where((s) => s.syncDirty.equals(true))).get();

  Future<void> clearSessionDirty(String id, int expectedUpdatedAt) async {
    await (update(focusSessions)
          ..where(
            (s) => s.id.equals(id) & s.updatedAt.equals(expectedUpdatedAt),
          ))
        .write(const FocusSessionsCompanion(syncDirty: Value(false)));
  }

  Future<bool> mergeRemoteSession(FocusSessionsCompanion remote) async {
    final existing = await (select(focusSessions)
          ..where((s) => s.id.equals(remote.id.value)))
        .getSingleOrNull();
    if (existing != null && existing.updatedAt >= remote.updatedAt.value) {
      return false;
    }
    await into(focusSessions).insertOnConflictUpdate(remote);
    return true;
  }

  Future<List<WeeklyReview>> getDirtyWeeklyReviews() =>
      (select(weeklyReviews)..where((r) => r.syncDirty.equals(true))).get();

  Future<void> clearWeeklyReviewDirty(String id, int expectedUpdatedAt) async {
    await (update(weeklyReviews)
          ..where(
            (r) => r.id.equals(id) & r.updatedAt.equals(expectedUpdatedAt),
          ))
        .write(const WeeklyReviewsCompanion(syncDirty: Value(false)));
  }

  Future<bool> mergeRemoteWeeklyReview(WeeklyReviewsCompanion remote) async {
    final existing = await (select(weeklyReviews)
          ..where((r) => r.id.equals(remote.id.value)))
        .getSingleOrNull();
    if (existing != null && existing.updatedAt >= remote.updatedAt.value) {
      return false;
    }
    await into(weeklyReviews).insertOnConflictUpdate(remote);
    return true;
  }

  Future<void> markAllSyncDirty() async {
    await update(tags).write(const TagsCompanion(syncDirty: Value(true)));
    await update(focusSessions)
        .write(const FocusSessionsCompanion(syncDirty: Value(true)));
    await update(weeklyReviews)
        .write(const WeeklyReviewsCompanion(syncDirty: Value(true)));
  }
}
