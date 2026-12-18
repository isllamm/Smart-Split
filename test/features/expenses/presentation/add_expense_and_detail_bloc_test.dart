import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/expenses/domain/usecases/add_manual_expense_use_case.dart';
import 'package:smart_split/features/expenses/domain/usecases/soft_delete_expense_use_case.dart';
import 'package:smart_split/features/expenses/domain/usecases/watch_group_expenses_use_case.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_bloc.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_event.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_state.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';
import 'package:smart_split/features/groups/domain/usecases/add_group_member_use_case.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_bloc.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_event.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_state.dart';
import 'package:smart_split/features/settlement/domain/entities/group_settlement_summary.dart';
import 'package:smart_split/features/settlement/domain/usecases/watch_group_settlement_summary_use_case.dart';

class _MockAddManualExpense extends Mock implements AddManualExpenseUseCase;

class _MockWatchGroupExpenses extends Mock implements WatchGroupExpensesUseCase;

class _MockWatchSummary extends Mock
    implements WatchGroupSettlementSummaryUseCase;

class _MockAddGroupMember extends Mock implements AddGroupMemberUseCase;

class _MockSoftDeleteExpense extends Mock implements SoftDeleteExpenseUseCase;

void main() {
  final now = DateTime.utc(2026, 12, 18);
  final member1 = GroupMember(
    id: 'm1',
    groupId: 'g1',
    displayName: 'Islam',
    avatarColorHex: '#059669',
    isCurrentUser: true,
    createdAt: now,
    updatedAt: now,
  );
  final member2 = GroupMember(
    id: 'm2',
    groupId: 'g1',
    displayName: 'Omar',
    avatarColorHex: '#0D9488',
    isCurrentUser: false,
    createdAt: now,
    updatedAt: now,
  );
  final sampleGroup = Group(
    id: 'g1',
    name: 'Dahab Trip',
    currency: CurrencyCode.egp,
    inviteCode: 'SPLIT-D1',
    members: [member1, member2],
    createdAt: now,
    updatedAt: now,
  );

  setUpAll(() {
    registerFallbackValue(
      const AddManualExpenseParams(
        groupId: 'g1',
        title: 'Test',
        category: ExpenseCategory.food,
        paidByMemberId: 'm1',
        totalAmount: Money(minorUnits: 1000, currency: CurrencyCode.egp),
        splitType: ExpenseSplitType.equal,
        participants: [],
      ),
    );
    registerFallbackValue(
      const AddGroupMemberParams(groupId: 'g1', displayName: 'Sara'),
    );
  });

  group('AddExpenseBloc', () {
    late _MockAddManualExpense addManualExpense;

    setUp(() {
      addManualExpense = _MockAddManualExpense();
    });

    blocTest<AddExpenseBloc, AddExpenseState>(
      'initializes, updates fields, and submits equal expense cleanly',
      build: () {
        when(() => addManualExpense(any())).thenAnswer(
          (_) async => Success(
            Expense(
              id: 'e1',
              groupId: 'g1',
              title: 'Dinner',
              category: ExpenseCategory.food,
              paidByMemberId: 'm2',
              totalAmount: const Money(
                minorUnits: 20000,
                currency: CurrencyCode.egp,
              ),
              subtotalAmount: const Money(
                minorUnits: 20000,
                currency: CurrencyCode.egp,
              ),
              taxAmount: const Money.zero(CurrencyCode.egp),
              serviceAmount: const Money.zero(CurrencyCode.egp),
              discountAmount: const Money.zero(CurrencyCode.egp),
              splitType: ExpenseSplitType.equal,
              splits: const [],
              items: const [],
              incurredAt: now,
              updatedAt: now,
            ),
          ),
        );
        return AddExpenseBloc(addManualExpense: addManualExpense);
      },
      act: (bloc) {
        bloc
          ..add(AddExpenseInitialized(sampleGroup))
          ..add(const AddExpenseTitleChanged('Dinner'))
          ..add(const AddExpenseAmountChanged('200.00'))
          ..add(const AddExpenseCategoryChanged(ExpenseCategory.food))
          ..add(const AddExpensePayerChanged('m2'))
          ..add(const AddExpenseSplitTypeChanged(ExpenseSplitType.exact))
          ..add(
            const AddExpenseMemberInputChanged(memberId: 'm1', rawValue: '100'),
          )
          ..add(const AddExpenseSplitTypeChanged(ExpenseSplitType.equal))
          ..add(const AddExpenseParticipantToggled('m2'))
          ..add(const AddExpenseParticipantToggled('m2'))
          ..add(const AddExpenseSubmitted());
      },
      verify: (_) {
        verify(() => addManualExpense(any())).called(1);
      },
    );

    blocTest<AddExpenseBloc, AddExpenseState>(
      'rejects empty or invalid amount without calling repository',
      build: () => AddExpenseBloc(addManualExpense: addManualExpense),
      act: (bloc) {
        bloc
          ..add(AddExpenseInitialized(sampleGroup))
          ..add(const AddExpenseAmountChanged('abc'))
          ..add(const AddExpenseSubmitted());
      },
      verify: (bloc) {
        expect(bloc.state.status, AddExpenseStatus.failure);
        expect(bloc.state.failure, isA<ValidationFailure>());
        verifyNever(() => addManualExpense(any()));
      },
    );

    test('event props cover equality contracts', () {
      expect(AddExpenseInitialized(sampleGroup).props, [sampleGroup]);
      expect(const AddExpenseTitleChanged('A').props, ['A']);
      expect(const AddExpenseAmountChanged('10').props, ['10']);
      expect(const AddExpenseCategoryChanged(ExpenseCategory.food).props, [
        ExpenseCategory.food,
      ]);
      expect(const AddExpensePayerChanged('m1').props, ['m1']);
      expect(const AddExpenseSplitTypeChanged(ExpenseSplitType.exact).props, [
        ExpenseSplitType.exact,
      ]);
      expect(const AddExpenseParticipantToggled('m1').props, ['m1']);
      expect(
        const AddExpenseMemberInputChanged(memberId: 'm1', rawValue: '5').props,
        ['m1', '5'],
      );
      expect(const AddExpenseSubmitted().props, isEmpty);
    });
  });

  group('GroupDetailBloc', () {
    late _MockWatchGroupExpenses watchExpenses;
    late _MockWatchSummary watchSummary;
    late _MockAddGroupMember addMember;
    late _MockSoftDeleteExpense deleteExpense;

    setUp(() {
      watchExpenses = _MockWatchGroupExpenses();
      watchSummary = _MockWatchSummary();
      addMember = _MockAddGroupMember();
      deleteExpense = _MockSoftDeleteExpense();
    });

    blocTest<GroupDetailBloc, GroupDetailState>(
      'emits ready state and surfaces member/expense mutation failures',
      build: () {
        when(() => watchSummary('g1')).thenAnswer(
          (_) => Stream.value(
            GroupSettlementSummary(
              group: sampleGroup,
              currency: CurrencyCode.egp,
              memberBalances: const [],
              rawTransfers: const [],
              simplifiedTransfers: const [],
              recordedSettlements: const [],
            ),
          ),
        );
        when(() => watchExpenses('g1'))
            .thenAnswer((_) => Stream.value(const <Expense>[]));
        when(() => addMember(any())).thenAnswer(
          (_) async => const Err(ValidationFailure('Name required')),
        );
        when(
          () => deleteExpense('e1'),
        ).thenAnswer((_) async => const Err(StorageFailure('Delete failed')));
        return GroupDetailBloc(
          watchGroupExpenses: watchExpenses,
          watchSettlementSummary: watchSummary,
          addGroupMember: addMember,
          softDeleteExpense: deleteExpense,
        );
      },
      act: (bloc) async {
        bloc.add(const GroupDetailStarted('g1'));
        await Future<void>.delayed(Duration.zero);
        bloc
          ..add(const GroupMemberAdded(groupId: 'g1', displayName: ''))
          ..add(const GroupExpenseSoftDeleted('e1'));
      },
      verify: (bloc) {
        expect(bloc.state.failure?.message, 'Delete failed');
      },
    );

    blocTest<GroupDetailBloc, GroupDetailState>(
      'emits notFound when settlement summary stream yields null',
      build: () {
        when(() => watchSummary('missing'))
            .thenAnswer((_) => Stream<GroupSettlementSummary?>.value(null));
        when(() => watchExpenses('missing'))
            .thenAnswer((_) => Stream.value(const <Expense>[]));
        return GroupDetailBloc(
          watchGroupExpenses: watchExpenses,
          watchSettlementSummary: watchSummary,
          addGroupMember: addMember,
          softDeleteExpense: deleteExpense,
        );
      },
      act: (bloc) => bloc.add(const GroupDetailStarted('missing')),
      expect: () => [
        const GroupDetailState(status: GroupDetailStatus.loading),
        const GroupDetailState(status: GroupDetailStatus.notFound),
      ],
    );
  });
}
