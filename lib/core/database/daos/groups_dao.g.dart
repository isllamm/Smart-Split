// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'groups_dao.dart';

// ignore_for_file: type=lint
mixin _$GroupsDaoMixin on DatabaseAccessor<AppDatabase> {
  $GroupsTableTable get groupsTable => attachedDatabase.groupsTable;
  $GroupMembersTableTable get groupMembersTable =>
      attachedDatabase.groupMembersTable;
  $ExpensesTableTable get expensesTable => attachedDatabase.expensesTable;
  $ExpenseSplitsTableTable get expenseSplitsTable =>
      attachedDatabase.expenseSplitsTable;
  $SettlementsTableTable get settlementsTable =>
      attachedDatabase.settlementsTable;
  $SyncOutboxTableTable get syncOutboxTable => attachedDatabase.syncOutboxTable;
  GroupsDaoManager get managers => GroupsDaoManager(this);
}

class GroupsDaoManager {
  final _$GroupsDaoMixin _db;
  GroupsDaoManager(this._db);
  $$GroupsTableTableTableManager get groupsTable =>
      $$GroupsTableTableTableManager(_db.attachedDatabase, _db.groupsTable);
  $$GroupMembersTableTableTableManager get groupMembersTable =>
      $$GroupMembersTableTableTableManager(
        _db.attachedDatabase,
        _db.groupMembersTable,
      );
  $$ExpensesTableTableTableManager get expensesTable =>
      $$ExpensesTableTableTableManager(_db.attachedDatabase, _db.expensesTable);
  $$ExpenseSplitsTableTableTableManager get expenseSplitsTable =>
      $$ExpenseSplitsTableTableTableManager(
        _db.attachedDatabase,
        _db.expenseSplitsTable,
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
