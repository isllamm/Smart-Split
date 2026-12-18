import 'dart:convert';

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

  /// Returns IDs of all active groups.
  Future<List<String>> getActiveGroupIds() async {
    final rows = await (select(
      groupsTable,
    )..where((t) => t.deletedAt.isNull())).get();
    return [for (final row in rows) row.id];
  }

  /// Returns a group row by [id], including soft-deleted rows for LWW sync.
  Future<GroupsTableData?> getGroupRowById(String id) {
    return (select(
      groupsTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Returns a group member row by [id], including soft-deleted rows.
  Future<GroupMembersTableData?> getMemberRowById(String id) {
    return (select(
      groupMembersTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Finds an active group by normalized [inviteCode].
  Future<GroupsTableData?> findGroupByInviteCode(String inviteCode) async {
    final normalized = inviteCode.trim().toUpperCase();
    final rows = await (select(
      groupsTable,
    )..where((t) => t.deletedAt.isNull())).get();
    for (final row in rows) {
      if (row.inviteCode.trim().toUpperCase() == normalized) {
        return row;
      }
    }
    return null;
  }

  /// Inserts or updates a remote group snapshot without adding an outbox row.
  Future<void> upsertGroupFromRemote(GroupsTableCompanion group) async {
    await into(groupsTable).insertOnConflictUpdate(group);
  }

  /// Inserts or updates a remote member snapshot without adding an outbox row.
  Future<void> upsertMemberFromRemote(GroupMembersTableCompanion member) async {
    await into(groupMembersTable).insertOnConflictUpdate(member);
  }

  /// Attaches guest local groups and current-user members to [userId] and
  /// enqueues fresh outbox upserts so ownership migrates cleanly on sign-in.
  Future<int> claimGuestRecordsForUser({
    required String userId,
    required DateTime now,
    required String Function() nextUuid,
    String? displayName,
  }) {
    final utcNow = now.toUtc();
    return transaction(() async {
      final guestGroups = await (select(
        groupsTable,
      )..where((t) => t.createdByUserId.isNull())).get();

      for (final group in guestGroups) {
        await (update(groupsTable)..where((t) => t.id.equals(group.id))).write(
          GroupsTableCompanion(
            createdByUserId: Value(userId),
            updatedAt: Value(utcNow),
            syncStatus: const Value('pending'),
          ),
        );
        await into(syncOutboxTable).insert(
          SyncOutboxTableCompanion.insert(
            id: nextUuid(),
            entityType: 'groups',
            entityId: group.id,
            operation: 'upsert',
            payloadJson: jsonEncode({
              'id': group.id,
              'name': group.name,
              'currency_code': group.currencyCode,
              'invite_code': group.inviteCode,
              'created_by_user_id': userId,
              'created_at': group.createdAt.toUtc().toIso8601String(),
              'updated_at': utcNow.toIso8601String(),
              if (group.deletedAt != null)
                'deleted_at': group.deletedAt!.toUtc().toIso8601String(),
            }),
            idempotencyKey: nextUuid(),
            createdAt: utcNow,
          ),
        );
      }

      final guestMembers = await (select(
        groupMembersTable,
      )..where((t) => t.isCurrentUser.equals(true) & t.userId.isNull())).get();

      for (final member in guestMembers) {
        final resolvedName =
            displayName != null && displayName.trim().isNotEmpty
            ? displayName.trim()
            : member.displayName;
        await (update(
          groupMembersTable,
        )..where((t) => t.id.equals(member.id))).write(
          GroupMembersTableCompanion(
            userId: Value(userId),
            displayName: Value(resolvedName),
            updatedAt: Value(utcNow),
            syncStatus: const Value('pending'),
          ),
        );
        await into(syncOutboxTable).insert(
          SyncOutboxTableCompanion.insert(
            id: nextUuid(),
            entityType: 'group_members',
            entityId: member.id,
            operation: 'upsert',
            payloadJson: jsonEncode({
              'id': member.id,
              'group_id': member.groupId,
              'user_id': userId,
              'display_name': resolvedName,
              'avatar_color_hex': member.avatarColorHex,
              'is_current_user': member.isCurrentUser,
              'created_at': member.createdAt.toUtc().toIso8601String(),
              'updated_at': utcNow.toIso8601String(),
              if (member.deletedAt != null)
                'deleted_at': member.deletedAt!.toUtc().toIso8601String(),
            }),
            idempotencyKey: nextUuid(),
            createdAt: utcNow,
          ),
        );
      }

      return guestGroups.length;
    });
  }
}
