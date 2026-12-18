import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/expenses/domain/entities/add_expense_draft.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/expenses/domain/repositories/expense_repository.dart';
import 'package:smart_split/features/expenses/domain/strategies/split_strategy.dart';

/// Input parameters for [AddManualExpenseUseCase].
final class AddManualExpenseParams extends Equatable {
  /// Creates [AddManualExpenseParams].
  const new({
    required this.groupId,
    required this.title,
    required this.category,
    required this.paidByMemberId,
    required this.totalAmount,
    required this.splitType,
    required this.participants,
    this.incurredAt,
  });

  /// Target group ID.
  final String groupId;

  /// Expense title.
  final String title;

  /// Expense category.
  final ExpenseCategory category;

  /// Payer member ID.
  final String paidByMemberId;

  /// Total amount paid.
  final Money totalAmount;

  /// Selected split strategy mode.
  final ExpenseSplitType splitType;

  /// Participant inputs matching [splitType].
  final List<SplitParticipantInput> participants;

  /// Optional occurrence date (defaults to UTC now).
  final DateTime? incurredAt;

  @override
  List<Object?> get props => [
    groupId,
    title,
    category,
    paidByMemberId,
    totalAmount,
    splitType,
    participants,
    incurredAt,
  ];
}

/// Validates manual expense input, computes exact split allocations via the
/// matching [SplitStrategy], and persists atomically via [ExpenseRepository].
class AddManualExpenseUseCase
    implements UseCase<Expense, AddManualExpenseParams> {
  /// Creates an [AddManualExpenseUseCase].
  const new({
    required this._repository,
    required this._equalStrategy,
    required this._exactStrategy,
    required this._percentageStrategy,
  });

  final ExpenseRepository _repository;
  final EqualSplitStrategy _equalStrategy;
  final ExactAmountSplitStrategy _exactStrategy;
  final PercentageSplitStrategy _percentageStrategy;

  @override
  Future<Result<Expense>> call(AddManualExpenseParams params) {
    final trimmedTitle = params.title.trim();
    if (trimmedTitle.isEmpty) {
      return Future.syncValue(
        const Err(
          ValidationFailure(
            'Expense title cannot be empty.',
            code: 'empty_expense_title',
          ),
        ),
      );
    }
    if (!params.totalAmount.isPositive) {
      return Future.syncValue(
        const Err(
          ValidationFailure(
            'Expense amount must be greater than zero.',
            code: 'non_positive_amount',
          ),
        ),
      );
    }

    final strategy = switch (params.splitType) {
      ExpenseSplitType.equal => _equalStrategy,
      ExpenseSplitType.exact => _exactStrategy,
      ExpenseSplitType.percentage => _percentageStrategy,
      ExpenseSplitType.itemized => _equalStrategy,
    };

    final splitResult = strategy.calculate(
      totalAmount: params.totalAmount,
      participants: params.participants,
    );

    return switch (splitResult) {
      Err<List<ExpenseSplitAllocation>>(:final failure) => Future.syncValue(
        Err(failure),
      ),
      Success<List<ExpenseSplitAllocation>>(:final value) =>
        _repository.addExpense(
          AddExpenseDraft(
            groupId: params.groupId,
            title: trimmedTitle,
            category: params.category,
            paidByMemberId: params.paidByMemberId,
            totalAmount: params.totalAmount,
            subtotalAmount: params.totalAmount,
            taxAmount: Money.zero(params.totalAmount.currency),
            serviceAmount: Money.zero(params.totalAmount.currency),
            discountAmount: Money.zero(params.totalAmount.currency),
            splitType: params.splitType,
            splits: value,
            incurredAt: params.incurredAt,
          ),
        ),
    };
  }
}
