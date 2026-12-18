import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';

/// Aggregated dashboard summary for a single [Group].
final class GroupSummary extends Equatable {
  /// Creates a [GroupSummary].
  const new({
    required this.group,
    required this.expenseCount,
    required this.currentUserNetBalance,
    required this.totalSpent,
  });

  /// Underlying group entity and its members.
  final Group group;

  /// Number of active expenses recorded in [group].
  final int expenseCount;

  /// Current user's net position (`> 0` owed to user, `< 0` user owes).
  final Money currentUserNetBalance;

  /// Total active expenditure inside [group].
  final Money totalSpent;

  @override
  List<Object?> get props => [
    group,
    expenseCount,
    currentUserNetBalance,
    totalSpent,
  ];
}

/// Complete dashboard snapshot combining per-group summaries and cross-group
/// net totals in the primary currency.
final class DashboardOverview extends Equatable {
  /// Creates a [DashboardOverview].
  const new({
    required this.summaries,
    required this.totalOwedToUser,
    required this.totalUserOwes,
    required this.netBalance,
  });

  /// Active group summaries ordered by recency.
  final List<GroupSummary> summaries;

  /// Sum of positive group balances owed to the current user.
  final Money totalOwedToUser;

  /// Sum of negative group balances owed by the current user (stored >= 0).
  final Money totalUserOwes;

  /// Net balance (`totalOwedToUser - totalUserOwes`).
  final Money netBalance;

  @override
  List<Object?> get props => [
    summaries,
    totalOwedToUser,
    totalUserOwes,
    netBalance,
  ];
}
