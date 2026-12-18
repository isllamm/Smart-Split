import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/repositories/expense_repository.dart';

/// Watches all active expenses belonging to a specific group.
final class WatchGroupExpensesUseCase {
  /// Creates a [WatchGroupExpensesUseCase].
  const new(this._repository);

  final ExpenseRepository _repository;

  /// Returns a reactive stream of [Expense] lists for [groupId].
  Stream<List<Expense>> call(String groupId) =>
      _repository.watchGroupExpenses(groupId);
}
