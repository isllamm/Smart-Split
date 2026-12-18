import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';
import 'package:smart_split/core/database/daos/sync_outbox_dao.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/groups/data/seed/demo_data_seeder.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/entities/group_summary.dart';
import 'package:smart_split/features/groups/domain/usecases/create_group_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/soft_delete_group_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/watch_dashboard_summaries_use_case.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_event.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_state.dart';

/// Manages the Groups Dashboard reactive stream, group creation, soft-deletion,
/// and optional demo trip seeding.
final class GroupsListBloc extends Bloc<GroupsListEvent, GroupsListState> {
  /// Creates a [GroupsListBloc].
  new({
    required this._watchDashboardSummaries,
    required this._createGroup,
    required this._softDeleteGroup,
    required this._demoDataSeeder,
    required this._syncOutboxDao,
  }) : super(GroupsListState.initial()) {
    on<GroupsWatchStarted>(_onWatchStarted, transformer: restartable());
    on<GroupCreated>(_onGroupCreated, transformer: droppable());
    on<GroupSoftDeleted>(_onGroupSoftDeleted, transformer: droppable());
    on<DemoTripSeedRequested>(_onDemoSeedRequested, transformer: droppable());
  }

  final WatchDashboardSummariesUseCase _watchDashboardSummaries;
  final CreateGroupUseCase _createGroup;
  final SoftDeleteGroupUseCase _softDeleteGroup;
  final DemoDataSeeder _demoDataSeeder;
  final SyncOutboxDao _syncOutboxDao;

  Future<void> _onWatchStarted(
    GroupsWatchStarted event,
    Emitter<GroupsListState> emit,
  ) async {
    emit(state.copyWith(status: GroupsListStatus.loading, clearFailure: true));

    final combined =
        Rx.combineLatest2<
          DashboardOverview,
          int,
          ({DashboardOverview overview, int pendingCount})
        >(
          _watchDashboardSummaries(),
          _syncOutboxDao.watchPendingCount(),
          (overview, pendingCount) =>
              (overview: overview, pendingCount: pendingCount),
        );

    await emit.forEach<({DashboardOverview overview, int pendingCount})>(
      combined,
      onData: (data) => state.copyWith(
        overview: data.overview,
        pendingSyncCount: data.pendingCount,
        status: GroupsListStatus.ready,
        clearFailure: true,
      ),
      onError: (error, _) => state.copyWith(
        status: GroupsListStatus.failure,
        failure: StorageFailure('Failed to watch groups: $error'),
      ),
    );
  }

  Future<void> _onGroupCreated(
    GroupCreated event,
    Emitter<GroupsListState> emit,
  ) async {
    emit(
      state.copyWith(
        isSubmitting: true,
        clearFailure: true,
        clearLastCreatedGroupId: true,
      ),
    );

    final result = await _createGroup(
      CreateGroupParams(
        name: event.name,
        currency: event.currency,
        currentUserName: event.currentUserName,
        otherMemberNames: event.otherMemberNames,
      ),
    );

    switch (result) {
      case Success<Group>(:final value):
        emit(state.copyWith(isSubmitting: false, lastCreatedGroupId: value.id));
      case Err<Group>(:final failure):
        emit(
          state.copyWith(
            isSubmitting: false,
            status: GroupsListStatus.failure,
            failure: failure,
          ),
        );
    }
  }

  Future<void> _onGroupSoftDeleted(
    GroupSoftDeleted event,
    Emitter<GroupsListState> emit,
  ) async {
    final result = await _softDeleteGroup(event.groupId);
    if (result is Err<void>) {
      emit(
        state.copyWith(
          status: GroupsListStatus.failure,
          failure: result.failure,
        ),
      );
    }
  }

  Future<void> _onDemoSeedRequested(
    DemoTripSeedRequested event,
    Emitter<GroupsListState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearFailure: true));
    final result = await _demoDataSeeder.seedSampleTrip(
      isArabic: event.isArabic,
    );
    switch (result) {
      case Success<Group>(:final value):
        emit(state.copyWith(isSubmitting: false, lastCreatedGroupId: value.id));
      case Err<Group>(:final failure):
        emit(
          state.copyWith(
            isSubmitting: false,
            status: GroupsListStatus.failure,
            failure: failure,
          ),
        );
    }
  }
}
