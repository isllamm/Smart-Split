import 'package:drift/drift.dart';

/// Drift table storing pending local mutations queued for cloud sync.
class SyncOutboxTable extends Table {
  @override
  String get tableName => 'sync_outbox';

  /// Client-generated UUID v4 primary key.
  TextColumn get id => text()();

  /// Entity table name (`groups`, `group_members`, `expenses`, `settlements`).
  TextColumn get entityType => text()();

  /// Primary key of the mutated entity.
  TextColumn get entityId => text()();

  /// Sync operation (`upsert` | `delete`).
  TextColumn get operation => text()();

  /// Serialized JSON payload for idempotent push.
  TextColumn get payloadJson => text()();

  /// Client-generated idempotency key.
  TextColumn get idempotencyKey => text()();

  /// Number of failed sync attempts.
  IntColumn get retryCount => integer().withDefault(const Constant(0))();

  /// Most recent sync error message, if any.
  TextColumn get lastError => text().nullable()();

  /// UTC enqueue timestamp.
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
