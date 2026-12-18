import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/usecases/soft_delete_expense_use_case.dart';
import 'package:smart_split/features/expenses/domain/usecases/watch_group_expenses_use_case.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';
import 'package:smart_split/features/groups/domain/usecases/add_group_member_use_case.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_event.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_state.dart';
import 'package:smart_split/features/settlement/domain/entities/group_settlement_summary.dart';
import 'package:smart_split/features/settlement/domain/usecases/watch_group_settlement_summary_use_case.dart';

/// Coordinates reactive group details, expenses, and live member balances.
final class GroupDetailBloc extends Bloc<GroupDetailEvent, GroupDetailState> {
  /// Creates a [GroupDetailBloc].
  new({
    required this._watchGroupExpenses,
    required this._watchSettlementSummary,
    required this._addGroupMember,
    required this._softDeleteExpense,
  }) : super(const GroupDetailState()) {
    on<GroupDetailStarted>(_onStarted, transformer: restartable());
    on<GroupMemberAdded>(_onMemberAdded, transformer: droppable());
    on<GroupExpenseSoftDeleted>(_onExpenseDeleted, transformer: droppable());
  }

  final WatchGroupExpensesUseCase _watchGroupExpenses;
  final WatchGroupSettlementSummaryUseCase _watchSettlementSummary;
  final AddGroupMemberUseCase _addGroupMember;
  final SoftDeleteExpenseUseCase _softDeleteExpense;

  Future<void> _onStarted(
    GroupDetailStarted event,
    Emitter<GroupDetailState> emit,
  ) async {
    emit(state.copyWith(status: GroupDetailStatus.loading, clearFailure: true));

    final combined =
        Rx.combineLatest2<
          GroupSettlementSummary?,
          List<Expense>,
          ({GroupSettlementSummary? summary, List<Expense> expenses})
        >(
          _watchSettlementSummary(event.groupId),
          _watchGroupExpenses(event.groupId),
          (summary, expenses) => (summary: summary, expenses: expenses),
        );

    await emit
        .forEach<({GroupSettlementSummary? summary, List<Expense> expenses})>(
          combined,
          onData: (data) {
            final summary = data.summary;
            if (summary == null) {
              return state.copyWith(status: GroupDetailStatus.notFound);
            }
            return state.copyWith(
              status: GroupDetailStatus.ready,
              group: summary.group,
              expenses: data.expenses,
              settlementSummary: summary,
              clearFailure: true,
            );
          },
          onError: (error, _) => state.copyWith(
            status: GroupDetailStatus.failure,
            failure: StorageFailure('Failed to watch group detail: $error'),
          ),
        );
  }

  Future<void> _onMemberAdded(
    GroupMemberAdded event,
    Emitter<GroupDetailState> emit,
  ) async {
    final result = await _addGroupMember(
      AddGroupMemberParams(
        groupId: event.groupId,
        displayName: event.displayName,
      ),
    );
    if (result is Err<GroupMember>) {
      emit(
        state.copyWith(
          status: GroupDetailStatus.failure,
          failure: result.failure,
        ),
      );
    }
  }

  Future<void> _onExpenseDeleted(
    GroupExpenseSoftDeleted event,
    Emitter<GroupDetailState> emit,
  ) async {
    final result = await _softDeleteExpense(event.expenseId);
    if (result is Err<void>) {
      emit(
        state.copyWith(
          status: GroupDetailStatus.failure,
          failure: result.failure,
        ),
      );
    }
  }
}
