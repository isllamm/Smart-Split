import 'package:drift/drift.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/database/tables/expense_splits_table.dart';
import 'package:smart_split/core/database/tables/expenses_table.dart';
import 'package:smart_split/core/database/tables/group_members_table.dart';
import 'package:smart_split/core/database/tables/groups_table.dart';
import 'package:smart_split/core/database/tables/settlements_table.dart';
import 'package:smart_split/core/database/tables/sync_outbox_table.dart';

part 'groups_dao.g.dart';

/// Data Access Object for groups, group members, and atomic outbox writes.
@DriftAccessor(
  tables: [
    GroupsTable,
    GroupMembersTable,
    ExpensesTable,
    ExpenseSplitsTable,
    SettlementsTable,
    SyncOutboxTable,
  ],
)
class GroupsDao extends DatabaseAccessor<AppDatabase> with _$GroupsDaoMixin {
  /// Creates a [GroupsDao].
  new(super.attachedDatabase);

  /// Observes all active (non-soft-deleted) groups ordered by most recently
  /// updated first.
  Stream<List<GroupsTableData>> watchActiveGroups() {
    return (select(groupsTable)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch();
  }

  /// Observes a single active group by [groupId], or `null` if missing or
  /// soft-deleted.
  Stream<GroupsTableData?> watchGroupById(String groupId) {
    return (select(groupsTable)
          ..where((t) => t.id.equals(groupId) & t.deletedAt.isNull()))
        .watchSingleOrNull();
  }

  /// Observes all active members belonging to [groupId].
  Stream<List<GroupMembersTableData>> watchGroupMembers(String groupId) {
    return (select(groupMembersTable)
          ..where((t) => t.groupId.equals(groupId) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .watch();
  }

  /// Observes all active members across every active group.
  Stream<List<GroupMembersTableData>> watchAllActiveMembers() {
    return (select(groupMembersTable)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .watch();
  }

  /// Atomically inserts [group], its initial [members], and corresponding
  /// [outboxEntries] in a single SQLite transaction.
  Future<void> insertGroupWithMembersAndOutbox({
    required GroupsTableCompanion group,
    required List<GroupMembersTableCompanion> members,
    required List<SyncOutboxTableCompanion> outboxEntries,
  }) {
    return transaction(() async {
      await into(groupsTable).insert(group);
      for (final member in members) {
        await into(groupMembersTable).insert(member);
      }
      for (final entry in outboxEntries) {
        await into(syncOutboxTable).insert(entry);
      }
    });
  }

  /// Atomically inserts a [member] and appends its [outboxEntry].
  Future<void> insertMemberWithOutbox({
    required GroupMembersTableCompanion member,
    required SyncOutboxTableCompanion outboxEntry,
  }) {
    return transaction(() async {
      await into(groupMembersTable).insert(member);
      await into(syncOutboxTable).insert(outboxEntry);
    });
  }

  /// Atomically soft-deletes a group and its active members, and enqueues
  /// a delete outbox entry.
  Future<void> softDeleteGroupWithOutbox({
    required String groupId,
    required DateTime deletedAt,
    required SyncOutboxTableCompanion outboxEntry,
  }) {
    return transaction(() async {
      await (update(groupsTable)..where((t) => t.id.equals(groupId))).write(
        GroupsTableCompanion(
          deletedAt: Value(deletedAt),
          updatedAt: Value(deletedAt),
          syncStatus: const Value('pending'),
        ),
      );
      await (update(
        groupMembersTable,
      )..where((t) => t.groupId.equals(groupId) & t.deletedAt.isNull())).write(
        GroupMembersTableCompanion(
          deletedAt: Value(deletedAt),
          updatedAt: Value(deletedAt),
          syncStatus: const Value('pending'),
        ),
      );
      await into(syncOutboxTable).insert(outboxEntry);
    });
  }

  /// Returns `true` if [memberId] appears in any active expense or settlement.
  Future<bool> memberHasLedgerHistory(String memberId) async {
    final paidExpense =
        await (select(expensesTable)
              ..where(
                (t) => t.paidByMemberId.equals(memberId) & t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    if (paidExpense != null) {
      return true;
    }

    final split =
        await (select(expenseSplitsTable)
              ..where((t) => t.memberId.equals(memberId) & t.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    if (split != null) {
      return true;
    }

    final settlement =
        await (select(settlementsTable)
              ..where(
                (t) =>
                    (t.fromMemberId.equals(memberId) |
                        t.toMemberId.equals(memberId)) &
                    t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    return settlement != null;
  }
}
