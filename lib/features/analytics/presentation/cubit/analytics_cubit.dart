import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/features/analytics/domain/usecases/compute_group_analytics_use_case.dart';
import 'package:smart_split/features/analytics/presentation/cubit/analytics_state.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/usecases/watch_group_expenses_use_case.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/usecases/watch_group_by_id_use_case.dart';

/// Cubit deriving reactive category, member, and daily spending analytics from
/// local Drift streams.
final class AnalyticsCubit extends Cubit<AnalyticsState> {
  /// Creates an [AnalyticsCubit].
  new({
    required this._watchGroupById,
    required this._watchGroupExpenses,
    required this._computeAnalytics,
  }) : super(const AnalyticsState());

  final WatchGroupByIdUseCase _watchGroupById;
  final WatchGroupExpensesUseCase _watchGroupExpenses;
  final ComputeGroupAnalyticsUseCase _computeAnalytics;

  StreamSubscription<({Group? group, List<Expense> expenses})>? _subscription;

  /// Begins observing [groupId] and its active expenses.
  void watchGroup(String groupId) {
    unawaited(_subscription?.cancel());
    emit(state.copyWith(status: AnalyticsStatus.loading, clearFailure: true));

    final combined =
        Rx.combineLatest2<
          Group?,
          List<Expense>,
          ({Group? group, List<Expense> expenses})
        >(
          _watchGroupById(groupId),
          _watchGroupExpenses(groupId),
          (group, expenses) => (group: group, expenses: expenses),
        );

    _subscription = combined.listen(
      (data) {
        final group = data.group;
        if (group == null) {
          emit(state.copyWith(status: AnalyticsStatus.notFound));
          return;
        }
        final summary = _computeAnalytics(
          group: group,
          expenses: data.expenses,
        );
        emit(
          state.copyWith(
            status: AnalyticsStatus.ready,
            summary: summary,
            clearSelectedCategory: true,
            clearFailure: true,
          ),
        );
      },
      onError: (Object error) {
        emit(
          state.copyWith(
            status: AnalyticsStatus.failure,
            failure: StorageFailure('Failed to compute analytics: $error'),
          ),
        );
      },
    );
  }

  /// Highlights or toggles a category slice in the donut chart.
  void selectCategory(int? index) {
    if (index == null || state.selectedCategoryIndex == index) {
      emit(state.copyWith(clearSelectedCategory: true));
      return;
    }
    emit(state.copyWith(selectedCategoryIndex: index));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
