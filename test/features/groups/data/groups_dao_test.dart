import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_split/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('GroupsDao', () {
    test(
      'watchActiveGroups emits on insert & soft-delete and writes outbox',
      () async {
        final now = DateTime.utc(2026, 12, 18);
        final emittedCounts = <int>[];
        final sub = db.groupsDao.watchActiveGroups().listen(
          (rows) => emittedCounts.add(rows.length),
        );

        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(emittedCounts.last, 0);

        await db.groupsDao.insertGroupWithMembersAndOutbox(
          group: GroupsTableCompanion.insert(
            id: 'g1',
            name: 'Dahab Trip',
            currencyCode: 'EGP',
            inviteCode: 'SPLIT-1234',
            createdAt: now,
            updatedAt: now,
          ),
          members: [
            GroupMembersTableCompanion.insert(
              id: 'm1',
              groupId: 'g1',
              displayName: 'Islam',
              avatarColorHex: '#059669',
              isCurrentUser: const Value(true),
              createdAt: now,
              updatedAt: now,
            ),
          ],
          outboxEntries: [
            SyncOutboxTableCompanion.insert(
              id: 'o1',
              entityType: 'groups',
              entityId: 'g1',
              operation: 'upsert',
              payloadJson: '{}',
              idempotencyKey: 'k1',
              createdAt: now,
            ),
          ],
        );

        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(emittedCounts.last, 1);

        final outbox = await db.syncOutboxDao.getPendingEntries();
        expect(outbox.length, 1);
        expect(outbox.single.entityId, 'g1');

        await db.groupsDao.softDeleteGroupWithOutbox(
          groupId: 'g1',
          deletedAt: now.add(const Duration(minutes: 1)),
          outboxEntry: SyncOutboxTableCompanion.insert(
            id: 'o2',
            entityType: 'groups',
            entityId: 'g1',
            operation: 'delete',
            payloadJson: '{}',
            idempotencyKey: 'k2',
            createdAt: now,
          ),
        );

        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(emittedCounts.last, 0);
        expect((await db.syncOutboxDao.getPendingEntries()).length, 2);

        await sub.cancel();
      },
    );

    test('memberHasLedgerHistory detects expenses on member', () async {
      final now = DateTime.utc(2026, 12, 18);
      await db.groupsDao.insertGroupWithMembersAndOutbox(
        group: GroupsTableCompanion.insert(
          id: 'g1',
          name: 'Dinner',
          currencyCode: 'EGP',
          inviteCode: 'SPLIT-9999',
          createdAt: now,
          updatedAt: now,
        ),
        members: [
          GroupMembersTableCompanion.insert(
            id: 'm1',
            groupId: 'g1',
            displayName: 'Islam',
            avatarColorHex: '#059669',
            createdAt: now,
            updatedAt: now,
          ),
          GroupMembersTableCompanion.insert(
            id: 'm2',
            groupId: 'g1',
            displayName: 'Omar',
            avatarColorHex: '#0D9488',
            createdAt: now,
            updatedAt: now,
          ),
        ],
        outboxEntries: const [],
      );

      expect(await db.groupsDao.memberHasLedgerHistory('m1'), isFalse);

      await db.expensesDao.insertExpenseWithSplitsAndOutbox(
        expense: ExpensesTableCompanion.insert(
          id: 'e1',
          groupId: 'g1',
          title: 'Koshary',
          category: 'food',
          paidByMemberId: 'm1',
          totalMinorUnits: 10000,
          subtotalMinorUnits: 10000,
          currencyCode: 'EGP',
          splitType: 'equal',
          incurredAt: now,
          updatedAt: now,
        ),
        splits: [
          ExpenseSplitsTableCompanion.insert(
            id: 's1',
            expenseId: 'e1',
            memberId: 'm1',
            owedMinorUnits: 5000,
            updatedAt: now,
          ),
          ExpenseSplitsTableCompanion.insert(
            id: 's2',
            expenseId: 'e1',
            memberId: 'm2',
            owedMinorUnits: 5000,
            updatedAt: now,
          ),
        ],
        items: const [],
        outboxEntry: SyncOutboxTableCompanion.insert(
          id: 'o3',
          entityType: 'expenses',
          entityId: 'e1',
          operation: 'upsert',
          payloadJson: '{}',
          idempotencyKey: 'k3',
          createdAt: now,
        ),
      );

      expect(await db.groupsDao.memberHasLedgerHistory('m1'), isTrue);
      expect(await db.groupsDao.memberHasLedgerHistory('m2'), isTrue);
    });
  });
}
