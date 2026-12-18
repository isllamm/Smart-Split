import 'package:drift/drift.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/database/tables/expense_items_table.dart';
import 'package:smart_split/core/database/tables/expense_splits_table.dart';
import 'package:smart_split/core/database/tables/expenses_table.dart';
import 'package:smart_split/core/database/tables/sync_outbox_table.dart';

part 'expenses_dao.g.dart';

/// Data Access Object for expenses, line items, split allocations, and atomic
/// sync outbox writes.
@DriftAccessor(
  tables: [
    ExpensesTable,
    ExpenseItemsTable,
    ExpenseSplitsTable,
    SyncOutboxTable,
  ],
)
class ExpensesDao extends DatabaseAccessor<AppDatabase>
    with _$ExpensesDaoMixin {
  /// Creates an [ExpensesDao].
  new(super.attachedDatabase);

  /// Observes all active expenses in [groupId] ordered newest first.
  Stream<List<ExpensesTableData>> watchGroupExpenses(String groupId) {
    return (select(expensesTable)
          ..where((t) => t.groupId.equals(groupId) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.incurredAt)]))
        .watch();
  }

  /// Observes all active expenses across every group.
  Stream<List<ExpensesTableData>> watchAllActiveExpenses() {
    return (select(expensesTable)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.incurredAt)]))
        .watch();
  }

  /// Observes all active split rows for active expenses in [groupId].
  Stream<List<ExpenseSplitsTableData>> watchGroupExpenseSplits(String groupId) {
    final query =
        select(expenseSplitsTable).join([
          innerJoin(
            expensesTable,
            expensesTable.id.equalsExp(expenseSplitsTable.expenseId),
          ),
        ])..where(
          expensesTable.groupId.equals(groupId) &
              expensesTable.deletedAt.isNull() &
              expenseSplitsTable.deletedAt.isNull(),
        );
    return query.map((row) => row.readTable(expenseSplitsTable)).watch();
  }

  /// Observes all active split rows across every active expense.
  Stream<List<ExpenseSplitsTableData>> watchAllActiveSplits() {
    final query =
        select(expenseSplitsTable).join([
          innerJoin(
            expensesTable,
            expensesTable.id.equalsExp(expenseSplitsTable.expenseId),
          ),
        ])..where(
          expensesTable.deletedAt.isNull() &
              expenseSplitsTable.deletedAt.isNull(),
        );
    return query.map((row) => row.readTable(expenseSplitsTable)).watch();
  }

  /// Observes all active line items for active expenses in [groupId].
  Stream<List<ExpenseItemsTableData>> watchGroupExpenseItems(String groupId) {
    final query =
        select(expenseItemsTable).join([
          innerJoin(
            expensesTable,
            expensesTable.id.equalsExp(expenseItemsTable.expenseId),
          ),
        ])..where(
          expensesTable.groupId.equals(groupId) &
              expensesTable.deletedAt.isNull() &
              expenseItemsTable.deletedAt.isNull(),
        );
    return query.map((row) => row.readTable(expenseItemsTable)).watch();
  }

  /// Atomically inserts an [expense], its [splits], optional [items], and
  /// [outboxEntry].
  Future<void> insertExpenseWithSplitsAndOutbox({
    required ExpensesTableCompanion expense,
    required List<ExpenseSplitsTableCompanion> splits,
    required List<ExpenseItemsTableCompanion> items,
    required SyncOutboxTableCompanion outboxEntry,
  }) {
    return transaction(() async {
      await into(expensesTable).insert(expense);
      for (final split in splits) {
        await into(expenseSplitsTable).insert(split);
      }
      for (final item in items) {
        await into(expenseItemsTable).insert(item);
      }
      await into(syncOutboxTable).insert(outboxEntry);
    });
  }

  /// Atomically soft-deletes an expense along with its splits and items, and
  /// appends a delete [outboxEntry].
  Future<void> softDeleteExpenseWithOutbox({
    required String expenseId,
    required DateTime deletedAt,
    required SyncOutboxTableCompanion outboxEntry,
  }) {
    return transaction(() async {
      await (update(expensesTable)..where((t) => t.id.equals(expenseId))).write(
        ExpensesTableCompanion(
          deletedAt: Value(deletedAt),
          updatedAt: Value(deletedAt),
          syncStatus: const Value('pending'),
        ),
      );
      await (update(
            expenseSplitsTable,
          )..where((t) => t.expenseId.equals(expenseId) & t.deletedAt.isNull()))
          .write(
            ExpenseSplitsTableCompanion(
              deletedAt: Value(deletedAt),
              updatedAt: Value(deletedAt),
            ),
          );
      await (update(
            expenseItemsTable,
          )..where((t) => t.expenseId.equals(expenseId) & t.deletedAt.isNull()))
          .write(
            ExpenseItemsTableCompanion(
              deletedAt: Value(deletedAt),
              updatedAt: Value(deletedAt),
            ),
          );
      await into(syncOutboxTable).insert(outboxEntry);
    });
  }

  /// Returns an expense row by [id], including soft-deleted rows for LWW sync.
  Future<ExpensesTableData?> getExpenseRowById(String id) {
    return (select(
      expensesTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Atomically upserts a remote expense along with its splits and line items
  /// without adding an outbox entry.
  Future<void> upsertExpenseAggregateFromRemote({
    required ExpensesTableCompanion expense,
    required List<ExpenseSplitsTableCompanion> splits,
    required List<ExpenseItemsTableCompanion> items,
  }) {
    return transaction(() async {
      await into(expensesTable).insertOnConflictUpdate(expense);
      for (final split in splits) {
        await into(expenseSplitsTable).insertOnConflictUpdate(split);
      }
      for (final item in items) {
        await into(expenseItemsTable).insertOnConflictUpdate(item);
      }
    });
  }
}
