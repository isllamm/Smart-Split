import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/expenses/domain/usecases/add_manual_expense_use_case.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_bloc.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_event.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_state.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';

class _MockAddManualExpense extends Mock implements AddManualExpenseUseCase;

void main() {
  late _MockAddManualExpense addManualExpense;
  final now = DateTime.utc(2026, 12, 18);

  final sampleGroup = Group(
    id: 'g1',
    name: 'Dahab',
    currency: CurrencyCode.egp,
    inviteCode: 'SPLIT-1000',
    createdAt: now,
    updatedAt: now,
    members: [
      GroupMember(
        id: 'm1',
        groupId: 'g1',
        displayName: 'Islam',
        avatarColorHex: '#059669',
        isCurrentUser: true,
        createdAt: now,
        updatedAt: now,
      ),
      GroupMember(
        id: 'm2',
        groupId: 'g1',
        displayName: 'Omar',
        avatarColorHex: '#0D9488',
        isCurrentUser: false,
        createdAt: now,
        updatedAt: now,
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(
      const AddManualExpenseParams(
        groupId: 'g1',
        title: 'fallback',
        category: ExpenseCategory.food,
        paidByMemberId: 'm1',
        totalAmount: Money(minorUnits: 100, currency: CurrencyCode.egp),
        splitType: ExpenseSplitType.equal,
        participants: [],
      ),
    );
  });

  setUp(() {
    addManualExpense = _MockAddManualExpense();
  });

  group('AddExpenseBloc', () {
    blocTest<AddExpenseBloc, AddExpenseState>(
      'emits failure when submitting invalid amount text',
      build: () => AddExpenseBloc(addManualExpense: addManualExpense),
      act: (bloc) => bloc
        ..add(AddExpenseInitialized(sampleGroup))
        ..add(const AddExpenseTitleChanged('Dinner'))
        ..add(const AddExpenseAmountChanged('abc'))
        ..add(const AddExpenseSubmitted()),
      verify: (bloc) {
        expect(bloc.state.status, AddExpenseStatus.failure);
        expect(bloc.state.failure?.code, 'invalid_amount_text');
        verifyNever(() => addManualExpense(any()));
      },
    );

    blocTest<AddExpenseBloc, AddExpenseState>(
      'submits valid equal expense cleanly',
      setUp: () {
        when(() => addManualExpense(any())).thenAnswer(
          (_) async => Success(
            Expense(
              id: 'e1',
              groupId: 'g1',
              title: 'Dinner',
              category: ExpenseCategory.food,
              paidByMemberId: 'm1',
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
      },
      build: () => AddExpenseBloc(addManualExpense: addManualExpense),
      act: (bloc) => bloc
        ..add(AddExpenseInitialized(sampleGroup))
        ..add(const AddExpenseTitleChanged('Dinner'))
        ..add(const AddExpenseAmountChanged('200'))
        ..add(const AddExpenseSubmitted()),
      verify: (bloc) {
        expect(bloc.state.status, AddExpenseStatus.submitted);
        verify(() => addManualExpense(any())).called(1);
      },
    );
  });
}
