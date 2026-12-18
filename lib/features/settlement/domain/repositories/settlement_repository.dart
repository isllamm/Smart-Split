import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';

/// Domain repository contract for watching and recording debt settlements.
abstract interface class SettlementRepository {
  /// Watches all active settlements for [groupId].
  Stream<List<Settlement>> watchGroupSettlements(String groupId);

  /// Watches all active settlements across every active group.
  Stream<List<Settlement>> watchAllActiveSettlements();

  /// Records a settlement payment from [fromMemberId] to [toMemberId] in
  /// [groupId] and enqueues it in `sync_outbox`.
  Future<Result<Settlement>> recordSettlement({
    required String groupId,
    required String fromMemberId,
    required String toMemberId,
    required Money amount,
  });
}
