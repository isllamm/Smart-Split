import 'package:drift/drift.dart';
import 'package:smart_split/core/constants/sync_constants.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/database/tables/expenses_table.dart';
import 'package:smart_split/core/database/tables/group_members_table.dart';
import 'package:smart_split/core/database/tables/groups_table.dart';
import 'package:smart_split/core/database/tables/settlements_table.dart';
import 'package:smart_split/core/database/tables/sync_metadata_table.dart';
import 'package:smart_split/core/database/tables/sync_outbox_table.dart';

part 'sync_outbox_dao.g.dart';

/// Data Access Object managing the transactional offline synchronization queue
/// and incremental delta cursor metadata.
@DriftAccessor(
  tables: [
    SyncOutboxTable,
    SyncMetadataTable,
    GroupsTable,
    GroupMembersTable,
    ExpensesTable,
    SettlementsTable,
  ],
)
class SyncOutboxDao extends DatabaseAccessor<AppDatabase>
    with _$SyncOutboxDaoMixin {
  /// Creates a [SyncOutboxDao].
  new(super.attachedDatabase);

  /// Observes the total number of pending outbox mutations.
  Stream<int> watchPendingCount() {
    final countExp = syncOutboxTable.id.count();
    final query = selectOnly(syncOutboxTable)..addColumns([countExp]);
    return query.map((row) => row.read(countExp) ?? 0).watchSingle();
  }

  /// Returns all pending outbox entries ordered chronologically (FIFO).
  Future<List<SyncOutboxTableData>> getPendingEntries() {
    return (select(
      syncOutboxTable,
    )..orderBy([(t) => OrderingTerm.asc(t.createdAt)])).get();
  }

  /// Appends a mutation entry to the outbox queue.
  Future<void> enqueue(SyncOutboxTableCompanion entry) async {
    await into(syncOutboxTable).insert(entry);
  }

  /// Removes a successfully pushed entry by [id].
  Future<void> deleteEntry(String id) async {
    await (delete(syncOutboxTable)..where((t) => t.id.equals(id))).go();
  }

  /// Increments retry count and records the latest [errorMessage].
  Future<void> markRetryFailure(String id, String errorMessage) async {
    await customStatement(
      'UPDATE sync_outbox '
      'SET retry_count = retry_count + 1, last_error = ? '
      'WHERE id = ?',
      [errorMessage, id],
    );
  }

  /// Returns `entityType:entityId` keys for all currently queued local edits
  /// so delta pulls never overwrite unsynced local changes.
  Future<Set<String>> getPendingEntityKeys() async {
    final rows = await select(syncOutboxTable).get();
    return {for (final row in rows) '${row.entityType}:${row.entityId}'};
  }

  /// Atomically removes [outboxId] and marks the corresponding local entity row
  /// as `synced` when no other outbox rows remain pending for that entity.
  Future<void> markEntitySynced({
    required String entityType,
    required String entityId,
    required String outboxId,
  }) {
    return transaction(() async {
      await (delete(syncOutboxTable)..where((t) => t.id.equals(outboxId))).go();

      final remaining =
          await (select(syncOutboxTable)..where(
                (t) =>
                    t.entityType.equals(entityType) &
                    t.entityId.equals(entityId),
              ))
              .get();
      if (remaining.isNotEmpty) {
        return;
      }

      switch (entityType) {
        case 'groups':
          await (update(groupsTable)..where((t) => t.id.equals(entityId)))
              .write(const GroupsTableCompanion(syncStatus: Value('synced')));
        case 'group_members':
          await (update(
            groupMembersTable,
          )..where((t) => t.id.equals(entityId))).write(
            const GroupMembersTableCompanion(syncStatus: Value('synced')),
          );
        case 'expenses':
          await (update(expensesTable)..where((t) => t.id.equals(entityId)))
              .write(const ExpensesTableCompanion(syncStatus: Value('synced')));
        case 'settlements':
          await (update(
            settlementsTable,
          )..where((t) => t.id.equals(entityId))).write(
            const SettlementsTableCompanion(syncStatus: Value('synced')),
          );
      }
    });
  }

  /// Reads the latest UTC delta sync cursor, or `null` if never synced.
  Future<DateTime?> getLastSyncedAt() async {
    final row =
        await (select(syncMetadataTable)
              ..where((t) => t.key.equals(SyncConstants.lastSyncedAtKey)))
            .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return DateTime.tryParse(row.value)?.toUtc();
  }

  /// Persists the latest UTC delta sync cursor.
  Future<void> setLastSyncedAt(DateTime timestamp) async {
    final utc = timestamp.toUtc();
    await into(syncMetadataTable).insertOnConflictUpdate(
      SyncMetadataTableCompanion.insert(
        key: SyncConstants.lastSyncedAtKey,
        value: utc.toIso8601String(),
        updatedAt: utc,
      ),
    );
  }
}
