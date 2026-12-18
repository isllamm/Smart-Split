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
        inviteCode: 'SPLIT-2222',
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

  group('SettlementsDao', () {
    test('records settlement and sync outbox entry atomically', () async {
      final now = DateTime.utc(2026, 12, 18);
      await db.settlementsDao.insertSettlementWithOutbox(
        settlement: SettlementsTableCompanion.insert(
          id: 'st1',
          groupId: 'g1',
          fromMemberId: 'm2',
          toMemberId: 'm1',
          amountMinorUnits: 25000,
          currencyCode: 'EGP',
          settledAt: now,
          updatedAt: now,
        ),
        outboxEntry: SyncOutboxTableCompanion.insert(
          id: 'ox1',
          entityType: 'settlements',
          entityId: 'st1',
          operation: 'upsert',
          payloadJson: '{}',
          idempotencyKey: 'ik1',
          createdAt: now,
        ),
      );

      final rows = await db.settlementsDao.watchGroupSettlements('g1').first;
      expect(rows.length, 1);
      expect(rows.single.amountMinorUnits, 25000);
      expect((await db.syncOutboxDao.getPendingEntries()).length, 1);
    });
  });
}
