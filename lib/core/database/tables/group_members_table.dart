import 'package:drift/drift.dart';
import 'package:smart_split/core/database/tables/groups_table.dart';

/// Drift table storing members belonging to a [GroupsTable] row.
class GroupMembersTable extends Table {
  @override
  String get tableName => 'group_members';

  /// Client-generated UUID v4 primary key.
  TextColumn get id => text()();

  /// Foreign key referencing [GroupsTable.id].
  TextColumn get groupId => text().references(GroupsTable, #id)();

  /// Optional linked Supabase auth user ID.
  TextColumn get userId => text().nullable()();

  /// Member display name.
  TextColumn get displayName => text()();

  /// Hex color string used for the member avatar badge (e.g. `#059669`).
  TextColumn get avatarColorHex => text()();

  /// Whether this member represents the local device user.
  BoolColumn get isCurrentUser =>
      boolean().withDefault(const Constant(false))();

  /// UTC creation timestamp.
  DateTimeColumn get createdAt => dateTime()();

  /// UTC last modification timestamp.
  DateTimeColumn get updatedAt => dateTime()();

  /// UTC soft-deletion timestamp (`null` when active).
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// Local synchronization state (`pending` | `synced` | `failed`).
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
