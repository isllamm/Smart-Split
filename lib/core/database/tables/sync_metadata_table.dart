import 'package:drift/drift.dart';

/// Drift table storing lightweight key-value sync cursors and metadata.
class SyncMetadataTable extends Table {
  @override
  String get tableName => 'sync_metadata';

  /// Metadata key (e.g. `last_synced_at`).
  TextColumn get key => text()();

  /// Serialized metadata value.
  TextColumn get value => text()();

  /// UTC timestamp when this entry was last updated.
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
