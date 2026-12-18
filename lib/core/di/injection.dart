import 'package:get_it/get_it.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/database/daos/expenses_dao.dart';
import 'package:smart_split/core/database/daos/groups_dao.dart';
import 'package:smart_split/core/database/daos/settlements_dao.dart';
import 'package:smart_split/core/database/daos/sync_outbox_dao.dart';
import 'package:smart_split/core/l10n/locale_cubit.dart';
import 'package:smart_split/core/network/connectivity_service.dart';
import 'package:smart_split/core/router/app_router.dart';
import 'package:smart_split/core/theme/theme_cubit.dart';
import 'package:smart_split/features/analytics/domain/usecases/compute_group_analytics_use_case.dart';
import 'package:smart_split/features/analytics/presentation/cubit/analytics_cubit.dart';
import 'package:smart_split/features/auth/data/datasources/supabase_auth_datasource.dart';
import 'package:smart_split/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:smart_split/features/auth/domain/repositories/auth_repository.dart';
import 'package:smart_split/features/auth/domain/usecases/link_guest_data_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/sign_in_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/sign_up_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/watch_auth_state_use_case.dart';
import 'package:smart_split/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:smart_split/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:smart_split/features/expenses/domain/repositories/expense_repository.dart';
import 'package:smart_split/features/expenses/domain/strategies/split_strategy.dart';
import 'package:smart_split/features/expenses/domain/usecases/add_manual_expense_use_case.dart';
import 'package:smart_split/features/expenses/domain/usecases/soft_delete_expense_use_case.dart';
import 'package:smart_split/features/expenses/domain/usecases/watch_group_expenses_use_case.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_bloc.dart';
import 'package:smart_split/features/export/data/datasources/export_file_sharer.dart';
import 'package:smart_split/features/export/data/datasources/settlement_pdf_generator.dart';
import 'package:smart_split/features/export/data/repositories/export_repository_impl.dart';
import 'package:smart_split/features/export/domain/repositories/export_repository.dart';
import 'package:smart_split/features/export/domain/usecases/generate_settlement_pdf_use_case.dart';
import 'package:smart_split/features/export/domain/usecases/share_export_file_use_case.dart';
import 'package:smart_split/features/export/presentation/cubit/export_summary_cubit.dart';
import 'package:smart_split/features/groups/data/repositories/group_repository_impl.dart';
import 'package:smart_split/features/groups/data/seed/demo_data_seeder.dart';
import 'package:smart_split/features/groups/domain/repositories/group_repository.dart';
import 'package:smart_split/features/groups/domain/usecases/add_group_member_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/create_group_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/join_group_by_invite_code_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/soft_delete_group_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/watch_dashboard_summaries_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/watch_group_by_id_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/watch_groups_use_case.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_bloc.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_bloc.dart';
import 'package:smart_split/features/groups/presentation/cubit/group_filter_cubit.dart';
import 'package:smart_split/features/groups/presentation/cubit/join_group_cubit.dart';
import 'package:smart_split/features/receipt_scanner/data/datasources/receipt_image_compressor.dart';
import 'package:smart_split/features/receipt_scanner/data/datasources/receipt_scanner_demo_fixture_datasource.dart';
import 'package:smart_split/features/receipt_scanner/data/datasources/receipt_scanner_remote_datasource.dart';
import 'package:smart_split/features/receipt_scanner/data/repositories/receipt_scanner_repository_impl.dart';
import 'package:smart_split/features/receipt_scanner/domain/repositories/receipt_scanner_repository.dart';
import 'package:smart_split/features/receipt_scanner/domain/usecases/commit_split_receipt_use_case.dart';
import 'package:smart_split/features/receipt_scanner/domain/usecases/load_sample_receipt_use_case.dart';
import 'package:smart_split/features/receipt_scanner/domain/usecases/parse_receipt_use_case.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/receipt_scanner_bloc.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_bloc.dart';
import 'package:smart_split/features/receipt_scanner/presentation/services/receipt_image_picker_service.dart';
import 'package:smart_split/features/settlement/data/repositories/settlement_repository_impl.dart';
import 'package:smart_split/features/settlement/domain/repositories/settlement_repository.dart';
import 'package:smart_split/features/settlement/domain/services/balance_calculator.dart';
import 'package:smart_split/features/settlement/domain/services/debt_simplifier.dart';
import 'package:smart_split/features/settlement/domain/usecases/record_settlement_use_case.dart';
import 'package:smart_split/features/settlement/domain/usecases/simplify_group_debts_use_case.dart';
import 'package:smart_split/features/settlement/domain/usecases/watch_group_settlement_summary_use_case.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_bloc.dart';
import 'package:smart_split/features/sync/data/datasources/remote_sync_datasource.dart';
import 'package:smart_split/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:smart_split/features/sync/domain/repositories/sync_repository.dart';
import 'package:smart_split/features/sync/domain/usecases/pull_deltas_use_case.dart';
import 'package:smart_split/features/sync/domain/usecases/sync_outbox_use_case.dart';
import 'package:smart_split/features/sync/domain/usecases/watch_pending_outbox_count_use_case.dart';
import 'package:smart_split/features/sync/domain/usecases/watch_realtime_changes_use_case.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// Global service locator instance.
final GetIt sl = GetIt.instance;

/// Registers Phase 1–4 dependencies, Drift SSOT database, optional Supabase
/// client, connectivity monitor, auth & sync engines, DAOs, repositories,
/// use cases, BLoCs, Cubits, and router.
Future<void> configureDependencies({
  AppDatabase? database,
  SupabaseClient? supabaseClient,
  ConnectivityService? connectivityService,
}) async {
  if (sl.isRegistered<AppRouter>()) {
    return;
  }

  sl
    // Global singletons
    ..registerLazySingleton<ThemeCubit>(ThemeCubit.new)
    ..registerLazySingleton<LocaleCubit>(LocaleCubit.new)
    ..registerLazySingleton<Uuid>(Uuid.new)
    ..registerLazySingleton<ConnectivityService>(
      () =>
          connectivityService ??
          (database != null
              ? const AlwaysOnlineConnectivityService()
              : ConnectivityPlusService()),
    )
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
    // Receipt Scanner Datasources, Repository & UseCases (Phase 3)
    ..registerLazySingleton<ReceiptImageCompressor>(
      FlutterReceiptImageCompressor.new,
    )
    ..registerLazySingleton<ReceiptImagePickerService>(
      ImagePickerReceiptService.new,
    )
    ..registerLazySingleton<ReceiptScannerRemoteDataSource>(
      () => SupabaseReceiptScannerRemoteDataSource(supabaseClient),
    )
    ..registerLazySingleton<ReceiptScannerDemoFixtureDataSource>(
      () => ReceiptScannerDemoFixtureDataSource(sl<Uuid>()),
    )
    ..registerLazySingleton<ReceiptScannerRepository>(
      () => ReceiptScannerRepositoryImpl(
        compressor: sl<ReceiptImageCompressor>(),
        remoteDataSource: sl<ReceiptScannerRemoteDataSource>(),
        demoFixtureDataSource: sl<ReceiptScannerDemoFixtureDataSource>(),
        uuid: sl<Uuid>(),
      ),
    )
    ..registerLazySingleton<ParseReceiptUseCase>(
      () => ParseReceiptUseCase(sl<ReceiptScannerRepository>()),
    )
    ..registerLazySingleton<LoadSampleReceiptUseCase>(
      () => LoadSampleReceiptUseCase(sl<ReceiptScannerRepository>()),
    )
    ..registerLazySingleton<CommitSplitReceiptUseCase>(
      () => CommitSplitReceiptUseCase(
        expenseRepository: sl<ExpenseRepository>(),
        itemizedStrategy: sl<ItemizedReceiptSplitStrategy>(),
      ),
    )
    // Screen-scoped BLoCs & Cubits (Factory)
    ..registerFactory<ReceiptScannerBloc>(
      () => ReceiptScannerBloc(
        imagePicker: sl<ReceiptImagePickerService>(),
        parseReceipt: sl<ParseReceiptUseCase>(),
        loadSampleReceipt: sl<LoadSampleReceiptUseCase>(),
      ),
    )
    ..registerFactory<SplitCanvasBloc>(
      () => SplitCanvasBloc(
        itemizedStrategy: sl<ItemizedReceiptSplitStrategy>(),
        commitSplitReceipt: sl<CommitSplitReceiptUseCase>(),
      ),
    )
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
    // Auth & Sync (Phase 4)
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => SupabaseAuthDataSource(supabaseClient),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        remoteDataSource: sl<AuthRemoteDataSource>(),
        groupsDao: sl<GroupsDao>(),
        uuid: sl<Uuid>(),
      ),
    )
    ..registerLazySingleton<WatchAuthStateUseCase>(
      () => WatchAuthStateUseCase(sl<AuthRepository>()),
    )
    ..registerLazySingleton<SignInUseCase>(
      () => SignInUseCase(sl<AuthRepository>()),
    )
    ..registerLazySingleton<SignUpUseCase>(
      () => SignUpUseCase(sl<AuthRepository>()),
    )
    ..registerLazySingleton<SignOutUseCase>(
      () => SignOutUseCase(sl<AuthRepository>()),
    )
    ..registerLazySingleton<LinkGuestDataUseCase>(
      () => LinkGuestDataUseCase(sl<AuthRepository>()),
    )
    ..registerFactory<AuthBloc>(
      () => AuthBloc(
        watchAuthState: sl<WatchAuthStateUseCase>(),
        signIn: sl<SignInUseCase>(),
        signUp: sl<SignUpUseCase>(),
        signOut: sl<SignOutUseCase>(),
        linkGuestData: sl<LinkGuestDataUseCase>(),
      ),
    )
    ..registerLazySingleton<RemoteSyncDataSource>(
      () => SupabaseSyncDataSource(supabaseClient),
    )
    ..registerLazySingleton<SyncRepository>(
      () => SyncRepositoryImpl(
        remoteDataSource: sl<RemoteSyncDataSource>(),
        outboxDao: sl<SyncOutboxDao>(),
        groupsDao: sl<GroupsDao>(),
        expensesDao: sl<ExpensesDao>(),
        settlementsDao: sl<SettlementsDao>(),
      ),
    )
    ..registerLazySingleton<SyncOutboxUseCase>(
      () => SyncOutboxUseCase(sl<SyncRepository>()),
    )
    ..registerLazySingleton<PullDeltasUseCase>(
      () => PullDeltasUseCase(sl<SyncRepository>()),
    )
    ..registerLazySingleton<WatchPendingOutboxCountUseCase>(
      () => WatchPendingOutboxCountUseCase(sl<SyncRepository>()),
    )
    ..registerLazySingleton<WatchRealtimeChangesUseCase>(
      () => WatchRealtimeChangesUseCase(sl<SyncRepository>()),
    )
    ..registerLazySingleton<JoinGroupByInviteCodeUseCase>(
      () => JoinGroupByInviteCodeUseCase(sl<SyncRepository>()),
    )
    ..registerFactory<JoinGroupCubit>(
      () => JoinGroupCubit(sl<JoinGroupByInviteCodeUseCase>()),
    )
    ..registerFactory<SyncBloc>(
      () => SyncBloc(
        syncOutbox: sl<SyncOutboxUseCase>(),
        pullDeltas: sl<PullDeltasUseCase>(),
        watchPendingCount: sl<WatchPendingOutboxCountUseCase>(),
        watchRealtimeChanges: sl<WatchRealtimeChangesUseCase>(),
        connectivityService: sl<ConnectivityService>(),
      ),
    )
    // Analytics & Export (Phase 5)
    ..registerLazySingleton<ComputeGroupAnalyticsUseCase>(
      ComputeGroupAnalyticsUseCase.new,
    )
    ..registerFactory<AnalyticsCubit>(
      () => AnalyticsCubit(
        watchGroupById: sl<WatchGroupByIdUseCase>(),
        watchGroupExpenses: sl<WatchGroupExpensesUseCase>(),
        computeAnalytics: sl<ComputeGroupAnalyticsUseCase>(),
      ),
    )
    ..registerLazySingleton<SettlementPdfGenerator>(SettlementPdfGenerator.new)
    ..registerLazySingleton<ExportFileSharer>(SharePlusExportFileSharer.new)
    ..registerLazySingleton<ExportRepository>(
      () => ExportRepositoryImpl(
        pdfGenerator: sl<SettlementPdfGenerator>(),
        fileSharer: sl<ExportFileSharer>(),
      ),
    )
    ..registerLazySingleton<GenerateSettlementPdfUseCase>(
      () => GenerateSettlementPdfUseCase(sl<ExportRepository>()),
    )
    ..registerLazySingleton<ShareExportFileUseCase>(
      () => ShareExportFileUseCase(sl<ExportRepository>()),
    )
    ..registerFactory<ExportSummaryCubit>(
      () => ExportSummaryCubit(
        generatePdf: sl<GenerateSettlementPdfUseCase>(),
        shareFile: sl<ShareExportFileUseCase>(),
      ),
    )
    ..registerLazySingleton<AppRouter>(AppRouter.new);
}
