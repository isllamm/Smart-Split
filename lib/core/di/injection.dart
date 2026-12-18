import 'package:get_it/get_it.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/database/daos/expenses_dao.dart';
import 'package:smart_split/core/database/daos/groups_dao.dart';
import 'package:smart_split/core/database/daos/settlements_dao.dart';
import 'package:smart_split/core/database/daos/sync_outbox_dao.dart';
import 'package:smart_split/core/l10n/locale_cubit.dart';
import 'package:smart_split/core/router/app_router.dart';
import 'package:smart_split/core/theme/theme_cubit.dart';
import 'package:smart_split/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:smart_split/features/expenses/domain/repositories/expense_repository.dart';
import 'package:smart_split/features/expenses/domain/strategies/split_strategy.dart';
import 'package:smart_split/features/expenses/domain/usecases/add_manual_expense_use_case.dart';
import 'package:smart_split/features/expenses/domain/usecases/soft_delete_expense_use_case.dart';
import 'package:smart_split/features/expenses/domain/usecases/watch_group_expenses_use_case.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_bloc.dart';
import 'package:smart_split/features/groups/data/repositories/group_repository_impl.dart';
import 'package:smart_split/features/groups/data/seed/demo_data_seeder.dart';
import 'package:smart_split/features/groups/domain/repositories/group_repository.dart';
import 'package:smart_split/features/groups/domain/usecases/add_group_member_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/create_group_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/soft_delete_group_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/watch_dashboard_summaries_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/watch_group_by_id_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/watch_groups_use_case.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_bloc.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_bloc.dart';
import 'package:smart_split/features/groups/presentation/cubit/group_filter_cubit.dart';
import 'package:smart_split/features/settlement/data/repositories/settlement_repository_impl.dart';
import 'package:smart_split/features/settlement/domain/repositories/settlement_repository.dart';
import 'package:smart_split/features/settlement/domain/services/balance_calculator.dart';
import 'package:smart_split/features/settlement/domain/services/debt_simplifier.dart';
import 'package:smart_split/features/settlement/domain/usecases/record_settlement_use_case.dart';
import 'package:smart_split/features/settlement/domain/usecases/simplify_group_debts_use_case.dart';
import 'package:smart_split/features/settlement/domain/usecases/watch_group_settlement_summary_use_case.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_bloc.dart';
import 'package:uuid/uuid.dart';

/// Global service locator instance.
final GetIt sl = GetIt.instance;

/// Registers Phase 1 & Phase 2 dependencies, Drift SSOT database, DAOs,
/// repositories, use cases, BLoCs, Cubits, and router.
Future<void> configureDependencies({AppDatabase? database}) async {
  if (sl.isRegistered<AppRouter>()) {
    return;
  }

  sl
    // Global singletons
    ..registerLazySingleton<ThemeCubit>(ThemeCubit.new)
    ..registerLazySingleton<LocaleCubit>(LocaleCubit.new)
    ..registerLazySingleton<Uuid>(Uuid.new)
    ..registerLazySingleton<AppDatabase>(
      () => database ?? AppDatabase.open(),
      dispose: (db) => db.close(),
    )
    // DAOs
    ..registerLazySingleton<GroupsDao>(() => sl<AppDatabase>().groupsDao)
    ..registerLazySingleton<ExpensesDao>(() => sl<AppDatabase>().expensesDao)
    ..registerLazySingleton<SettlementsDao>(
      () => sl<AppDatabase>().settlementsDao,
    )
    ..registerLazySingleton<SyncOutboxDao>(
      () => sl<AppDatabase>().syncOutboxDao,
    )
    // Domain Services & Strategies
    ..registerLazySingleton<BalanceCalculator>(BalanceCalculator.new)
    ..registerLazySingleton<DebtSimplifier>(DebtSimplifier.new)
    ..registerLazySingleton<EqualSplitStrategy>(EqualSplitStrategy.new)
    ..registerLazySingleton<ExactAmountSplitStrategy>(
      ExactAmountSplitStrategy.new,
    )
    ..registerLazySingleton<PercentageSplitStrategy>(
      PercentageSplitStrategy.new,
    )
    ..registerLazySingleton<ItemizedReceiptSplitStrategy>(
      ItemizedReceiptSplitStrategy.new,
    )
    // Repositories
    ..registerLazySingleton<GroupRepository>(
      () => GroupRepositoryImpl(groupsDao: sl<GroupsDao>(), uuid: sl<Uuid>()),
    )
    ..registerLazySingleton<ExpenseRepository>(
      () => ExpenseRepositoryImpl(
        expensesDao: sl<ExpensesDao>(),
        uuid: sl<Uuid>(),
      ),
    )
    ..registerLazySingleton<SettlementRepository>(
      () => SettlementRepositoryImpl(
        settlementsDao: sl<SettlementsDao>(),
        uuid: sl<Uuid>(),
      ),
    )
    // UseCases
    ..registerLazySingleton<WatchGroupsUseCase>(
      () => WatchGroupsUseCase(sl<GroupRepository>()),
    )
    ..registerLazySingleton<WatchGroupByIdUseCase>(
      () => WatchGroupByIdUseCase(sl<GroupRepository>()),
    )
    ..registerLazySingleton<CreateGroupUseCase>(
      () => CreateGroupUseCase(sl<GroupRepository>()),
    )
    ..registerLazySingleton<AddGroupMemberUseCase>(
      () => AddGroupMemberUseCase(sl<GroupRepository>()),
    )
    ..registerLazySingleton<SoftDeleteGroupUseCase>(
      () => SoftDeleteGroupUseCase(sl<GroupRepository>()),
    )
    ..registerLazySingleton<WatchGroupExpensesUseCase>(
      () => WatchGroupExpensesUseCase(sl<ExpenseRepository>()),
    )
    ..registerLazySingleton<AddManualExpenseUseCase>(
      () => AddManualExpenseUseCase(
        repository: sl<ExpenseRepository>(),
        equalStrategy: sl<EqualSplitStrategy>(),
        exactStrategy: sl<ExactAmountSplitStrategy>(),
        percentageStrategy: sl<PercentageSplitStrategy>(),
      ),
    )
    ..registerLazySingleton<SoftDeleteExpenseUseCase>(
      () => SoftDeleteExpenseUseCase(sl<ExpenseRepository>()),
    )
    ..registerLazySingleton<SimplifyGroupDebtsUseCase>(
      () => SimplifyGroupDebtsUseCase(sl<DebtSimplifier>()),
    )
    ..registerLazySingleton<RecordSettlementUseCase>(
      () => RecordSettlementUseCase(sl<SettlementRepository>()),
    )
    ..registerLazySingleton<WatchGroupSettlementSummaryUseCase>(
      () => WatchGroupSettlementSummaryUseCase(
        groupRepository: sl<GroupRepository>(),
        expenseRepository: sl<ExpenseRepository>(),
        settlementRepository: sl<SettlementRepository>(),
        balanceCalculator: sl<BalanceCalculator>(),
        debtSimplifier: sl<DebtSimplifier>(),
      ),
    )
    ..registerLazySingleton<WatchDashboardSummariesUseCase>(
      () => WatchDashboardSummariesUseCase(
        groupRepository: sl<GroupRepository>(),
        expenseRepository: sl<ExpenseRepository>(),
        settlementRepository: sl<SettlementRepository>(),
        balanceCalculator: sl<BalanceCalculator>(),
      ),
    )
    ..registerLazySingleton<DemoDataSeeder>(
      () => DemoDataSeeder(
        createGroupUseCase: sl<CreateGroupUseCase>(),
        addManualExpenseUseCase: sl<AddManualExpenseUseCase>(),
      ),
    )
    // Screen-scoped BLoCs & Cubits (Factory)
    ..registerFactory<GroupsListBloc>(
      () => GroupsListBloc(
        watchDashboardSummaries: sl<WatchDashboardSummariesUseCase>(),
        createGroup: sl<CreateGroupUseCase>(),
        softDeleteGroup: sl<SoftDeleteGroupUseCase>(),
        demoDataSeeder: sl<DemoDataSeeder>(),
        syncOutboxDao: sl<SyncOutboxDao>(),
      ),
    )
    ..registerFactory<GroupDetailBloc>(
      () => GroupDetailBloc(
        watchGroupExpenses: sl<WatchGroupExpensesUseCase>(),
        watchSettlementSummary: sl<WatchGroupSettlementSummaryUseCase>(),
        addGroupMember: sl<AddGroupMemberUseCase>(),
        softDeleteExpense: sl<SoftDeleteExpenseUseCase>(),
      ),
    )
    ..registerFactory<GroupFilterCubit>(GroupFilterCubit.new)
    ..registerFactory<AddExpenseBloc>(
      () => AddExpenseBloc(addManualExpense: sl<AddManualExpenseUseCase>()),
    )
    ..registerFactory<SettlementBloc>(
      () => SettlementBloc(
        watchSettlementSummary: sl<WatchGroupSettlementSummaryUseCase>(),
        recordSettlement: sl<RecordSettlementUseCase>(),
      ),
    )
    ..registerLazySingleton<AppRouter>(AppRouter.new);
}
