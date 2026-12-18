import 'package:drift/drift.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/database/tables/settlements_table.dart';
import 'package:smart_split/core/database/tables/sync_outbox_table.dart';

part 'settlements_dao.g.dart';

/// Data Access Object for recorded member settlements and atomic outbox writes.
@DriftAccessor(tables: [SettlementsTable, SyncOutboxTable])
class SettlementsDao extends DatabaseAccessor<AppDatabase>
    with _$SettlementsDaoMixin {
  /// Creates a [SettlementsDao].
  new(super.attachedDatabase);

  /// Observes all active settlements in [groupId] ordered newest first.
  Stream<List<SettlementsTableData>> watchGroupSettlements(String groupId) {
    return (select(settlementsTable)
          ..where((t) => t.groupId.equals(groupId) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.settledAt)]))
        .watch();
  }

  /// Observes all active settlements across every group.
  Stream<List<SettlementsTableData>> watchAllActiveSettlements() {
    return (select(settlementsTable)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.settledAt)]))
        .watch();
  }

  /// Atomically records [settlement] and appends its [outboxEntry].
  Future<void> insertSettlementWithOutbox({
    required SettlementsTableCompanion settlement,
    required SyncOutboxTableCompanion outboxEntry,
  }) {
    return transaction(() async {
      await into(settlementsTable).insert(settlement);
      await into(syncOutboxTable).insert(outboxEntry);
    });
  }
}
