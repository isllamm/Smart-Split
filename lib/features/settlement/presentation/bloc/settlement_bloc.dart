import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/settlement/domain/entities/group_settlement_summary.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';
import 'package:smart_split/features/settlement/domain/usecases/record_settlement_use_case.dart';
import 'package:smart_split/features/settlement/domain/usecases/watch_group_settlement_summary_use_case.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_event.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_state.dart';

/// Manages raw vs simplified debt views and records settlement transfers with
/// `droppable()` concurrency protection against double taps.
final class SettlementBloc extends Bloc<SettlementEvent, SettlementState> {
  /// Creates a [SettlementBloc].
  new({required this._watchSettlementSummary, required this._recordSettlement})
    : super(const SettlementState()) {
    on<SettlementWatchStarted>(_onWatchStarted, transformer: restartable());
    on<SettlementViewModeToggled>(_onViewModeToggled);
    on<SettlementRecorded>(_onSettlementRecorded, transformer: droppable());
  }

  final WatchGroupSettlementSummaryUseCase _watchSettlementSummary;
  final RecordSettlementUseCase _recordSettlement;

  Future<void> _onWatchStarted(
    SettlementWatchStarted event,
    Emitter<SettlementState> emit,
  ) async {
    emit(state.copyWith(status: SettlementStatus.loading, clearFailure: true));

    await emit.forEach<GroupSettlementSummary?>(
      _watchSettlementSummary(event.groupId),
      onData: (summary) {
        if (summary == null) {
          return state.copyWith(status: SettlementStatus.notFound);
        }
        return state.copyWith(
          status: SettlementStatus.ready,
          summary: summary,
          clearFailure: true,
        );
      },
      onError: (error, _) => state.copyWith(
        status: SettlementStatus.failure,
        failure: StorageFailure('Failed to watch settlements: $error'),
      ),
    );
  }

  void _onViewModeToggled(
    SettlementViewModeToggled event,
    Emitter<SettlementState> emit,
  ) {
    emit(state.copyWith(showSimplified: event.showSimplified));
  }

  Future<void> _onSettlementRecorded(
    SettlementRecorded event,
    Emitter<SettlementState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearFailure: true));

    final result = await _recordSettlement(
      RecordSettlementParams(
        groupId: event.groupId,
        fromMemberId: event.fromMemberId,
        toMemberId: event.toMemberId,
        amount: event.amount,
      ),
    );

    switch (result) {
      case Success<Settlement>():
        emit(
          state.copyWith(
            isSubmitting: false,
            status: SettlementStatus.recorded,
          ),
        );
      case Err<Settlement>(:final failure):
        emit(
          state.copyWith(
            isSubmitting: false,
            status: SettlementStatus.failure,
            failure: failure,
          ),
        );
    }
  }
}
