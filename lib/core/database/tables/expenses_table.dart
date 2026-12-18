import 'package:drift/drift.dart';
import 'package:smart_split/core/database/tables/group_members_table.dart';
import 'package:smart_split/core/database/tables/groups_table.dart';

/// Drift table storing group expenses with integer minor-unit totals.
class ExpensesTable extends Table {
  @override
  String get tableName => 'expenses';

  /// Client-generated UUID v4 primary key.
  TextColumn get id => text()();

  /// Foreign key referencing [GroupsTable.id].
  TextColumn get groupId => text().references(GroupsTable, #id)();

  /// Expense title or description.
  TextColumn get title => text()();

  /// Optional merchant/restaurant name extracted by AI or entered manually.
  TextColumn get merchantName => text().nullable()();

  /// Category enum name (`food`, `accommodation`, `transport`, etc.).
  TextColumn get category => text()();

  /// Foreign key referencing [GroupMembersTable.id] of the payer.
  TextColumn get paidByMemberId => text().references(GroupMembersTable, #id)();

  /// Grand total in integer minor units.
  IntColumn get totalMinorUnits => integer()();

  /// Pre-tax subtotal in integer minor units.
  IntColumn get subtotalMinorUnits => integer()();

  /// Tax amount in integer minor units.
  IntColumn get taxMinorUnits => integer().withDefault(const Constant(0))();

  /// Service charge in integer minor units.
  IntColumn get serviceMinorUnits => integer().withDefault(const Constant(0))();

  /// Discount amount in integer minor units.
  IntColumn get discountMinorUnits =>
      integer().withDefault(const Constant(0))();

  /// ISO 4217 currency code.
  TextColumn get currencyCode => text()();

  /// Split strategy enum name (`equal`, `exact`, `percentage`, `itemized`).
  TextColumn get splitType => text()();

  /// Optional local path or storage path to the receipt image.
  TextColumn get receiptImagePath => text().nullable()();

  /// UTC timestamp when the expense occurred.
  DateTimeColumn get incurredAt => dateTime()();

  /// UTC last modification timestamp.
  DateTimeColumn get updatedAt => dateTime()();

  /// UTC soft-deletion timestamp (`null` when active).
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// Local synchronization state (`pending` | `synced` | `failed`).
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
