import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/sync/data/datasources/remote_sync_datasource.dart';
import 'package:smart_split/features/sync/data/dtos/remote_delta_bundle.dart';
import 'package:smart_split/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:smart_split/features/sync/domain/entities/sync_report.dart';

class _MockRemoteSyncDataSource extends Mock implements RemoteSyncDataSource;

void main() {
  late AppDatabase db;
  late _MockRemoteSyncDataSource remote;
  late SyncRepositoryImpl repository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    remote = _MockRemoteSyncDataSource();
    when(() => remote.isConfigured).thenReturn(true);
    when(() => remote.hasAuthenticatedSession).thenReturn(true);
    repository = SyncRepositoryImpl(
      remoteDataSource: remote,
      outboxDao: db.syncOutboxDao,
      groupsDao: db.groupsDao,
      expensesDao: db.expensesDao,
      settlementsDao: db.settlementsDao,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('SyncRepositoryImpl', () {
    test(
      'pushes pending outbox FIFO, marks entities synced, and empties queue',
      () async {
        final t1 = DateTime.utc(2026, 12, 18, 10);
        final t2 = DateTime.utc(2026, 12, 18, 10, 1);
        final pushedIds = <String>[];

        await db.groupsDao.insertGroupWithMembersAndOutbox(
          group: GroupsTableCompanion.insert(
            id: 'g1',
            name: 'Dahab',
            currencyCode: 'EGP',
            inviteCode: 'SPLIT-D1',
            createdAt: t1,
            updatedAt: t1,
          ),
          members: [
            GroupMembersTableCompanion.insert(
              id: 'm1',
              groupId: 'g1',
              displayName: 'Islam',
              avatarColorHex: '#059669',
              isCurrentUser: const Value(true),
              createdAt: t1,
              updatedAt: t1,
            ),
          ],
          outboxEntries: [
            SyncOutboxTableCompanion.insert(
              id: 'o1',
              entityType: 'groups',
              entityId: 'g1',
              operation: 'upsert',
              payloadJson: jsonEncode({'id': 'g1', 'name': 'Dahab'}),
              idempotencyKey: 'k1',
              createdAt: t1,
            ),
            SyncOutboxTableCompanion.insert(
              id: 'o2',
              entityType: 'group_members',
              entityId: 'm1',
              operation: 'upsert',
              payloadJson: jsonEncode({'id': 'm1', 'group_id': 'g1'}),
              idempotencyKey: 'k2',
              createdAt: t2,
            ),
          ],
        );

        when(
          () => remote.upsertEntity(
            entityType: any(named: 'entityType'),
            payload: any(named: 'payload'),
          ),
        ).thenAnswer((invocation) async {
          final payload =
              invocation.namedArguments[#payload] as Map<String, Object?>;
          pushedIds.add(payload['id']! as String);
        });

        final result = await repository.pushPendingOutbox();
        expect(result, isA<Success<SyncReport>>());
        expect((result as Success<SyncReport>).value.pushedCount, 2);
        expect(pushedIds, ['g1', 'm1']);
        expect(await db.syncOutboxDao.getPendingEntries(), isEmpty);
        expect(
          (await db.groupsDao.getGroupRowById('g1'))?.syncStatus,
          'synced',
        );
        expect(
          (await db.groupsDao.getMemberRowById('m1'))?.syncStatus,
          'synced',
        );
      },
    );

    test(
      'increments retryCount and halts FIFO drain on push failure',
      () async {
        final t1 = DateTime.utc(2026, 12, 18, 10);
        final t2 = DateTime.utc(2026, 12, 18, 10, 1);

        await db.syncOutboxDao.enqueue(
          SyncOutboxTableCompanion.insert(
            id: 'o1',
            entityType: 'groups',
            entityId: 'g1',
            operation: 'upsert',
            payloadJson: jsonEncode({'id': 'g1'}),
            idempotencyKey: 'k1',
            createdAt: t1,
          ),
        );
        await db.syncOutboxDao.enqueue(
          SyncOutboxTableCompanion.insert(
            id: 'o2',
            entityType: 'groups',
            entityId: 'g2',
            operation: 'upsert',
            payloadJson: jsonEncode({'id': 'g2'}),
            idempotencyKey: 'k2',
            createdAt: t2,
          ),
        );

        when(
          () => remote.upsertEntity(
            entityType: 'groups',
            payload: any(named: 'payload'),
          ),
        ).thenThrow(Exception('socket timeout'));

        final result = await repository.pushPendingOutbox();
        expect(result, isA<Err<SyncReport>>());

        final entries = await db.syncOutboxDao.getPendingEntries();
        expect(entries.length, 2);
        expect(entries.first.retryCount, 1);
        expect(entries.first.lastError, contains('socket timeout'));
        expect(entries.last.retryCount, 0);
      },
    );

    test(
      'pullRemoteDeltas never overwrites rows with pending local outbox edits '
      'and applies newer synced rows via LWW',
      () async {
        final localTime = DateTime.utc(2026, 12, 18, 10);
        final newerRemote = DateTime.utc(2026, 12, 18, 12);
        final olderRemote = DateTime.utc(2026, 12, 18, 9);

        // g1 has an unsent local outbox edit -> must NOT be overwritten
        await db.groupsDao.insertGroupWithMembersAndOutbox(
          group: GroupsTableCompanion.insert(
            id: 'g1',
            name: 'Local Pending Edit',
            currencyCode: 'EGP',
            inviteCode: 'SPLIT-0001',
            createdAt: localTime,
            updatedAt: localTime,
          ),
          members: const [],
          outboxEntries: [
            SyncOutboxTableCompanion.insert(
              id: 'o1',
              entityType: 'groups',
              entityId: 'g1',
              operation: 'upsert',
              payloadJson: jsonEncode({'id': 'g1'}),
              idempotencyKey: 'k1',
              createdAt: localTime,
            ),
          ],
        );

        // g2 is synced locally -> newer remote overwrites it
        await db.groupsDao.upsertGroupFromRemote(
          GroupsTableCompanion.insert(
            id: 'g2',
            name: 'Old Synced',
            currencyCode: 'EGP',
            inviteCode: 'SPLIT-0002',
            createdAt: localTime,
            updatedAt: localTime,
            syncStatus: const Value('synced'),
          ),
        );

        when(() => remote.fetchDeltas(since: any(named: 'since'))).thenAnswer(
          (_) async => RemoteDeltaBundle(
            groups: [
              {
                'id': 'g1',
                'name': 'Remote Conflicting Name',
                'currency_code': 'EGP',
                'invite_code': 'SPLIT-0001',
                'created_at': localTime.toIso8601String(),
                'updated_at': newerRemote.toIso8601String(),
              },
              {
                'id': 'g2',
                'name': 'Newer Remote Name',
                'currency_code': 'EGP',
                'invite_code': 'SPLIT-0002',
                'created_at': localTime.toIso8601String(),
                'updated_at': newerRemote.toIso8601String(),
              },
              {
                'id': 'g3',
                'name': 'Brand New Group',
                'currency_code': 'USD',
                'invite_code': 'SPLIT-0003',
                'created_at': olderRemote.toIso8601String(),
                'updated_at': olderRemote.toIso8601String(),
              },
            ],
          ),
        );

        final result = await repository.pullRemoteDeltas();
        expect(result, isA<Success<SyncReport>>());
        final report = (result as Success<SyncReport>).value;
        expect(report.skippedPendingCount, 1);
        expect(report.pulledCount, 2);

        expect(
          (await db.groupsDao.getGroupRowById('g1'))?.name,
          'Local Pending Edit',
        );
        expect(
          (await db.groupsDao.getGroupRowById('g2'))?.name,
          'Newer Remote Name',
        );
        expect(
          (await db.groupsDao.getGroupRowById('g3'))?.name,
          'Brand New Group',
        );
      },
    );

    test(
      'joinGroupByInviteCode resolves locally when offline / unauthenticated',
      () async {
        final now = DateTime.utc(2026, 12, 18, 10);
        when(() => remote.hasAuthenticatedSession).thenReturn(false);

        await db.groupsDao.upsertGroupFromRemote(
          GroupsTableCompanion.insert(
            id: 'local-g1',
            name: 'Dahab Trip',
            currencyCode: 'EGP',
            inviteCode: 'SPLIT-ABCD',
            createdAt: now,
            updatedAt: now,
            syncStatus: const Value('synced'),
          ),
        );

        final result = await repository.joinGroupByInviteCode(
          inviteCode: 'split-abcd',
        );
        expect(result, const Success<String>('local-g1'));
      },
    );
  });
}
