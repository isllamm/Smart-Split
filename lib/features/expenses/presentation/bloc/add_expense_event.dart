import 'package:equatable/equatable.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';

/// Base sealed event hierarchy for `AddExpenseBloc`.
sealed class AddExpenseEvent extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Initializes form defaults from the target [group].
final class AddExpenseInitialized extends AddExpenseEvent {
  /// Creates an [AddExpenseInitialized] event.
  const new(this.group);

  /// Target group.
  final Group group;

  @override
  List<Object?> get props => [group];
}

/// Updates the expense title field.
final class AddExpenseTitleChanged extends AddExpenseEvent {
  /// Creates an [AddExpenseTitleChanged] event.
  const new(this.title);

  /// Updated title string.
  final String title;

  @override
  List<Object?> get props => [title];
}

/// Updates the raw major-unit amount text field.
final class AddExpenseAmountChanged extends AddExpenseEvent {
  /// Creates an [AddExpenseAmountChanged] event.
  const new(this.amountText);

  /// Raw numeric input string.
  final String amountText;

  @override
  List<Object?> get props => [amountText];
}

/// Updates the selected [ExpenseCategory].
final class AddExpenseCategoryChanged extends AddExpenseEvent {
  /// Creates an [AddExpenseCategoryChanged] event.
  const new(this.category);

  /// Selected category.
  final ExpenseCategory category;

  @override
  List<Object?> get props => [category];
}

/// Updates the paying member ID.
final class AddExpensePayerChanged extends AddExpenseEvent {
  /// Creates an [AddExpensePayerChanged] event.
  const new(this.memberId);

  /// Paying member ID.
  final String memberId;

  @override
  List<Object?> get props => [memberId];
}

/// Switches the active [ExpenseSplitType] (`equal`, `exact`, `percentage`).
final class AddExpenseSplitTypeChanged extends AddExpenseEvent {
  /// Creates an [AddExpenseSplitTypeChanged] event.
  const new(this.splitType);

  /// Selected split mode.
  final ExpenseSplitType splitType;

  @override
  List<Object?> get props => [splitType];
}

/// Toggles whether [memberId] participates in this expense.
final class AddExpenseParticipantToggled extends AddExpenseEvent {
  /// Creates an [AddExpenseParticipantToggled] event.
  const new(this.memberId);

  /// Member ID to include or exclude.
  final String memberId;

  @override
  List<Object?> get props => [memberId];
}

/// Updates a participant's custom exact amount or percentage input text.
final class AddExpenseMemberInputChanged extends AddExpenseEvent {
  /// Creates an [AddExpenseMemberInputChanged] event.
  const new({required this.memberId, required this.rawValue});

  /// Participant member ID.
  final String memberId;

  /// Raw numeric input text (major currency units or percentage `0..100`).
  final String rawValue;

  @override
  List<Object?> get props => [memberId, rawValue];
}

/// Validates and persists the manual expense atomically.
final class AddExpenseSubmitted extends AddExpenseEvent {
  /// Creates an [AddExpenseSubmitted] event.
  const new();
}
