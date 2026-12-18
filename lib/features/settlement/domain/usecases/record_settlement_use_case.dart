import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';
import 'package:smart_split/features/settlement/domain/repositories/settlement_repository.dart';

/// Input parameters for [RecordSettlementUseCase].
final class RecordSettlementParams extends Equatable {
  /// Creates [RecordSettlementParams].
  const new({
    required this.groupId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
  });

  /// Target group UUID.
  final String groupId;

  /// Sender member ID.
  final String fromMemberId;

  /// Recipient member ID.
  final String toMemberId;

  /// Transfer amount.
  final Money amount;

  @override
  List<Object?> get props => [groupId, fromMemberId, toMemberId, amount];
}

/// Validates and records a completed settlement transfer between two members.
class RecordSettlementUseCase
    implements UseCase<Settlement, RecordSettlementParams> {
  /// Creates a [RecordSettlementUseCase].
  const new(this._repository);

  final SettlementRepository _repository;

  @override
  Future<Result<Settlement>> call(RecordSettlementParams params) {
    if (params.fromMemberId == params.toMemberId) {
      return Future.syncValue(
        const Err(
          ValidationFailure(
            'Sender and recipient must be different group members.',
            code: 'same_member_settlement',
          ),
        ),
      );
    }
    if (!params.amount.isPositive) {
      return Future.syncValue(
        const Err(
          ValidationFailure(
            'Settlement amount must be strictly positive.',
            code: 'non_positive_settlement',
          ),
        ),
      );
    }
    return _repository.recordSettlement(
      groupId: params.groupId,
      fromMemberId: params.fromMemberId,
      toMemberId: params.toMemberId,
      amount: params.amount,
    );
  }
}
