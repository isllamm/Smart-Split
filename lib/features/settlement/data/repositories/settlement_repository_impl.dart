import 'dart:convert';

import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/database/daos/settlements_dao.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/settlement/data/mappers/settlement_mapper.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';
import 'package:smart_split/features/settlement/domain/repositories/settlement_repository.dart';
import 'package:uuid/uuid.dart';

/// Offline-first Drift implementation of [SettlementRepository].
final class SettlementRepositoryImpl implements SettlementRepository {
  /// Creates a [SettlementRepositoryImpl].
  const new({required this._settlementsDao, required this._uuid});

  final SettlementsDao _settlementsDao;
  final Uuid _uuid;

  @override
  Stream<List<Settlement>> watchGroupSettlements(String groupId) {
    return _settlementsDao
        .watchGroupSettlements(groupId)
        .map((rows) => rows.map(SettlementMapper.toDomain).toList());
  }

  @override
  Stream<List<Settlement>> watchAllActiveSettlements() {
    return _settlementsDao.watchAllActiveSettlements().map(
      (rows) => rows.map(SettlementMapper.toDomain).toList(),
    );
  }

  @override
  Future<Result<Settlement>> recordSettlement({
    required String groupId,
    required String fromMemberId,
    required String toMemberId,
    required Money amount,
  }) async {
    try {
      final now = DateTime.now().toUtc();
      final settlementId = _uuid.v4();

      await _settlementsDao.insertSettlementWithOutbox(
        settlement: SettlementsTableCompanion.insert(
          id: settlementId,
          groupId: groupId,
          fromMemberId: fromMemberId,
          toMemberId: toMemberId,
          amountMinorUnits: amount.minorUnits,
          currencyCode: amount.currency.code,
          settledAt: now,
          updatedAt: now,
        ),
        outboxEntry: SyncOutboxTableCompanion.insert(
          id: _uuid.v4(),
          entityType: 'settlements',
          entityId: settlementId,
          operation: 'upsert',
          payloadJson: jsonEncode({
            'id': settlementId,
            'group_id': groupId,
            'from_member_id': fromMemberId,
            'to_member_id': toMemberId,
            'amount_minor_units': amount.minorUnits,
            'currency_code': amount.currency.code,
            'settled_at': now.toIso8601String(),
            'updated_at': now.toIso8601String(),
          }),
          idempotencyKey: _uuid.v4(),
          createdAt: now,
        ),
      );

      return Success(
        Settlement(
          id: settlementId,
          groupId: groupId,
          fromMemberId: fromMemberId,
          toMemberId: toMemberId,
          amount: amount,
          settledAt: now,
          updatedAt: now,
        ),
      );
    } on Exception catch (error) {
      return Err(StorageFailure('Failed to record settlement: $error'));
    }
  }
}
