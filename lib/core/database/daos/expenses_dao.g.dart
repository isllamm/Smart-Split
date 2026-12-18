// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expenses_dao.dart';

// ignore_for_file: type=lint
mixin _$ExpensesDaoMixin on DatabaseAccessor<AppDatabase> {
  $GroupsTableTable get groupsTable => attachedDatabase.groupsTable;
  $GroupMembersTableTable get groupMembersTable =>
      attachedDatabase.groupMembersTable;
  $ExpensesTableTable get expensesTable => attachedDatabase.expensesTable;
  $ExpenseItemsTableTable get expenseItemsTable =>
      attachedDatabase.expenseItemsTable;
  $ExpenseSplitsTableTable get expenseSplitsTable =>
      attachedDatabase.expenseSplitsTable;
  $SyncOutboxTableTable get syncOutboxTable => attachedDatabase.syncOutboxTable;
  ExpensesDaoManager get managers => ExpensesDaoManager(this);
}

class ExpensesDaoManager {
  final _$ExpensesDaoMixin _db;
  ExpensesDaoManager(this._db);
  $$GroupsTableTableTableManager get groupsTable =>
      $$GroupsTableTableTableManager(_db.attachedDatabase, _db.groupsTable);
  $$GroupMembersTableTableTableManager get groupMembersTable =>
      $$GroupMembersTableTableTableManager(
        _db.attachedDatabase,
        _db.groupMembersTable,
      );
  $$ExpensesTableTableTableManager get expensesTable =>
      $$ExpensesTableTableTableManager(_db.attachedDatabase, _db.expensesTable);
  $$ExpenseItemsTableTableTableManager get expenseItemsTable =>
      $$ExpenseItemsTableTableTableManager(
        _db.attachedDatabase,
        _db.expenseItemsTable,
      );
  $$ExpenseSplitsTableTableTableManager get expenseSplitsTable =>
      $$ExpenseSplitsTableTableTableManager(
        _db.attachedDatabase,
        _db.expenseSplitsTable,
      );
  $$SyncOutboxTableTableTableManager get syncOutboxTable =>
      $$SyncOutboxTableTableTableManager(
        _db.attachedDatabase,
        _db.syncOutboxTable,
      );
}
