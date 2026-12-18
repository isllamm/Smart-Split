import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/settlement/domain/entities/group_settlement_summary.dart';

/// Lifecycle status for `GroupDetailBloc`.
enum GroupDetailStatus {
  /// Initial uninitialized state.
  initial,

  /// Loading stream data.
  loading,

  /// Group details loaded cleanly.
  ready,

  /// Group not found or deleted.
  notFound,

  /// Failure occurred while preserving prior state.
  failure,
}

/// Immutable state for `GroupDetailBloc`.
final class GroupDetailState extends Equatable {
  /// Creates a [GroupDetailState].
  const new({
    this.status = GroupDetailStatus.initial,
    this.group,
    this.expenses = const [],
    this.settlementSummary,
    this.failure,
  });

  /// Current status.
  final GroupDetailStatus status;

  /// Active group entity.
  final Group? group;

  /// Active expenses in the group.
  final List<Expense> expenses;

  /// Computed member net balances and transfers.
  final GroupSettlementSummary? settlementSummary;

  /// Most recent failure, if any.
  final Failure? failure;

  /// Returns a copy with overridden fields.
  GroupDetailState copyWith({
    GroupDetailStatus? status,
    Group? group,
    List<Expense>? expenses,
    GroupSettlementSummary? settlementSummary,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return GroupDetailState(
      status: status ?? this.status,
      group: group ?? this.group,
      expenses: expenses ?? this.expenses,
      settlementSummary: settlementSummary ?? this.settlementSummary,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [
    status,
    group,
    expenses,
    settlementSummary,
    failure,
  ];
}
