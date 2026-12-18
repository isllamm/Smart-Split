import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/sync_status.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';

/// Maps Drift settlement rows to domain [Settlement] entities.
abstract final class SettlementMapper {
  /// Converts a [SettlementsTableData] row into a [Settlement].
  static Settlement toDomain(SettlementsTableData row) {
    return Settlement(
      id: row.id,
      groupId: row.groupId,
      fromMemberId: row.fromMemberId,
      toMemberId: row.toMemberId,
      amount: Money(
        minorUnits: row.amountMinorUnits,
        currency: CurrencyCode.fromCode(row.currencyCode),
      ),
      settledAt: row.settledAt,
      updatedAt: row.updatedAt,
      syncStatus: SyncStatus.fromName(row.syncStatus),
    );
  }
}
