import 'dart:convert';

import 'package:drift/drift.dart' show Value;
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

  test(
    'claimGuestRecordsForUser links offline groups & members and queues outbox',
    () async {
      final createdAt = DateTime.utc(2026, 12, 18, 8);
      final migratedAt = DateTime.utc(2026, 12, 18, 12);
      var counter = 0;
      String nextUuid() => 'uuid-${++counter}';

      await db.groupsDao.insertGroupWithMembersAndOutbox(
        group: GroupsTableCompanion.insert(
          id: 'g1',
          name: 'Offline Dahab',
          currencyCode: 'EGP',
          inviteCode: 'SPLIT-OFF1',
          createdAt: createdAt,
          updatedAt: createdAt,
          syncStatus: const Value('synced'),
        ),
        members: [
          GroupMembersTableCompanion.insert(
            id: 'm1',
            groupId: 'g1',
            displayName: 'Local Me',
            avatarColorHex: '#059669',
            isCurrentUser: const Value(true),
            createdAt: createdAt,
            updatedAt: createdAt,
            syncStatus: const Value('synced'),
          ),
          GroupMembersTableCompanion.insert(
            id: 'm2',
            groupId: 'g1',
            displayName: 'Omar',
            avatarColorHex: '#0D9488',
            createdAt: createdAt,
            updatedAt: createdAt,
            syncStatus: const Value('synced'),
          ),
        ],
        outboxEntries: const [],
      );

      final migratedCount = await db.groupsDao.claimGuestRecordsForUser(
        userId: 'auth-user-99',
        displayName: 'Islam',
        now: migratedAt,
        nextUuid: nextUuid,
      );

      expect(migratedCount, 1);

      final group = await db.groupsDao.getGroupRowById('g1');
      expect(group?.createdByUserId, 'auth-user-99');
      expect(group?.syncStatus, 'pending');

      final selfMember = await db.groupsDao.getMemberRowById('m1');
      expect(selfMember?.userId, 'auth-user-99');
      expect(selfMember?.displayName, 'Islam');
      expect(selfMember?.syncStatus, 'pending');

      final otherMember = await db.groupsDao.getMemberRowById('m2');
      expect(otherMember?.userId, isNull);

      final outbox = await db.syncOutboxDao.getPendingEntries();
      expect(outbox.length, 2);
      final groupPayload =
          jsonDecode(outbox[0].payloadJson) as Map<String, dynamic>;
      final memberPayload =
          jsonDecode(outbox[1].payloadJson) as Map<String, dynamic>;
      expect(groupPayload['created_by_user_id'], 'auth-user-99');
      expect(memberPayload['user_id'], 'auth-user-99');
    },
  );
}
