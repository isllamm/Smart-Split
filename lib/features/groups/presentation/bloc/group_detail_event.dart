import 'package:equatable/equatable.dart';

/// Base sealed event hierarchy for `GroupDetailBloc`.
sealed class GroupDetailEvent extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Starts watching a specific group's details, expenses, and balances.
final class GroupDetailStarted extends GroupDetailEvent {
  /// Creates a [GroupDetailStarted] event.
  const new(this.groupId);

  /// Target group UUID.
  final String groupId;

  @override
  List<Object?> get props => [groupId];
}

/// Adds a new participant member to the active group.
final class GroupMemberAdded extends GroupDetailEvent {
  /// Creates a [GroupMemberAdded] event.
  const new({required this.groupId, required this.displayName});

  /// Target group UUID.
  final String groupId;

  /// New member's display name.
  final String displayName;

  @override
  List<Object?> get props => [groupId, displayName];
}

/// Soft-deletes an expense from the active group.
final class GroupExpenseSoftDeleted extends GroupDetailEvent {
  /// Creates a [GroupExpenseSoftDeleted] event.
  const new(this.expenseId);

  /// Expense UUID to soft-delete.
  final String expenseId;

  @override
  List<Object?> get props => [expenseId];
}
