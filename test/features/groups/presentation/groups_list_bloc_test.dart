import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/database/daos/sync_outbox_dao.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/groups/data/seed/demo_data_seeder.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/entities/group_summary.dart';
import 'package:smart_split/features/groups/domain/usecases/create_group_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/soft_delete_group_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/watch_dashboard_summaries_use_case.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_bloc.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_event.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_state.dart';

class _MockWatchDashboardSummaries extends Mock
    implements WatchDashboardSummariesUseCase;

class _MockCreateGroup extends Mock implements CreateGroupUseCase;

class _MockSoftDeleteGroup extends Mock implements SoftDeleteGroupUseCase;

class _MockDemoDataSeeder extends Mock implements DemoDataSeeder;

class _MockSyncOutboxDao extends Mock implements SyncOutboxDao;

void main() {
  late _MockWatchDashboardSummaries watchDashboardSummaries;
  late _MockCreateGroup createGroup;
  late _MockSoftDeleteGroup softDeleteGroup;
  late _MockDemoDataSeeder demoDataSeeder;
  late _MockSyncOutboxDao syncOutboxDao;

  setUpAll(() {
    registerFallbackValue(
      const CreateGroupParams(
        name: 'fallback',
        currency: CurrencyCode.egp,
        currentUserName: 'Islam',
      ),
    );
  });

  setUp(() {
    watchDashboardSummaries = _MockWatchDashboardSummaries();
    createGroup = _MockCreateGroup();
    softDeleteGroup = _MockSoftDeleteGroup();
    demoDataSeeder = _MockDemoDataSeeder();
    syncOutboxDao = _MockSyncOutboxDao();
  });

  GroupsListBloc buildBloc() => GroupsListBloc(
    watchDashboardSummaries: watchDashboardSummaries,
    createGroup: createGroup,
    softDeleteGroup: softDeleteGroup,
    demoDataSeeder: demoDataSeeder,
    syncOutboxDao: syncOutboxDao,
  );

  group('GroupsListBloc', () {
    const emptyOverview = DashboardOverview(
      summaries: [],
      totalOwedToUser: Money.zero(CurrencyCode.egp),
      totalUserOwes: Money.zero(CurrencyCode.egp),
      netBalance: Money.zero(CurrencyCode.egp),
    );

    blocTest<GroupsListBloc, GroupsListState>(
      'watches dashboard overview and outbox count',
      setUp: () {
        when(() => watchDashboardSummaries())
            .thenAnswer((_) => Stream.value(emptyOverview));
        when(() => syncOutboxDao.watchPendingCount())
            .thenAnswer((_) => Stream.value(2));
      },
      build: buildBloc,
      act: (bloc) => bloc.add(const GroupsWatchStarted()),
      expect: () => [
        GroupsListState.initial().copyWith(status: GroupsListStatus.loading),
        GroupsListState.initial().copyWith(
          status: GroupsListStatus.ready,
          overview: emptyOverview,
          pendingSyncCount: 2,
        ),
      ],
    );

    blocTest<GroupsListBloc, GroupsListState>(
      'emits lastCreatedGroupId when GroupCreated succeeds',
      setUp: () {
        final now = DateTime.utc(2026, 12, 18);
        when(() => createGroup(any())).thenAnswer(
          (_) async => Success(
            Group(
              id: 'g1',
              name: 'Dahab',
              currency: CurrencyCode.egp,
              inviteCode: 'SPLIT-1234',
              members: const [],
              createdAt: now,
              updatedAt: now,
            ),
          ),
        );
      },
      build: buildBloc,
      act: (bloc) => bloc.add(
        const GroupCreated(
          name: 'Dahab',
          currency: CurrencyCode.egp,
          currentUserName: 'Islam',
          otherMemberNames: ['Omar'],
        ),
      ),
      expect: () => [
        GroupsListState.initial().copyWith(isSubmitting: true),
        GroupsListState.initial().copyWith(
          isSubmitting: false,
          lastCreatedGroupId: 'g1',
        ),
      ],
    );

    blocTest<GroupsListBloc, GroupsListState>(
      'emits failure when GroupCreated fails validation',
      setUp: () {
        when(
          () => createGroup(any()),
        ).thenAnswer((_) async => const Err(ValidationFailure('Empty name')));
      },
      build: buildBloc,
      act: (bloc) => bloc.add(
        const GroupCreated(
          name: '',
          currency: CurrencyCode.egp,
          currentUserName: 'Islam',
          otherMemberNames: [],
        ),
      ),
      expect: () => [
        GroupsListState.initial().copyWith(isSubmitting: true),
        GroupsListState.initial().copyWith(
          isSubmitting: false,
          status: GroupsListStatus.failure,
          failure: const ValidationFailure('Empty name'),
        ),
      ],
    );
  });
}
