import 'package:flutter_test/flutter_test.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/features/analytics/domain/usecases/compute_group_analytics_use_case.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';

void main() {
  const useCase = ComputeGroupAnalyticsUseCase();
  final t1 = DateTime.utc(2026, 12, 16, 14);
  final t2 = DateTime.utc(2026, 12, 17, 19);

  final group = Group(
    id: 'g1',
    name: 'Dahab Trip',
    currency: CurrencyCode.egp,
    inviteCode: 'SPLIT-D1',
    members: [
      GroupMember(
        id: 'm1',
        groupId: 'g1',
        displayName: 'Islam',
        avatarColorHex: '#059669',
        isCurrentUser: true,
        createdAt: t1,
        updatedAt: t1,
      ),
      GroupMember(
        id: 'm2',
        groupId: 'g1',
        displayName: 'Omar',
        avatarColorHex: '#0D9488',
        isCurrentUser: false,
        createdAt: t1,
        updatedAt: t1,
      ),
      GroupMember(
        id: 'm3',
        groupId: 'g1',
        displayName: 'Sara',
        avatarColorHex: '#6366F1',
        isCurrentUser: false,
        createdAt: t1,
        updatedAt: t1,
      ),
    ],
    createdAt: t1,
    updatedAt: t1,
  );

  test(
    'conserves category totals, member paid/fair shares, and 10000 basis pts',
    () {
      final expenses = [
        Expense(
          id: 'e1',
          groupId: 'g1',
          title: 'Camp',
          category: ExpenseCategory.accommodation,
          paidByMemberId: 'm1',
          totalAmount: const Money(
            minorUnits: 30000,
            currency: CurrencyCode.egp,
          ),
          subtotalAmount: const Money(
            minorUnits: 30000,
            currency: CurrencyCode.egp,
          ),
          taxAmount: const Money.zero(CurrencyCode.egp),
          serviceAmount: const Money.zero(CurrencyCode.egp),
          discountAmount: const Money.zero(CurrencyCode.egp),
          splitType: ExpenseSplitType.equal,
          items: const [],
          splits: const [
            ExpenseSplitAllocation(
              memberId: 'm1',
              amount: Money(minorUnits: 10000, currency: CurrencyCode.egp),
            ),
            ExpenseSplitAllocation(
              memberId: 'm2',
              amount: Money(minorUnits: 10000, currency: CurrencyCode.egp),
            ),
            ExpenseSplitAllocation(
              memberId: 'm3',
              amount: Money(minorUnits: 10000, currency: CurrencyCode.egp),
            ),
          ],
          incurredAt: t1,
          updatedAt: t1,
        ),
        Expense(
          id: 'e2',
          groupId: 'g1',
          title: 'Dinner',
          category: ExpenseCategory.food,
          paidByMemberId: 'm2',
          totalAmount: const Money(
            minorUnits: 10001,
            currency: CurrencyCode.egp,
          ),
          subtotalAmount: const Money(
            minorUnits: 10001,
            currency: CurrencyCode.egp,
          ),
          taxAmount: const Money.zero(CurrencyCode.egp),
          serviceAmount: const Money.zero(CurrencyCode.egp),
          discountAmount: const Money.zero(CurrencyCode.egp),
          splitType: ExpenseSplitType.equal,
          items: const [],
          splits: const [
            ExpenseSplitAllocation(
              memberId: 'm1',
              amount: Money(minorUnits: 3334, currency: CurrencyCode.egp),
            ),
            ExpenseSplitAllocation(
              memberId: 'm2',
              amount: Money(minorUnits: 3334, currency: CurrencyCode.egp),
            ),
            ExpenseSplitAllocation(
              memberId: 'm3',
              amount: Money(minorUnits: 3333, currency: CurrencyCode.egp),
            ),
          ],
          incurredAt: t2,
          updatedAt: t2,
        ),
      ];

      final summary = useCase(group: group, expenses: expenses);
      expect(summary.totalSpent.minorUnits, 40001);
      expect(summary.expenseCount, 2);
      expect(summary.topContributor?.memberId, 'm1');
      expect(summary.categoryBreakdown.length, 2);
      expect(
        summary.categoryBreakdown.fold<int>(
          0,
          (sum, c) => sum + c.total.minorUnits,
        ),
        40001,
      );
      expect(
        summary.categoryBreakdown.fold<int>(
          0,
          (sum, c) => sum + c.shareBasisPoints,
        ),
        10000,
      );
      expect(
        summary.memberContributions.fold<int>(
          0,
          (sum, m) => sum + m.totalPaid.minorUnits,
        ),
        40001,
      );
      expect(
        summary.memberContributions.fold<int>(
          0,
          (sum, m) => sum + m.totalFairShare.minorUnits,
        ),
        40001,
      );
      expect(summary.dailySpend.length, 2);
      expect(summary.dailySpend.first.total.minorUnits, 30000);
      expect(summary.dailySpend.last.total.minorUnits, 10001);
    },
  );

  test('handles empty group expenses gracefully', () {
    final summary = useCase(group: group, expenses: const []);
    expect(summary.totalSpent.minorUnits, 0);
    expect(summary.expenseCount, 0);
    expect(summary.topContributor, isNull);
    expect(summary.categoryBreakdown, isEmpty);
    expect(summary.dailySpend, isEmpty);
    expect(summary.memberContributions.length, 3);
  });
}
