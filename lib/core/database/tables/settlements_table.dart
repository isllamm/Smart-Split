import 'package:drift/drift.dart';
import 'package:smart_split/core/database/tables/group_members_table.dart';
import 'package:smart_split/core/database/tables/groups_table.dart';

/// Drift table storing recorded debt settlements between group members.
class SettlementsTable extends Table {
  @override
  String get tableName => 'settlements';

  /// Client-generated UUID v4 primary key.
  TextColumn get id => text()();

  /// Foreign key referencing [GroupsTable.id].
  TextColumn get groupId => text().references(GroupsTable, #id)();

  /// Foreign key referencing [GroupMembersTable.id] of the sender.
  @ReferenceName('sentSettlements')
  TextColumn get fromMemberId => text().references(GroupMembersTable, #id)();

  /// Foreign key referencing [GroupMembersTable.id] of the recipient.
  @ReferenceName('receivedSettlements')
  TextColumn get toMemberId => text().references(GroupMembersTable, #id)();

  /// Settled transfer amount in integer minor units.
  IntColumn get amountMinorUnits => integer()();

  /// ISO 4217 currency code.
  TextColumn get currencyCode => text()();

  /// UTC timestamp when the settlement was recorded.
  DateTimeColumn get settledAt => dateTime()();

  /// UTC last modification timestamp.
  DateTimeColumn get updatedAt => dateTime()();

  /// UTC soft-deletion timestamp (`null` when active).
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// Local synchronization state (`pending` | `synced` | `failed`).
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
