import 'package:drift/drift.dart';
import 'package:smart_split/core/database/tables/expenses_table.dart';

/// Drift table storing itemized receipt line items attached to [ExpensesTable].
class ExpenseItemsTable extends Table {
  @override
  String get tableName => 'expense_items';

  /// Client-generated UUID v4 primary key.
  TextColumn get id => text()();

  /// Foreign key referencing [ExpensesTable.id].
  TextColumn get expenseId => text().references(ExpensesTable, #id)();

  /// Line item name.
  TextColumn get name => text()();

  /// Line item quantity.
  IntColumn get quantity => integer().withDefault(const Constant(1))();

  /// Unit price in integer minor units.
  IntColumn get unitPriceMinorUnits => integer()();

  /// Line total price in integer minor units.
  IntColumn get totalPriceMinorUnits => integer()();

  /// JSON-encoded array of assigned `GroupMembersTable.id` strings.
  TextColumn get assignedMemberIdsJson => text()();

  /// UTC last modification timestamp.
  DateTimeColumn get updatedAt => dateTime()();

  /// UTC soft-deletion timestamp (`null` when active).
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
