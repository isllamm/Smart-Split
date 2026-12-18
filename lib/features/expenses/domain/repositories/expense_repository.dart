import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/expenses/domain/entities/add_expense_draft.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';

/// Domain repository contract for managing group expenses.
abstract interface class ExpenseRepository {
  /// Watches all active expenses (with splits & items) in [groupId].
  Stream<List<Expense>> watchGroupExpenses(String groupId);

  /// Watches all active expenses across every active group.
  Stream<List<Expense>> watchAllActiveExpenses();

  /// Persists a validated [draft] expense along with its splits, items, and
  /// `sync_outbox` entry inside an atomic transaction.
  Future<Result<Expense>> addExpense(AddExpenseDraft draft);

  /// Soft-deletes an expense by [expenseId] and queues sync deletion.
  Future<Result<void>> softDeleteExpense(String expenseId);
}
