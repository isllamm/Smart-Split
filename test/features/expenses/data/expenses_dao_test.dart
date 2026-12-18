import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_split/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final now = DateTime.utc(2026, 12, 18);
    await db.groupsDao.insertGroupWithMembersAndOutbox(
      group: GroupsTableCompanion.insert(
        id: 'g1',
        name: 'Trip',
        currencyCode: 'EGP',
        inviteCode: 'SPLIT-1111',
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
  });

  tearDown(() async {
    await db.close();
  });

  group('ExpensesDao', () {
    test(
      'inserts expense + splits + outbox and soft-deletes cleanly',
      () async {
        final now = DateTime.utc(2026, 12, 18);
        await db.expensesDao.insertExpenseWithSplitsAndOutbox(
          expense: ExpensesTableCompanion.insert(
            id: 'e1',
            groupId: 'g1',
            title: 'Bus',
            category: 'transport',
            paidByMemberId: 'm1',
            totalMinorUnits: 40000,
            subtotalMinorUnits: 40000,
            currencyCode: 'EGP',
            splitType: 'equal',
            incurredAt: now,
            updatedAt: now,
          ),
          splits: [
            ExpenseSplitsTableCompanion.insert(
              id: 'sp1',
              expenseId: 'e1',
              memberId: 'm1',
              owedMinorUnits: 20000,
              updatedAt: now,
            ),
            ExpenseSplitsTableCompanion.insert(
              id: 'sp2',
              expenseId: 'e1',
              memberId: 'm2',
              owedMinorUnits: 20000,
              updatedAt: now,
            ),
          ],
          items: const [],
          outboxEntry: SyncOutboxTableCompanion.insert(
            id: 'ox1',
            entityType: 'expenses',
            entityId: 'e1',
            operation: 'upsert',
            payloadJson: '{}',
            idempotencyKey: 'ik1',
            createdAt: now,
          ),
        );

        expect((await db.expensesDao.watchGroupExpenses('g1').first).length, 1);
        expect(
          (await db.expensesDao.watchGroupExpenseSplits('g1').first).length,
          2,
        );

        await db.expensesDao.softDeleteExpenseWithOutbox(
          expenseId: 'e1',
          deletedAt: now.add(const Duration(minutes: 5)),
          outboxEntry: SyncOutboxTableCompanion.insert(
            id: 'ox2',
            entityType: 'expenses',
            entityId: 'e1',
            operation: 'delete',
            payloadJson: '{}',
            idempotencyKey: 'ik2',
            createdAt: now,
          ),
        );

        expect(await db.expensesDao.watchGroupExpenses('g1').first, isEmpty);
        expect(
          await db.expensesDao.watchGroupExpenseSplits('g1').first,
          isEmpty,
        );
        expect((await db.syncOutboxDao.getPendingEntries()).length, 2);
      },
    );
  });
}
