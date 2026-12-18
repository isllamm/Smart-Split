import 'package:drift/drift.dart';
import 'package:smart_split/core/database/tables/expenses_table.dart';
import 'package:smart_split/core/database/tables/group_members_table.dart';

/// Drift table storing per-member owed allocations for each [ExpensesTable].
class ExpenseSplitsTable extends Table {
  @override
  String get tableName => 'expense_splits';

  /// Client-generated UUID v4 primary key.
  TextColumn get id => text()();

  /// Foreign key referencing [ExpensesTable.id].
  TextColumn get expenseId => text().references(ExpensesTable, #id)();

  /// Foreign key referencing [GroupMembersTable.id].
  TextColumn get memberId => text().references(GroupMembersTable, #id)();

  /// Allocated owed share in integer minor units.
  IntColumn get owedMinorUnits => integer()();

  /// UTC last modification timestamp.
  DateTimeColumn get updatedAt => dateTime()();

  /// UTC soft-deletion timestamp (`null` when active).
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
