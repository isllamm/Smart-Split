import 'package:drift/drift.dart';

/// Drift table storing expense splitting groups.
class GroupsTable extends Table {
  @override
  String get tableName => 'groups';

  /// Client-generated UUID v4 primary key.
  TextColumn get id => text()();

  /// Human-readable group name.
  TextColumn get name => text()();

  /// ISO 4217 currency code (e.g. `EGP`, `USD`).
  TextColumn get currencyCode => text()();

  /// Shareable invite code for joining the group.
  TextColumn get inviteCode => text()();

  /// Optional authenticated creator user ID (`null` in local guest mode).
  TextColumn get createdByUserId => text().nullable()();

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
