import 'package:drift/drift.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/database/tables/sync_outbox_table.dart';

part 'sync_outbox_dao.g.dart';

/// Data Access Object managing the transactional offline synchronization queue.
@DriftAccessor(tables: [SyncOutboxTable])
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
}
