import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/expenses/domain/repositories/expense_repository.dart';

/// Soft-deletes an expense and enqueues its deletion for sync.
final class SoftDeleteExpenseUseCase implements UseCase<void, String> {
  /// Creates a [SoftDeleteExpenseUseCase].
  const new(this._repository);

  final ExpenseRepository _repository;

  @override
  Future<Result<void>> call(String expenseId) =>
      _repository.softDeleteExpense(expenseId);
}
