import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/money.dart';

/// Base sealed event hierarchy for `SettlementBloc`.
sealed class SettlementEvent extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Starts watching settlement calculations for [groupId].
final class SettlementWatchStarted extends SettlementEvent {
  /// Creates a [SettlementWatchStarted] event.
  const new(this.groupId);

  /// Target group UUID.
  final String groupId;

  @override
  List<Object?> get props => [groupId];
}

/// Toggles between Raw pairwise debts ("Before") and Simplified Minimum Cash
/// Flow transfers ("After").
final class SettlementViewModeToggled extends SettlementEvent {
  /// Creates a [SettlementViewModeToggled] event.
  const new({required this.showSimplified});

  /// `true` to show Minimum Cash Flow transfers, `false` for raw debts.
  final bool showSimplified;

  @override
  List<Object?> get props => [showSimplified];
}

/// Records a completed settlement transfer locally and queues sync.
final class SettlementRecorded extends SettlementEvent {
  /// Creates a [SettlementRecorded] event.
  const new({
    required this.groupId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
  });

  /// Target group UUID.
  final String groupId;

  /// Debtor member ID.
  final String fromMemberId;

  /// Creditor member ID.
  final String toMemberId;

  /// Settled transfer amount.
  final Money amount;

  @override
  List<Object?> get props => [groupId, fromMemberId, toMemberId, amount];
}
