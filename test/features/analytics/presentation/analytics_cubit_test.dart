import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/features/analytics/domain/usecases/compute_group_analytics_use_case.dart';
import 'package:smart_split/features/analytics/presentation/cubit/analytics_cubit.dart';
import 'package:smart_split/features/analytics/presentation/cubit/analytics_state.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/usecases/watch_group_expenses_use_case.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/usecases/watch_group_by_id_use_case.dart';

class _MockWatchGroupById extends Mock implements WatchGroupByIdUseCase;

class _MockWatchGroupExpenses extends Mock implements WatchGroupExpensesUseCase;

void main() {
  late _MockWatchGroupById watchGroupById;
  late _MockWatchGroupExpenses watchGroupExpenses;
  final now = DateTime.utc(2026, 12, 18);

  final group = Group(
    id: 'g1',
    name: 'Dahab',
    currency: CurrencyCode.egp,
    inviteCode: 'SPLIT-D1',
    members: const [],
    createdAt: now,
    updatedAt: now,
  );

  setUp(() {
    watchGroupById = _MockWatchGroupById();
    watchGroupExpenses = _MockWatchGroupExpenses();
  });

  AnalyticsCubit buildCubit() => AnalyticsCubit(
    watchGroupById: watchGroupById,
    watchGroupExpenses: watchGroupExpenses,
    computeAnalytics: const ComputeGroupAnalyticsUseCase(),
  );

  blocTest<AnalyticsCubit, AnalyticsState>(
    'emits ready summary and toggles selected category slice',
    build: () {
      when(() => watchGroupById('g1')).thenAnswer((_) => Stream.value(group));
      when(() => watchGroupExpenses('g1'))
          .thenAnswer((_) => Stream.value(const <Expense>[]));
      return buildCubit();
    },
    act: (cubit) async {
      cubit.watchGroup('g1');
      await Future<void>.delayed(Duration.zero);
      cubit
        ..selectCategory(0)
        ..selectCategory(0);
    },
    expect: () => [
      const AnalyticsState(),
      isA<AnalyticsState>().having(
        (s) => s.status,
        'status',
        AnalyticsStatus.ready,
      ),
      isA<AnalyticsState>().having(
        (s) => s.selectedCategoryIndex,
        'selectedCategoryIndex',
        0,
      ),
      isA<AnalyticsState>().having(
        (s) => s.selectedCategoryIndex,
        'selectedCategoryIndex',
        isNull,
      ),
    ],
  );

  blocTest<AnalyticsCubit, AnalyticsState>(
    'emits notFound when group stream yields null',
    build: () {
      when(() => watchGroupById('missing'))
          .thenAnswer((_) => Stream<Group?>.value(null));
      when(() => watchGroupExpenses('missing'))
          .thenAnswer((_) => Stream.value(const <Expense>[]));
      return buildCubit();
    },
    act: (cubit) => cubit.watchGroup('missing'),
    expect: () => [
      const AnalyticsState(),
      const AnalyticsState(status: AnalyticsStatus.notFound),
    ],
  );
}
