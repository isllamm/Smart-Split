import 'package:flutter_test/flutter_test.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';
import 'package:smart_split/features/settlement/domain/entities/simplified_transfer.dart';
import 'package:smart_split/features/settlement/domain/services/balance_calculator.dart';
import 'package:smart_split/features/settlement/domain/services/debt_simplifier.dart';

void main() {
  group('BalanceCalculator', () {
    const calculator = BalanceCalculator();
    const simplifier = DebtSimplifier();
    final now = DateTime.utc(2026, 12, 18);

    Expense buildExpense({
      required String id,
      required String payer,
      required int total,
      required Map<String, int> splits,
    }) {
      return Expense(
        id: id,
        groupId: 'g1',
        title: id,
        category: ExpenseCategory.food,
        paidByMemberId: payer,
        totalAmount: Money(minorUnits: total, currency: CurrencyCode.egp),
        subtotalAmount: Money(minorUnits: total, currency: CurrencyCode.egp),
        taxAmount: const Money.zero(CurrencyCode.egp),
        serviceAmount: const Money.zero(CurrencyCode.egp),
        discountAmount: const Money.zero(CurrencyCode.egp),
        splitType: ExpenseSplitType.equal,
        splits: [
          for (final entry in splits.entries)
            ExpenseSplitAllocation(
              memberId: entry.key,
              amount: Money(
                minorUnits: entry.value,
                currency: CurrencyCode.egp,
              ),
            ),
        ],
        items: const [],
        incurredAt: now,
        updatedAt: now,
      );
    }

    test(
      'computes zero-sum net balances and reduces raw pairwise transfers',
      () {
        final expenses = [
          // m1 pays 2400 -> each of m1..m4 owes 600
          buildExpense(
            id: 'e1',
            payer: 'm1',
            total: 240000,
            splits: {'m1': 60000, 'm2': 60000, 'm3': 60000, 'm4': 60000},
          ),
          // m2 pays 1200 -> each owes 300
          buildExpense(
            id: 'e2',
            payer: 'm2',
            total: 120000,
            splits: {'m1': 30000, 'm2': 30000, 'm3': 30000, 'm4': 30000},
          ),
          // m3 pays 880 -> each owes 220
          buildExpense(
            id: 'e3',
            payer: 'm3',
            total: 88000,
            splits: {'m1': 22000, 'm2': 22000, 'm3': 22000, 'm4': 22000},
          ),
          // m4 pays 600 -> m1, m2, m4 owe 200
          buildExpense(
            id: 'e4',
            payer: 'm4',
            total: 60000,
            splits: {'m1': 20000, 'm2': 20000, 'm4': 20000},
          ),
        ];

        final balances = calculator.computeNetBalances(
          memberIds: const ['m1', 'm2', 'm3', 'm4'],
          expenses: expenses,
          settlements: const [],
          currency: CurrencyCode.egp,
        );

        final sumNet = balances.fold<int>(
          0,
          (acc, b) => acc + b.netBalance.minorUnits,
        );
        expect(sumNet, 0);

        final raw = calculator.computeRawPairwiseTransfers(
          expenses: expenses,
          settlements: const [],
          currency: CurrencyCode.egp,
        );
        final simplified = (simplifier.simplify(
          balances,
        ) as Success<List<SimplifiedTransfer>>).value;

        expect(raw.length, greaterThan(simplified.length));
        expect(simplified.length, lessThanOrEqualTo(3));
      },
    );

    test('incorporates recorded settlements into net balances', () {
      final expenses = [
        buildExpense(
          id: 'e1',
          payer: 'm1',
          total: 10000,
          splits: {'m1': 5000, 'm2': 5000},
        ),
      ];
      final settlements = [
        Settlement(
          id: 'st1',
          groupId: 'g1',
          fromMemberId: 'm2',
          toMemberId: 'm1',
          amount: const Money(minorUnits: 5000, currency: CurrencyCode.egp),
          settledAt: now,
          updatedAt: now,
        ),
      ];

      final balances = calculator.computeNetBalances(
        memberIds: const ['m1', 'm2'],
        expenses: expenses,
        settlements: settlements,
        currency: CurrencyCode.egp,
      );

      expect(balances.every((b) => b.netBalance.isZero), isTrue);
      expect(
        calculator.computeRawPairwiseTransfers(
          expenses: expenses,
          settlements: settlements,
          currency: CurrencyCode.egp,
        ),
        isEmpty,
      );
    });
  });
}
