// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settlements_dao.dart';

// ignore_for_file: type=lint
mixin _$SettlementsDaoMixin on DatabaseAccessor<AppDatabase> {
  $GroupsTableTable get groupsTable => attachedDatabase.groupsTable;
  $GroupMembersTableTable get groupMembersTable =>
      attachedDatabase.groupMembersTable;
  $SettlementsTableTable get settlementsTable =>
      attachedDatabase.settlementsTable;
  $SyncOutboxTableTable get syncOutboxTable => attachedDatabase.syncOutboxTable;
  SettlementsDaoManager get managers => SettlementsDaoManager(this);
}

class SettlementsDaoManager {
  final _$SettlementsDaoMixin _db;
  SettlementsDaoManager(this._db);
  $$GroupsTableTableTableManager get groupsTable =>
      $$GroupsTableTableTableManager(_db.attachedDatabase, _db.groupsTable);
  $$GroupMembersTableTableTableManager get groupMembersTable =>
      $$GroupMembersTableTableTableManager(
        _db.attachedDatabase,
        _db.groupMembersTable,
      );
  $$SettlementsTableTableTableManager get settlementsTable =>
      $$SettlementsTableTableTableManager(
        _db.attachedDatabase,
        _db.settlementsTable,
      );
  $$SyncOutboxTableTableTableManager get syncOutboxTable =>
      $$SyncOutboxTableTableTableManager(
        _db.attachedDatabase,
        _db.syncOutboxTable,
      );
}
