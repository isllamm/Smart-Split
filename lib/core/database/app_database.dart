import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:smart_split/core/database/daos/expenses_dao.dart';
import 'package:smart_split/core/database/daos/groups_dao.dart';
import 'package:smart_split/core/database/daos/settlements_dao.dart';
import 'package:smart_split/core/database/daos/sync_outbox_dao.dart';
import 'package:smart_split/core/database/tables/expense_items_table.dart';
import 'package:smart_split/core/database/tables/expense_splits_table.dart';
import 'package:smart_split/core/database/tables/expenses_table.dart';
import 'package:smart_split/core/database/tables/group_members_table.dart';
import 'package:smart_split/core/database/tables/groups_table.dart';
import 'package:smart_split/core/database/tables/settlements_table.dart';
import 'package:smart_split/core/database/tables/sync_outbox_table.dart';

part 'app_database.g.dart';

/// Offline-first SQLite database serving as the single source of truth (SSOT)
/// for groups, members, expenses, splits, settlements, and sync outbox entries.
@DriftDatabase(
  tables: [
    GroupsTable,
    GroupMembersTable,
    ExpensesTable,
    ExpenseItemsTable,
    ExpenseSplitsTable,
    SettlementsTable,
    SyncOutboxTable,
  ],
  daos: [GroupsDao, ExpensesDao, SettlementsDao, SyncOutboxDao],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the persistent production database in the application documents
  /// directory.
  new open() : super(_openConnection());

  /// Opens a database backed by a custom [QueryExecutor] (e.g. in-memory for
  /// unit and widget tests).
  new forTesting(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'smart_split.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
