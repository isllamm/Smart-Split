// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_outbox_dao.dart';

// ignore_for_file: type=lint
mixin _$SyncOutboxDaoMixin on DatabaseAccessor<AppDatabase> {
  $SyncOutboxTableTable get syncOutboxTable => attachedDatabase.syncOutboxTable;
  $SyncMetadataTableTable get syncMetadataTable =>
      attachedDatabase.syncMetadataTable;
  $GroupsTableTable get groupsTable => attachedDatabase.groupsTable;
  $GroupMembersTableTable get groupMembersTable =>
      attachedDatabase.groupMembersTable;
  $ExpensesTableTable get expensesTable => attachedDatabase.expensesTable;
  $SettlementsTableTable get settlementsTable =>
      attachedDatabase.settlementsTable;
  SyncOutboxDaoManager get managers => SyncOutboxDaoManager(this);
}

class SyncOutboxDaoManager {
  final _$SyncOutboxDaoMixin _db;
  SyncOutboxDaoManager(this._db);
  $$SyncOutboxTableTableTableManager get syncOutboxTable =>
      $$SyncOutboxTableTableTableManager(
        _db.attachedDatabase,
        _db.syncOutboxTable,
      );
  $$SyncMetadataTableTableTableManager get syncMetadataTable =>
      $$SyncMetadataTableTableTableManager(
        _db.attachedDatabase,
        _db.syncMetadataTable,
      );
  $$GroupsTableTableTableManager get groupsTable =>
      $$GroupsTableTableTableManager(_db.attachedDatabase, _db.groupsTable);
  $$GroupMembersTableTableTableManager get groupMembersTable =>
      $$GroupMembersTableTableTableManager(
        _db.attachedDatabase,
        _db.groupMembersTable,
      );
  $$ExpensesTableTableTableManager get expensesTable =>
      $$ExpensesTableTableTableManager(_db.attachedDatabase, _db.expensesTable);
  $$SettlementsTableTableTableManager get settlementsTable =>
      $$SettlementsTableTableTableManager(
        _db.attachedDatabase,
        _db.settlementsTable,
      );
}
