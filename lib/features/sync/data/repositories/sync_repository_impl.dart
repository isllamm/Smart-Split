import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:smart_split/core/constants/sync_constants.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/database/daos/expenses_dao.dart';
import 'package:smart_split/core/database/daos/groups_dao.dart';
import 'package:smart_split/core/database/daos/settlements_dao.dart';
import 'package:smart_split/core/database/daos/sync_outbox_dao.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/sync/data/datasources/remote_sync_datasource.dart';
import 'package:smart_split/features/sync/domain/entities/realtime_change_signal.dart';
import 'package:smart_split/features/sync/domain/entities/sync_report.dart';
import 'package:smart_split/features/sync/domain/repositories/sync_repository.dart';

/// Offline-first bidirectional sync repository implementing FIFO outbox push,
/// LWW delta pull with unsynced-local-edit protection, and Realtime signals.
final class SyncRepositoryImpl implements SyncRepository {
  /// Creates a [SyncRepositoryImpl].
  const new({
    required this._remoteDataSource,
    required this._outboxDao,
    required this._groupsDao,
    required this._expensesDao,
    required this._settlementsDao,
  });

  final RemoteSyncDataSource _remoteDataSource;
  final SyncOutboxDao _outboxDao;
  final GroupsDao _groupsDao;
  final ExpensesDao _expensesDao;
  final SettlementsDao _settlementsDao;

  @override
  bool get isCloudConfigured => _remoteDataSource.isConfigured;

  @override
  Stream<int> watchPendingOutboxCount() => _outboxDao.watchPendingCount();

  @override
  Stream<RealtimeChangeSignal> watchRealtimeChanges(List<String> groupIds) =>
      _remoteDataSource.watchRealtimeChanges(groupIds);

  @override
  Future<DateTime?> getLastSyncedAt() => _outboxDao.getLastSyncedAt();

  @override
  Future<List<String>> getActiveGroupIds() => _groupsDao.getActiveGroupIds();

  @override
  Future<Result<SyncReport>> pushPendingOutbox() async {
    final now = DateTime.now().toUtc();
    if (!_remoteDataSource.isConfigured ||
        !_remoteDataSource.hasAuthenticatedSession) {
      return Success(SyncReport.empty(now));
    }

    try {
      final pendingEntries = await _outboxDao.getPendingEntries();
      var pushed = 0;
      var failed = 0;

      for (final entry in pendingEntries) {
        if (entry.retryCount >= SyncConstants.maxRetryCount) {
          failed += 1;
          continue;
        }

        try {
          final decoded = jsonDecode(entry.payloadJson) as Map<String, dynamic>;
          final payload = Map<String, Object?>.from(decoded);
          if (entry.operation == 'delete') {
            final deletedAt = _parseDate(payload['deleted_at']) ?? now;
            await _remoteDataSource.softDeleteEntity(
              entityType: entry.entityType,
              entityId: entry.entityId,
              deletedAt: deletedAt,
            );
          } else {
            await _remoteDataSource.upsertEntity(
              entityType: entry.entityType,
              payload: payload,
            );
          }

          await _outboxDao.markEntitySynced(
            entityType: entry.entityType,
            entityId: entry.entityId,
            outboxId: entry.id,
          );
          pushed += 1;
        } on Object catch (error) {
          await _outboxDao.markRetryFailure(entry.id, error.toString());
          failed += 1;
          // Preserve strict FIFO ordering by stopping on the first failure.
          return Err(
            NetworkFailure(
              'Sync paused after push failure: $error',
              code: 'sync_push_failed',
            ),
          );
        }
      }

      return Success(
        SyncReport(
          pushedCount: pushed,
          pulledCount: 0,
          skippedPendingCount: 0,
          failedCount: failed,
          syncedAt: now,
        ),
      );
    } on Exception catch (error) {
      return Err(StorageFailure('Failed reading sync outbox: $error'));
    }
  }

  @override
  Future<Result<SyncReport>> pullRemoteDeltas() async {
    final now = DateTime.now().toUtc();
    if (!_remoteDataSource.isConfigured ||
        !_remoteDataSource.hasAuthenticatedSession) {
      return Success(SyncReport.empty(now));
    }

    try {
      final cursor = await _outboxDao.getLastSyncedAt();
      final pendingKeys = await _outboxDao.getPendingEntityKeys();
      final bundle = await _remoteDataSource.fetchDeltas(since: cursor);

      var pulled = 0;
      var skippedPending = 0;
      var maxUpdated = cursor;

      DateTime trackCursor(DateTime candidate) {
        if (maxUpdated == null || candidate.isAfter(maxUpdated!)) {
          maxUpdated = candidate;
        }
        return candidate;
      }

      for (final row in bundle.groups) {
        final id = row['id'] as String?;
        final remoteUpdated = _parseDate(row['updated_at']);
        if (id == null || remoteUpdated == null) {
          continue;
        }
        if (pendingKeys.contains('groups:$id')) {
          skippedPending += 1;
          continue;
        }
        final local = await _groupsDao.getGroupRowById(id);
        if (local != null &&
            !remoteUpdated.isAfter(local.updatedAt.toUtc()) &&
            local.syncStatus == 'synced') {
          continue;
        }
        if (local != null && remoteUpdated.isBefore(local.updatedAt.toUtc())) {
          continue;
        }
        await _groupsDao.upsertGroupFromRemote(
          GroupsTableCompanion.insert(
            id: id,
            name: row['name']! as String,
            currencyCode: row['currency_code']! as String,
            inviteCode: row['invite_code']! as String,
            createdByUserId: Value(row['created_by_user_id'] as String?),
            createdAt: _parseDate(row['created_at']) ?? remoteUpdated,
            updatedAt: trackCursor(remoteUpdated),
            deletedAt: Value(_parseDate(row['deleted_at'])),
            syncStatus: const Value('synced'),
          ),
        );
        pulled += 1;
      }

      for (final row in bundle.groupMembers) {
        final id = row['id'] as String?;
        final remoteUpdated = _parseDate(row['updated_at']);
        if (id == null || remoteUpdated == null) {
          continue;
        }
        if (pendingKeys.contains('group_members:$id')) {
          skippedPending += 1;
          continue;
        }
        final local = await _groupsDao.getMemberRowById(id);
        if (local != null &&
            !remoteUpdated.isAfter(local.updatedAt.toUtc()) &&
            local.syncStatus == 'synced') {
          continue;
        }
        if (local != null && remoteUpdated.isBefore(local.updatedAt.toUtc())) {
          continue;
        }
        await _groupsDao.upsertMemberFromRemote(
          GroupMembersTableCompanion.insert(
            id: id,
            groupId: row['group_id']! as String,
            userId: Value(row['user_id'] as String?),
            displayName: row['display_name']! as String,
            avatarColorHex: row['avatar_color_hex']! as String,
            isCurrentUser: Value((row['is_current_user'] as bool?) ?? false),
            createdAt: _parseDate(row['created_at']) ?? remoteUpdated,
            updatedAt: trackCursor(remoteUpdated),
            deletedAt: Value(_parseDate(row['deleted_at'])),
            syncStatus: const Value('synced'),
          ),
        );
        pulled += 1;
      }

      final splitsByExpense = <String, List<Map<String, Object?>>>{};
      for (final split in bundle.expenseSplits) {
        final expId = split['expense_id'] as String?;
        if (expId != null) {
          splitsByExpense.putIfAbsent(expId, () => []).add(split);
        }
      }

      final itemsByExpense = <String, List<Map<String, Object?>>>{};
      for (final item in bundle.expenseItems) {
        final expId = item['expense_id'] as String?;
        if (expId != null) {
          itemsByExpense.putIfAbsent(expId, () => []).add(item);
        }
      }

      for (final row in bundle.expenses) {
        final id = row['id'] as String?;
        final remoteUpdated = _parseDate(row['updated_at']);
        if (id == null || remoteUpdated == null) {
          continue;
        }
        if (pendingKeys.contains('expenses:$id')) {
          skippedPending += 1;
          continue;
        }
        final local = await _expensesDao.getExpenseRowById(id);
        if (local != null &&
            !remoteUpdated.isAfter(local.updatedAt.toUtc()) &&
            local.syncStatus == 'synced') {
          continue;
        }
        if (local != null && remoteUpdated.isBefore(local.updatedAt.toUtc())) {
          continue;
        }

        final expenseSplits = [
          for (final s in splitsByExpense[id] ?? const <Map<String, Object?>>[])
            ExpenseSplitsTableCompanion.insert(
              id: s['id']! as String,
              expenseId: id,
              memberId: s['member_id']! as String,
              owedMinorUnits: (s['owed_minor_units']! as num).toInt(),
              updatedAt: _parseDate(s['updated_at']) ?? remoteUpdated,
              deletedAt: Value(_parseDate(s['deleted_at'])),
            ),
        ];

        final expenseItems = [
          for (final i in itemsByExpense[id] ?? const <Map<String, Object?>>[])
            ExpenseItemsTableCompanion.insert(
              id: i['id']! as String,
              expenseId: id,
              name: i['name']! as String,
              quantity: Value((i['quantity'] as num?)?.toInt() ?? 1),
              unitPriceMinorUnits: (i['unit_price_minor_units']! as num)
                  .toInt(),
              totalPriceMinorUnits: (i['total_price_minor_units']! as num)
                  .toInt(),
              assignedMemberIdsJson: _encodeAssignedIds(
                i['assigned_member_ids_json'],
              ),
              updatedAt: _parseDate(i['updated_at']) ?? remoteUpdated,
              deletedAt: Value(_parseDate(i['deleted_at'])),
            ),
        ];

        await _expensesDao.upsertExpenseAggregateFromRemote(
          expense: ExpensesTableCompanion.insert(
            id: id,
            groupId: row['group_id']! as String,
            title: row['title']! as String,
            merchantName: Value(row['merchant_name'] as String?),
            category: row['category']! as String,
            paidByMemberId: row['paid_by_member_id']! as String,
            totalMinorUnits: (row['total_minor_units']! as num).toInt(),
            subtotalMinorUnits: (row['subtotal_minor_units']! as num).toInt(),
            taxMinorUnits: Value(
              (row['tax_minor_units'] as num?)?.toInt() ?? 0,
            ),
            serviceMinorUnits: Value(
              (row['service_minor_units'] as num?)?.toInt() ?? 0,
            ),
            discountMinorUnits: Value(
              (row['discount_minor_units'] as num?)?.toInt() ?? 0,
            ),
            currencyCode: row['currency_code']! as String,
            splitType: row['split_type']! as String,
            receiptImagePath: Value(row['receipt_image_path'] as String?),
            incurredAt: _parseDate(row['incurred_at']) ?? remoteUpdated,
            updatedAt: trackCursor(remoteUpdated),
            deletedAt: Value(_parseDate(row['deleted_at'])),
            syncStatus: const Value('synced'),
          ),
          splits: expenseSplits,
          items: expenseItems,
        );
        pulled += 1;
      }

      for (final row in bundle.settlements) {
        final id = row['id'] as String?;
        final remoteUpdated = _parseDate(row['updated_at']);
        if (id == null || remoteUpdated == null) {
          continue;
        }
        if (pendingKeys.contains('settlements:$id')) {
          skippedPending += 1;
          continue;
        }
        final local = await _settlementsDao.getSettlementRowById(id);
        if (local != null &&
            !remoteUpdated.isAfter(local.updatedAt.toUtc()) &&
            local.syncStatus == 'synced') {
          continue;
        }
        if (local != null && remoteUpdated.isBefore(local.updatedAt.toUtc())) {
          continue;
        }
        await _settlementsDao.upsertSettlementFromRemote(
          SettlementsTableCompanion.insert(
            id: id,
            groupId: row['group_id']! as String,
            fromMemberId: row['from_member_id']! as String,
            toMemberId: row['to_member_id']! as String,
            amountMinorUnits: (row['amount_minor_units']! as num).toInt(),
            currencyCode: row['currency_code']! as String,
            settledAt: _parseDate(row['settled_at']) ?? remoteUpdated,
            updatedAt: trackCursor(remoteUpdated),
            deletedAt: Value(_parseDate(row['deleted_at'])),
            syncStatus: const Value('synced'),
          ),
        );
        pulled += 1;
      }

      if (maxUpdated != null) {
        await _outboxDao.setLastSyncedAt(maxUpdated!);
      }

      return Success(
        SyncReport(
          pushedCount: 0,
          pulledCount: pulled,
          skippedPendingCount: skippedPending,
          failedCount: 0,
          syncedAt: maxUpdated ?? now,
        ),
      );
    } on Object catch (error) {
      return Err(
        NetworkFailure(
          'Failed to pull remote updates: $error',
          code: 'sync_pull_failed',
        ),
      );
    }
  }

  @override
  Future<Result<String>> joinGroupByInviteCode({
    required String inviteCode,
    String? displayName,
  }) async {
    final normalized = inviteCode.trim().toUpperCase();
    if (normalized.isEmpty) {
      return const Err(
        ValidationFailure('Invite code is required.', code: 'empty_invite'),
      );
    }

    if (_remoteDataSource.isConfigured &&
        _remoteDataSource.hasAuthenticatedSession) {
      try {
        final groupId = await _remoteDataSource.joinGroupByInviteCode(
          inviteCode: normalized,
          displayName: displayName,
        );
        await pullRemoteDeltas();
        return Success(groupId);
      } on Object catch (error) {
        return Err(NetworkFailure('Failed to join group: $error'));
      }
    }

    try {
      final local = await _groupsDao.findGroupByInviteCode(normalized);
      if (local == null) {
        return const Err(
          ValidationFailure(
            'No local group matches that invite code. Sign in to join online.',
            code: 'invite_not_found',
          ),
        );
      }
      return Success(local.id);
    } on Exception catch (error) {
      return Err(StorageFailure('Failed to look up invite code: $error'));
    }
  }

  static DateTime? _parseDate(Object? value) {
    if (value is DateTime) {
      return value.toUtc();
    }
    if (value is String) {
      return DateTime.tryParse(value)?.toUtc();
    }
    return null;
  }

  static String _encodeAssignedIds(Object? raw) {
    if (raw is String) {
      return raw;
    }
    if (raw is List) {
      return jsonEncode(raw);
    }
    return '[]';
  }
}
